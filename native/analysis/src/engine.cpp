// Echo audio engine: miniaudio devices, slots, events and the C ABI.
//
// All DSP lives in tested modules (player, endpoint, quality, prosody,
// loopback); this file owns devices and threads. Audio callbacks never lock,
// allocate or wait. API calls are serialized by g_api_mutex.
#include "echo_native.h"

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <limits>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#if defined(_M_X64) || defined(__x86_64__) || defined(_M_IX86) || defined(__SSE2__)
#include <xmmintrin.h>
#define ECHO_HAS_MXCSR 1
#endif

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#endif

#define MA_NO_GENERATION
#define MA_NO_ENGINE
#define MA_NO_NODE_GRAPH
#define MA_NO_RESOURCE_MANAGER
#define MINIAUDIO_IMPLEMENTATION
#include "third_party/miniaudio.h"

#include "device_watch.h"
#include "endpoint.h"
#include "loopback.h"
#include "pitch.h"
#include "player.h"
#include "prosody.h"
#include "quality.h"

namespace {

constexpr int kRate = 48000;           // playback and capture stream
constexpr int kAnalysisFactor = 3;     // 48 kHz -> 16 kHz analysis stream
constexpr int kMaxCaptureSeconds = 120;
constexpr int kPrerollFrames = kRate * 3 / 10;  // 300 ms
constexpr int kSlots = 2;

struct Slot {
  std::vector<float> pcm;  // mono f32 at kRate
  echo::QualityReport quality;
  bool analyzed = false;
  echo::PitchTrack pitch;
  float median_hz = 0.0f;
  std::vector<float> semitones;
  echo::Prosody prosody;
  uint64_t generation = 0;  // bumped whenever pcm changes; stale analyses are dropped
};

struct DeviceEntry {
  std::string name;
  std::string id;
  ma_device_id raw{};
  bool is_default = false;
};

// Multi-producer (audio threads, API), single-consumer (Dart poll) event ring.
class EventQueue {
 public:
  void push(int32_t type, int32_t a, int64_t value) {
    const uint32_t i = head_.fetch_add(1, std::memory_order_acq_rel) % kSize;
    buf_[i] = {type, a, value};
    ready_[i].store(true, std::memory_order_release);
  }
  bool pop(EchoEvent* out) {
    const uint32_t i = tail_ % kSize;
    if (!ready_[i].load(std::memory_order_acquire)) return false;
    *out = buf_[i];
    ready_[i].store(false, std::memory_order_release);
    ++tail_;
    return true;
  }

 private:
  static constexpr uint32_t kSize = 256;
  std::array<EchoEvent, kSize> buf_{};
  std::array<std::atomic<bool>, kSize> ready_{};
  std::atomic<uint32_t> head_{0};
  uint32_t tail_ = 0;  // consumer only
};

struct Engine {
  bool initialized = false;
  ma_context context{};
  bool context_ok = false;

  // Devices.
  std::vector<DeviceEntry> devices[2];
  bool has_selection[2] = {false, false};
  ma_device_id selection[2]{};
  // Stops nobody asked for, until they turn out to be a loss (see device_watch.h).
  echo::DeviceWatch watch[2];

  // Output.
  ma_device playback{};
  bool playback_open = false;
  std::atomic<bool> stopping_playback{false};
  std::atomic<int64_t> latency_estimate{0};
  std::atomic<int64_t> latency_override{-1};
  std::unique_ptr<echo::Player> player;
  std::atomic<bool> hold_player{false};   // API is reconfiguring the player
  std::atomic<int> playback_cb_active{0};
  bool plan_uses_slot[kSlots] = {false, false};

  Slot slots[kSlots];
  EventQueue events;
  std::atomic<bool> calibrating{false};

  // Input (armed microphone).
  ma_device capture{};
  bool capture_open = false;
  bool capture_temporary = false;  // opened only for one recording
  std::atomic<bool> stopping_capture{false};
  std::atomic<int> capture_cb_active{0};
  std::vector<float> preroll;  // ring
  int64_t preroll_written = 0;  // total frames written to the ring (callback only)
  std::atomic<float> input_level_db{-120.0f};
  std::atomic<float> noise_floor_db{-60.0f};
  std::atomic<float> capture_peak{0.0f};

  // Recording.
  std::vector<float> capture_buf;
  std::atomic<int64_t> capture_len{0};
  std::atomic<int64_t> capture_preroll{0};
  std::atomic<int> record_request{0};     // 1: callback should begin a take
  std::atomic<bool> capturing{false};     // callback appends samples
  std::atomic<bool> take_open{false};     // a take awaits echo_capture_stop
  std::atomic<int32_t> take_flags{0};     // quality flags raised while recording
  int capture_slot = -1;
  int32_t capture_flags = 0;
  echo::Endpointer endpointer;
  bool speech_started = false;
};

Engine g;
std::mutex g_api_mutex;  // serializes API calls; never taken on audio threads
thread_local std::string g_error;

int32_t fail(const std::string& msg) {
  g_error = msg;
  return -1;
}

bool valid_slot(int32_t s) { return s >= 0 && s < kSlots; }
bool valid_kind(int32_t k) { return k == ECHO_DEVICE_OUTPUT || k == ECHO_DEVICE_INPUT; }

int64_t frames_to_us(int64_t f) { return f * 1000000 / kRate; }
int64_t us_to_frames(int64_t us) { return us * kRate / 1000000; }

int64_t latency_frames() {
  const int64_t o = g.latency_override.load(std::memory_order_relaxed);
  return o >= 0 ? o : g.latency_estimate.load(std::memory_order_relaxed);
}

int32_t copy_string(const std::string& s, char* buf, int32_t cap) {
  if (buf != nullptr && cap > 0) {
    const size_t n = std::min<size_t>(s.size(), static_cast<size_t>(cap - 1));
    std::memcpy(buf, s.data(), n);
    buf[n] = '\0';
  }
  return static_cast<int32_t>(s.size());
}

#if defined(_WIN32)
std::wstring widen(const char* utf8) {
  const int n = MultiByteToWideChar(CP_UTF8, 0, utf8, -1, nullptr, 0);
  std::wstring w(n > 0 ? n - 1 : 0, L'\0');
  if (n > 1) MultiByteToWideChar(CP_UTF8, 0, utf8, -1, w.data(), n);
  return w;
}
std::string narrow(const wchar_t* w) {
  const int n = WideCharToMultiByte(CP_UTF8, 0, w, -1, nullptr, 0, nullptr, nullptr);
  std::string s(n > 0 ? n - 1 : 0, '\0');
  if (n > 1) WideCharToMultiByte(CP_UTF8, 0, w, -1, s.data(), n, nullptr, nullptr);
  return s;
}
#endif

// Stable text id: the WASAPI endpoint id where available, else hex bytes.
std::string id_string(const ma_device_id& id) {
#if defined(_WIN32)
  if (g.context.backend == ma_backend_wasapi) {
    wchar_t w[65] = {};
    std::memcpy(w, id.wasapi, sizeof(id.wasapi));
    return narrow(w);
  }
#endif
  static const char* hex = "0123456789abcdef";
  const auto* b = reinterpret_cast<const unsigned char*>(&id);
  size_t len = sizeof(id);
  while (len > 0 && b[len - 1] == 0) --len;
  std::string s;
  for (size_t i = 0; i < len; ++i) {
    s += hex[b[i] >> 4];
    s += hex[b[i] & 15];
  }
  return s;
}

// ------------------------------------------------------------ callbacks ---

struct ScopeCounter {
  explicit ScopeCounter(std::atomic<int>& c) : c_(c) { c_.fetch_add(1, std::memory_order_acq_rel); }
  ~ScopeCounter() { c_.fetch_sub(1, std::memory_order_acq_rel); }
  std::atomic<int>& c_;
};

void playback_cb(ma_device*, void* out, const void*, ma_uint32 frames) {
  ScopeCounter scope(g.playback_cb_active);
  float* dst = static_cast<float*>(out);
  if (g.hold_player.load(std::memory_order_acquire) || !g.player) {
    std::memset(dst, 0, sizeof(float) * frames);
    return;
  }
  const bool before = g.player->active();
  const bool after = g.player->render(dst, static_cast<int>(frames), latency_frames());
  if (before && !after) g.events.push(ECHO_EVENT_PLAYBACK_FINISHED, 0, 0);
}

void capture_cb(ma_device*, void*, const void* in, ma_uint32 frames) {
  ScopeCounter scope(g.capture_cb_active);
  if (in == nullptr) return;
  const float* src = static_cast<const float*>(in);
  const int n = static_cast<int>(frames);

  // Meter.
  double acc = 0;
  float peak = g.capture_peak.load(std::memory_order_relaxed);
  for (int i = 0; i < n; ++i) {
    acc += static_cast<double>(src[i]) * src[i];
    peak = std::max(peak, std::fabs(src[i]));
  }
  g.capture_peak.store(peak, std::memory_order_relaxed);
  const float block_db = static_cast<float>(10.0 * std::log10(acc / std::max(n, 1) + 1e-12));
  const float prev = g.input_level_db.load(std::memory_order_relaxed);
  const float k = std::min(1.0f, n / (0.05f * kRate));  // ~50 ms smoothing
  g.input_level_db.store(prev + (block_db - prev) * k, std::memory_order_relaxed);

  // Begin a take: pre-roll from the ring, then append live input.
  if (g.record_request.exchange(0, std::memory_order_acq_rel) == 1) {
    const int64_t avail = std::min<int64_t>(g.preroll_written, kPrerollFrames);
    const int64_t ring = static_cast<int64_t>(g.preroll.size());
    for (int64_t i = 0; i < avail; ++i)
      g.capture_buf[static_cast<size_t>(i)] = g.preroll[static_cast<size_t>((g.preroll_written - avail + i) % ring)];
    g.capture_preroll.store(avail, std::memory_order_relaxed);
    g.capture_len.store(avail, std::memory_order_relaxed);
    g.endpointer.reset(g.preroll_written >= kRate / 5 ? g.noise_floor_db.load() : std::nan(""));
    g.endpointer.push(g.capture_buf.data(), static_cast<int>(avail));
    g.speech_started = false;
    g.capturing.store(true, std::memory_order_release);
  }

  if (g.capturing.load(std::memory_order_acquire)) {
    const int64_t len = g.capture_len.load(std::memory_order_relaxed);
    const int64_t room = static_cast<int64_t>(g.capture_buf.size()) - len;
    const int64_t m = std::max<int64_t>(0, std::min<int64_t>(n, room));
    std::memcpy(g.capture_buf.data() + len, src, sizeof(float) * static_cast<size_t>(m));
    g.capture_len.store(len + m, std::memory_order_release);
    const auto e = g.endpointer.push(src, static_cast<int>(m));
    if (!g.speech_started && g.endpointer.speech_start() >= 0) {
      g.speech_started = true;
      g.events.push(ECHO_EVENT_SPEECH_START, 0, frames_to_us(g.endpointer.speech_start()));
    }
    if (e == echo::EndpointEvent::speech_end) {
      g.events.push(ECHO_EVENT_SPEECH_END, 0, frames_to_us(g.endpointer.speech_end()));
      if (g.capture_flags & ECHO_CAPTURE_AUTO_STOP) {
        g.capturing.store(false, std::memory_order_release);
        g.events.push(ECHO_EVENT_CAPTURE_AUTO_STOPPED, 0, frames_to_us(len + m));
      }
    }
    if (m < n) {
      g.capturing.store(false, std::memory_order_release);
      g.take_flags.fetch_or(echo::kQualityTruncated);
      g.events.push(ECHO_EVENT_CAPTURE_LIMIT, 0, frames_to_us(len + m));
    }
  } else {
    // Armed, not recording: track the room so the next take starts calibrated.
    const float fl = g.noise_floor_db.load(std::memory_order_relaxed);
    const float rate = n / static_cast<float>(kRate);
    float next = block_db < fl ? fl + (block_db - fl) * std::min(1.0f, 30.0f * rate) : fl + std::min(block_db - fl, 5.0f * rate);
    g.noise_floor_db.store(std::clamp(next, -90.0f, -20.0f), std::memory_order_relaxed);
  }

  // Pre-roll ring is always fed.
  const int64_t ring = static_cast<int64_t>(g.preroll.size());
  for (int i = 0; i < n; ++i) g.preroll[static_cast<size_t>((g.preroll_written + i) % ring)] = src[i];
  g.preroll_written += n;
}

int64_t now_ms() {
  return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}

// How long a stopped device may take to come back before it counts as lost.
// One that follows the Windows default is moved by the audio library, which
// stops and restarts it (a Bluetooth headset can take a second or more); a
// chosen device is not moved, so its stop is real.
int64_t grace_ms(int kind) { return g.has_selection[kind] ? 300 : 2500; }

void notify_cb(const ma_device_notification* note) {
  if (note == nullptr) return;
  const bool is_out = note->pDevice == &g.playback;
  const bool is_in = note->pDevice == &g.capture;
  if (!is_out && !is_in) return;
  const int32_t kind = is_out ? ECHO_DEVICE_OUTPUT : ECHO_DEVICE_INPUT;
  switch (note->type) {
    case ma_device_notification_type_stopped: {
      const bool expected = is_out ? g.stopping_playback.load() : g.stopping_capture.load();
      if (expected) break;
      if (is_in && g.capturing.exchange(false)) g.take_flags.fetch_or(ECHO_QUALITY_INTERRUPTED);
      // Not yet a loss: the library may be moving it to another device.
      g.watch[kind].stopped(now_ms());
      break;
    }
    case ma_device_notification_type_started:
      g.watch[kind].running();
      break;
    case ma_device_notification_type_rerouted:
      if (is_out) {
        const int64_t period = g.playback.playback.internalPeriodSizeInFrames;
        const int64_t periods = g.playback.playback.internalPeriods;
        const int64_t rate = g.playback.playback.internalSampleRate;
        if (rate > 0) g.latency_estimate.store(period * periods * kRate / rate);
      }
      g.watch[kind].running();
      // One switch reroutes once per Windows role: tell the app once.
      if (g.watch[kind].changed(now_ms(), 1500)) g.events.push(ECHO_EVENT_DEVICE_CHANGED, kind, 0);
      break;
    default:
      break;
  }
}

// ------------------------------------------------------------- helpers ---

// Stops playback and waits until no callback is inside the player, so the
// caller may reconfigure the player or mutate slot data.
void hold_playback_locked() {
  g.hold_player.store(true, std::memory_order_release);
  while (g.playback_cb_active.load(std::memory_order_acquire) > 0) std::this_thread::yield();
}
void release_playback_locked() { g.hold_player.store(false, std::memory_order_release); }

void stop_playback_locked() {
  hold_playback_locked();
  if (g.player) g.player->stop();
  g.plan_uses_slot[0] = g.plan_uses_slot[1] = false;
  release_playback_locked();
}

void stop_playback_if_using(int slot) {
  if (g.plan_uses_slot[slot] && g.player && g.player->active()) stop_playback_locked();
}

void reset_analysis(Slot& s) {
  ++s.generation;
  s.analyzed = false;
  s.pitch = {};
  s.median_hz = 0.0f;
  s.semitones.clear();
  s.prosody = {};
}

void invalidate(Slot& s) {
  reset_analysis(s);
  s.quality = echo::assess_quality(s.pcm.data(), s.pcm.size(), kRate);
}

ma_device_id* selected(int kind) { return g.has_selection[kind] ? &g.selection[kind] : nullptr; }

int32_t open_playback_locked() {
  ma_device_config cfg = ma_device_config_init(ma_device_type_playback);
  cfg.playback.format = ma_format_f32;
  cfg.playback.channels = 1;
  cfg.playback.pDeviceID = selected(ECHO_DEVICE_OUTPUT);
  cfg.sampleRate = kRate;
  cfg.dataCallback = playback_cb;
  cfg.notificationCallback = notify_cb;
  cfg.performanceProfile = ma_performance_profile_low_latency;
  if (ma_device_init(&g.context, &cfg, &g.playback) != MA_SUCCESS) return fail("No audio output device is available.");
  // Estimated output latency: the device's internal buffer. Calibration can override it.
  const int64_t period = g.playback.playback.internalPeriodSizeInFrames;
  const int64_t periods = g.playback.playback.internalPeriods;
  const int64_t internal_rate = g.playback.playback.internalSampleRate;
  g.latency_estimate.store(internal_rate > 0 ? period * periods * kRate / internal_rate : 0);
  g.stopping_playback.store(false);
  g.watch[ECHO_DEVICE_OUTPUT].running();
  // The output stream runs continuously so the clock never restarts.
  if (ma_device_start(&g.playback) != MA_SUCCESS) {
    ma_device_uninit(&g.playback);
    return fail("Could not start audio output.");
  }
  g.playback_open = true;
  return 0;
}

void close_playback_locked() {
  if (!g.playback_open) return;
  stop_playback_locked();
  g.stopping_playback.store(true);
  ma_device_uninit(&g.playback);  // joins the audio thread
  g.playback_open = false;
  g.watch[ECHO_DEVICE_OUTPUT].running();
}

int32_t open_capture_locked(bool temporary) {
  if (g.capture_open) return 0;
  ma_device_config cfg = ma_device_config_init(ma_device_type_capture);
  cfg.capture.format = ma_format_f32;
  cfg.capture.channels = 1;
  cfg.capture.pDeviceID = selected(ECHO_DEVICE_INPUT);
  cfg.sampleRate = kRate;
  cfg.dataCallback = capture_cb;
  cfg.notificationCallback = notify_cb;
  cfg.performanceProfile = ma_performance_profile_low_latency;
  if (ma_device_init(&g.context, &cfg, &g.capture) != MA_SUCCESS)
    return fail("No microphone is available, or microphone access is denied.");
  g.preroll_written = 0;
  g.input_level_db.store(-120.0f);
  g.noise_floor_db.store(-60.0f);
  g.stopping_capture.store(false);
  g.watch[ECHO_DEVICE_INPUT].running();
  if (ma_device_start(&g.capture) != MA_SUCCESS) {
    ma_device_uninit(&g.capture);
    return fail("Could not start the microphone.");
  }
  g.capture_open = true;
  g.capture_temporary = temporary;
  return 0;
}

void close_capture_locked() {
  if (!g.capture_open) return;
  g.capturing.store(false);
  g.stopping_capture.store(true);
  ma_device_uninit(&g.capture);  // joins the audio thread
  g.capture_open = false;
  g.watch[ECHO_DEVICE_INPUT].running();
  g.capture_temporary = false;
  g.input_level_db.store(-120.0f);
}

int32_t enumerate_locked() {
  ma_device_info* out_infos = nullptr;
  ma_device_info* in_infos = nullptr;
  ma_uint32 out_n = 0, in_n = 0;
  if (ma_context_get_devices(&g.context, &out_infos, &out_n, &in_infos, &in_n) != MA_SUCCESS)
    return fail("Could not list audio devices.");
  auto fill = [](std::vector<DeviceEntry>& dst, const ma_device_info* src, ma_uint32 n) {
    dst.clear();
    for (ma_uint32 i = 0; i < n; ++i) {
      DeviceEntry e;
      e.name = src[i].name;
      e.raw = src[i].id;
      e.id = id_string(src[i].id);
      e.is_default = src[i].isDefault != 0;
      dst.push_back(std::move(e));
    }
  };
  fill(g.devices[ECHO_DEVICE_OUTPUT], out_infos, out_n);
  fill(g.devices[ECHO_DEVICE_INPUT], in_infos, in_n);
  return 0;
}

}  // namespace

extern "C" {

int32_t echo_engine_init(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (g.initialized) return 0;
  if (ma_context_init(nullptr, 0, nullptr, &g.context) != MA_SUCCESS)
    return fail("Could not initialize the audio system.");
  g.context_ok = true;
  g.player = std::make_unique<echo::Player>(kRate);
  g.capture_buf.assign(static_cast<size_t>(kRate) * kMaxCaptureSeconds, 0.0f);
  g.preroll.assign(kPrerollFrames * 2, 0.0f);
  echo::EndpointConfig ec;
  ec.sample_rate = kRate;
  g.endpointer = echo::Endpointer(ec);
  enumerate_locked();
  if (open_playback_locked() != 0) {
    const std::string err = g_error;
    ma_context_uninit(&g.context);
    g.context_ok = false;
    return fail(err);
  }
  g.initialized = true;
  return 0;
}

void echo_engine_shutdown(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return;
  close_capture_locked();
  close_playback_locked();
  ma_context_uninit(&g.context);
  g.context_ok = false;
  g.initialized = false;
}

int32_t echo_engine_sample_rate(void) { return kRate; }

const char* echo_last_error(void) { return g_error.c_str(); }

// ------------------------------------------------------------- devices ---

int32_t echo_devices_refresh(int32_t kind) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.context_ok) return fail("Engine not initialized.");
  if (!valid_kind(kind)) return fail("Invalid device kind.");
  if (enumerate_locked() != 0) return -1;
  return static_cast<int32_t>(g.devices[kind].size());
}

int32_t echo_device_count(int32_t kind) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  return valid_kind(kind) ? static_cast<int32_t>(g.devices[kind].size()) : 0;
}

int32_t echo_device_name(int32_t kind, int32_t index, char* buf, int32_t cap) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_kind(kind) || index < 0 || index >= static_cast<int32_t>(g.devices[kind].size()))
    return fail("Invalid device.");
  return copy_string(g.devices[kind][index].name, buf, cap);
}

int32_t echo_device_id(int32_t kind, int32_t index, char* buf, int32_t cap) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_kind(kind) || index < 0 || index >= static_cast<int32_t>(g.devices[kind].size()))
    return fail("Invalid device.");
  return copy_string(g.devices[kind][index].id, buf, cap);
}

int32_t echo_device_is_default(int32_t kind, int32_t index) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_kind(kind) || index < 0 || index >= static_cast<int32_t>(g.devices[kind].size())) return 0;
  return g.devices[kind][index].is_default ? 1 : 0;
}

int32_t echo_set_device(int32_t kind, const char* id) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return fail("Engine not initialized.");
  if (!valid_kind(kind)) return fail("Invalid device kind.");
  if (g.calibrating.load()) return fail("Calibration is running.");
  if (kind == ECHO_DEVICE_INPUT && g.take_open.load()) return fail("Stop recording first.");

  bool found = false;
  if (id != nullptr && id[0] != '\0') {
    enumerate_locked();
    for (const auto& d : g.devices[kind]) {
      if (d.id == id) {
        g.selection[kind] = d.raw;
        found = true;
        break;
      }
    }
  }
  const bool wanted_specific = id != nullptr && id[0] != '\0';
  g.has_selection[kind] = found;

  int32_t r = 0;
  if (kind == ECHO_DEVICE_OUTPUT) {
    close_playback_locked();
    r = open_playback_locked();
    if (r != 0 && found) {  // the chosen device failed: fall back to the default
      g.has_selection[kind] = false;
      r = open_playback_locked();
    }
  } else if (g.capture_open) {
    const bool temporary = g.capture_temporary;
    close_capture_locked();
    r = open_capture_locked(temporary);
    if (r != 0 && found) {
      g.has_selection[kind] = false;
      r = open_capture_locked(temporary);
    }
  }
  if (r != 0) return r;
  if (wanted_specific && !found) return fail("That device is not connected; using the Windows default.");
  return 0;
}

int32_t echo_current_device_name(int32_t kind, char* buf, int32_t cap) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_kind(kind)) return fail("Invalid device kind.");
  ma_device* dev = kind == ECHO_DEVICE_OUTPUT ? (g.playback_open ? &g.playback : nullptr)
                                              : (g.capture_open ? &g.capture : nullptr);
  if (dev == nullptr) {
    // Not open: report the selection, or the default device.
    for (const auto& d : g.devices[kind]) {
      if (g.has_selection[kind] ? std::memcmp(&d.raw, &g.selection[kind], sizeof(ma_device_id)) == 0 : d.is_default)
        return copy_string(d.name, buf, cap);
    }
    return copy_string("", buf, cap);
  }
  char name[MA_MAX_DEVICE_NAME_LENGTH + 1] = {};
  size_t len = 0;
  ma_device_get_name(dev, kind == ECHO_DEVICE_OUTPUT ? ma_device_type_playback : ma_device_type_capture, name,
                     sizeof(name), &len);
  return copy_string(name, buf, cap);
}

int32_t echo_poll_event(EchoEvent* out) {
  if (out == nullptr) return 0;
  // A device that stopped and stayed stopped is gone.
  for (int kind = 0; kind < 2; ++kind) {
    ma_device* dev = kind == ECHO_DEVICE_OUTPUT ? (g.playback_open ? &g.playback : nullptr)
                                                : (g.capture_open ? &g.capture : nullptr);
    const bool running = dev != nullptr && ma_device_get_state(dev) == ma_device_state_started;
    if (dev != nullptr && g.watch[kind].lost(now_ms(), grace_ms(kind), running)) {
      g.events.push(ECHO_EVENT_DEVICE_LOST, kind, 0);
    }
  }
  return g.events.pop(out) ? 1 : 0;
}

// --------------------------------------------------------------- media ---

// Per slot: [0] load, [1] analysis. See echo_slot_progress.
std::atomic<int32_t> g_progress[2][2] = {{-1, -1}, {-1, -1}};

// Treats denormal floats as zero on this thread for its lifetime. Decoded
// quiet passages can hold denormals (the resampler's filter tail), and every
// operation on one takes a slow path: downsampling 10 minutes of such audio
// took 9 s instead of 0.3 s. They are ~760 dB below full scale; zero is exact
// for any purpose here.
struct FlushDenormals {
#if ECHO_HAS_MXCSR
  unsigned int saved = _mm_getcsr();
  FlushDenormals() { _mm_setcsr(saved | 0x8040u); }  // FTZ | DAZ
  ~FlushDenormals() { _mm_setcsr(saved); }
#elif defined(__aarch64__)
  // FPCR.FZ (bit 24): the same on ARM64 phones.
  std::uint64_t saved = 0;
  FlushDenormals() {
    __asm__ volatile("mrs %0, fpcr" : "=r"(saved));
    __asm__ volatile("msr fpcr, %0" : : "r"(saved | (std::uint64_t{1} << 24)));
  }
  ~FlushDenormals() { __asm__ volatile("msr fpcr, %0" : : "r"(saved)); }
#else
  FlushDenormals() = default;
#endif
  FlushDenormals(const FlushDenormals&) = delete;
  FlushDenormals& operator=(const FlushDenormals&) = delete;
};

struct ProgressScope {
  std::atomic<int32_t>& p;
  explicit ProgressScope(std::atomic<int32_t>& p) : p(p) { p.store(0); }
  ~ProgressScope() { p.store(-1); }
};

int32_t echo_slot_progress(int32_t slot, int32_t kind) {
  if (!valid_slot(slot) || kind < 0 || kind > 1) return -1;
  return g_progress[slot][kind].load(std::memory_order_relaxed);
}

int32_t echo_load_file(int32_t slot, const char* utf8_path) {
  if (!valid_slot(slot) || utf8_path == nullptr) return fail("Invalid argument.");
  ProgressScope progress(g_progress[slot][0]);
  FlushDenormals ftz;
  {
    std::lock_guard<std::mutex> lock(g_api_mutex);
    if (!g.initialized) return fail("Engine not initialized.");
    if (g.take_open.load() && g.capture_slot == slot) return fail("Stop recording first.");
  }

  // Decode without holding the API lock: a long file takes seconds, and the
  // UI keeps polling position and events meanwhile. The lock is taken only
  // to swap the new audio in.
  ma_decoder_config dcfg = ma_decoder_config_init(ma_format_f32, 1, kRate);
  dcfg.resampling.linear.lpfOrder = MA_MAX_FILTER_ORDER;
  ma_decoder dec;
#if defined(_WIN32)
  const std::wstring wpath = widen(utf8_path);
  ma_result r = ma_decoder_init_file_w(wpath.c_str(), &dcfg, &dec);
#else
  ma_result r = ma_decoder_init_file(utf8_path, &dcfg, &dec);
#endif
  if (r != MA_SUCCESS) return fail("Unsupported or corrupt audio file. WAV, MP3 and FLAC are supported.");

  ma_uint64 total = 0;
  if (ma_decoder_get_length_in_pcm_frames(&dec, &total) != MA_SUCCESS) total = 0;
  if (total == 0) progress.p.store(-2);

  std::vector<float> pcm;
  if (total > 0) pcm.reserve(static_cast<size_t>(std::min<ma_uint64>(total, static_cast<ma_uint64>(kRate) * 60 * 30)));
  std::vector<float> chunk(16384);
  for (;;) {
    ma_uint64 read = 0;
    r = ma_decoder_read_pcm_frames(&dec, chunk.data(), chunk.size(), &read);
    pcm.insert(pcm.end(), chunk.begin(), chunk.begin() + static_cast<long>(read));
    if (total > 0) progress.p.store(static_cast<int32_t>(std::min<ma_uint64>(999, pcm.size() * 1000 / total)));
    if (r != MA_SUCCESS || read < chunk.size()) break;
    if (pcm.size() > static_cast<size_t>(kRate) * 60 * 30) break;  // 30 min cap
  }
  ma_decoder_uninit(&dec);
  if (pcm.empty()) return fail("The file contains no audio.");
  const echo::QualityReport quality = echo::assess_quality(pcm.data(), pcm.size(), kRate);

  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return fail("Engine not initialized.");
  if (g.take_open.load() && g.capture_slot == slot) return fail("Stop recording first.");
  stop_playback_if_using(slot);
  g.slots[slot].pcm = std::move(pcm);
  reset_analysis(g.slots[slot]);
  g.slots[slot].quality = quality;
  return 0;
}

int32_t echo_save_wav(int32_t slot, const char* utf8_path) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot) || utf8_path == nullptr) return fail("Invalid argument.");
  const auto& pcm = g.slots[slot].pcm;
  if (pcm.empty()) return fail("Nothing to save.");
  ma_encoder_config ecfg = ma_encoder_config_init(ma_encoding_format_wav, ma_format_f32, 1, kRate);
  ma_encoder enc;
#if defined(_WIN32)
  const std::wstring wpath = widen(utf8_path);
  ma_result r = ma_encoder_init_file_w(wpath.c_str(), &ecfg, &enc);
#else
  ma_result r = ma_encoder_init_file(utf8_path, &ecfg, &enc);
#endif
  if (r != MA_SUCCESS) return fail("Could not create the output file.");
  ma_uint64 written = 0;
  r = ma_encoder_write_pcm_frames(&enc, pcm.data(), pcm.size(), &written);
  ma_encoder_uninit(&enc);
  if (r != MA_SUCCESS || written != pcm.size()) return fail("Could not write the whole file.");
  return 0;
}

int64_t echo_slot_duration_us(int32_t slot) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot)) return 0;
  return frames_to_us(static_cast<int64_t>(g.slots[slot].pcm.size()));
}

// ------------------------------------------------------------- capture ---

int32_t echo_input_open(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return fail("Engine not initialized.");
  if (g.capture_open) {
    g.capture_temporary = false;  // now kept open on purpose
    return 0;
  }
  return open_capture_locked(false);
}

void echo_input_close(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (g.take_open.load()) {
    g.capture_temporary = true;  // close when the take is finished
    return;
  }
  close_capture_locked();
}

int32_t echo_input_is_open(void) { return g.capture_open ? 1 : 0; }
float echo_input_level_db(void) { return g.input_level_db.load(std::memory_order_relaxed); }
float echo_input_noise_floor_db(void) { return g.noise_floor_db.load(std::memory_order_relaxed); }

int32_t echo_capture_start_ex(int32_t slot, int32_t flags, int64_t trailing_silence_us) {
  return echo_capture_start_ex2(slot, flags, trailing_silence_us, 0);
}

int32_t echo_capture_start_ex2(int32_t slot, int32_t flags, int64_t trailing_silence_us, int64_t expected_speech_us) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return fail("Engine not initialized.");
  if (!valid_slot(slot)) return fail("Invalid slot.");
  if (g.take_open.load()) return fail("Already recording.");
  if (g.calibrating.load()) return fail("Calibration is running.");
  if (!(flags & ECHO_CAPTURE_KEEP_PLAYBACK)) stop_playback_locked();
  else stop_playback_if_using(slot);
  if (open_capture_locked(true) != 0) return -1;

  // Configure the take while the callback is not inside it.
  echo::EndpointConfig ec;
  ec.sample_rate = kRate;
  if (trailing_silence_us > 0) ec.trailing_silence_ms = static_cast<double>(trailing_silence_us) / 1000.0;
  if (expected_speech_us > 0) ec.expected_speech_ms = static_cast<double>(expected_speech_us) / 1000.0;
  g.capturing.store(false);
  while (g.capture_cb_active.load() > 0) std::this_thread::yield();
  g.endpointer = echo::Endpointer(ec);
  g.capture_slot = slot;
  g.capture_flags = flags;
  g.capture_len.store(0);
  g.capture_preroll.store(0);
  g.capture_peak.store(0.0f);
  g.take_flags.store(0);
  g.take_open.store(true);
  g.record_request.store(1, std::memory_order_release);
  return 0;
}

int32_t echo_capture_start(int32_t slot) { return echo_capture_start_ex(slot, 0, 0); }

int32_t echo_capture_stop(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.take_open.load()) return fail("Not recording.");
  g.record_request.store(0);
  g.capturing.store(false, std::memory_order_release);
  while (g.capture_cb_active.load(std::memory_order_acquire) > 0) std::this_thread::yield();
  g.take_open.store(false);

  int64_t len = g.capture_len.load(std::memory_order_acquire);
  // After an automatic stop, keep 250 ms after the last word, not the whole wait.
  if ((g.capture_flags & ECHO_CAPTURE_AUTO_STOP) && g.endpointer.ended() && g.endpointer.speech_end() > 0)
    len = std::min<int64_t>(len, g.endpointer.speech_end() + kRate / 4);
  Slot& s = g.slots[g.capture_slot];
  stop_playback_if_using(g.capture_slot);
  s.pcm.assign(g.capture_buf.begin(), g.capture_buf.begin() + len);
  invalidate(s);
  s.quality.flags |= g.take_flags.load();
  if (g.capture_temporary) close_capture_locked();
  if (len == 0) return fail("No audio was captured.");
  return 0;
}

int32_t echo_is_capturing(void) { return g.capturing.load() || g.record_request.load() ? 1 : 0; }
float echo_capture_peak(void) { return g.capture_peak.exchange(0.0f); }
int64_t echo_capture_elapsed_us(void) { return frames_to_us(g.capture_len.load()); }
int64_t echo_capture_preroll_us(void) { return frames_to_us(g.capture_preroll.load()); }

// ------------------------------------------------------------ playback ---

int32_t echo_play_plan(const EchoPlayItem* items, int32_t count, int32_t repeats, int64_t gap_us) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized || !g.playback_open) return fail("Audio output is not available.");
  if (items == nullptr || count <= 0) return fail("Nothing to play.");
  if (g.calibrating.load()) return fail("Calibration is running.");
  echo::PlayPlan plan;
  bool uses[kSlots] = {false, false};
  for (int32_t i = 0; i < count; ++i) {
    const auto& it = items[i];
    if (!valid_slot(it.slot)) return fail("Invalid slot.");
    if (g.take_open.load() && g.capture_slot == it.slot) return fail("Stop recording first.");
    const int64_t total = static_cast<int64_t>(g.slots[it.slot].pcm.size());
    if (total == 0) return fail(it.slot == 0 ? "No reference audio to play." : "No recording to play.");
    echo::PlayItem p;
    p.slot = it.slot;
    p.gain = std::isfinite(it.gain) ? it.gain : 1.0f;
    p.start = us_to_frames(std::max<int64_t>(0, it.start_us));
    p.end = it.end_us > 0 ? us_to_frames(it.end_us) : total;
    if (p.start >= total) return fail("Start is past the end of the audio.");
    uses[it.slot] = true;
    plan.items.push_back(p);
  }
  plan.repeats = repeats;
  plan.gap_frames = us_to_frames(std::max<int64_t>(0, gap_us));
  const std::array<echo::PcmView, 2> views{{{g.slots[0].pcm.data(), static_cast<int64_t>(g.slots[0].pcm.size())},
                                            {g.slots[1].pcm.data(), static_cast<int64_t>(g.slots[1].pcm.size())}}};
  hold_playback_locked();
  g.player->start(plan, views, g.player->speed());
  g.plan_uses_slot[0] = uses[0];
  g.plan_uses_slot[1] = uses[1];
  release_playback_locked();
  return 0;
}

int32_t echo_play(int32_t slot, int64_t start_us, int64_t end_us) {
  const EchoPlayItem item{slot, 1.0f, start_us, end_us};
  return echo_play_plan(&item, 1, 1, 0);
}

void echo_stop(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (g.initialized) stop_playback_locked();
}

int32_t echo_is_playing(void) { return g.player && g.player->active() ? 1 : 0; }

int32_t echo_set_speed(double speed) {
  if (!g.player) return fail("Engine not initialized.");
  if (!std::isfinite(speed)) return fail("Invalid speed.");
  g.player->set_speed(speed);
  return 0;
}

double echo_speed(void) { return g.player ? g.player->speed() : 1.0; }

void echo_set_slot_gain(int32_t slot, float gain) {
  if (g.player && valid_slot(slot)) g.player->set_slot_gain(slot, gain);
}

int32_t echo_play_position(EchoPlayPosition* out) {
  if (out == nullptr) return fail("Invalid argument.");
  *out = {ECHO_PLAY_IDLE, -1, -1, -1, -1};
  if (!g.player) return 0;
  const auto p = g.player->position_at(g.player->output_frames() - latency_frames());
  out->state = static_cast<int32_t>(p.state);
  out->item = p.item;
  out->repeat = p.repeat;
  out->slot = p.slot;
  out->position_us = p.state == echo::PlayState::item || p.state == echo::PlayState::gap
                         ? frames_to_us(std::max<int64_t>(0, p.source_frame))
                         : -1;
  return 0;
}

int64_t echo_play_position_us(void) {
  EchoPlayPosition p;
  echo_play_position(&p);
  return p.position_us;
}

int32_t echo_playing_slot(void) {
  EchoPlayPosition p;
  echo_play_position(&p);
  return g.player && g.player->active() ? p.slot : -1;
}

int64_t echo_output_latency_us(void) { return frames_to_us(latency_frames()); }

void echo_set_output_latency_us(int64_t us) {
  g.latency_override.store(us < 0 ? -1 : us_to_frames(us), std::memory_order_relaxed);
}

// ------------------------------------------------------------ analysis ---

int32_t echo_analyze(int32_t slot) {
  if (!valid_slot(slot)) return fail("Invalid slot.");
  ProgressScope progress(g_progress[slot][1]);
  FlushDenormals ftz;
  std::vector<float> pcm;
  uint64_t generation = 0;
  {
    std::lock_guard<std::mutex> lock(g_api_mutex);
    Slot& s = g.slots[slot];
    if (s.pcm.empty()) return fail("Nothing to analyze.");
    if (s.analyzed) return static_cast<int32_t>(s.pitch.hz.size());
    pcm = s.pcm;  // a copy: the slot may be replaced meanwhile
    generation = s.generation;
  }
  // The expensive part runs without the API lock, so playback position and
  // event polling stay responsive while a long recording is analyzed.
  const echo::ProgressSink decimating{&progress.p, 0, 200};
  const std::vector<float> x16 = echo::decimate(pcm.data(), pcm.size(), kAnalysisFactor, &decimating);
  pcm = {};
  echo::ProgressSink tracking{&progress.p, 200, 980};
  echo::PitchConfig cfg;
  cfg.sample_rate = kRate / kAnalysisFactor;
  cfg.progress = &tracking;
  echo::PitchTrack pitch = echo::extract_pitch(x16.data(), x16.size(), cfg);
  progress.p.store(990);
  const float median_hz = echo::median_voiced_hz(pitch);
  std::vector<float> semitones = echo::to_semitones(pitch, median_hz);
  echo::Prosody prosody = echo::analyze_prosody(x16.data(), x16.size(), cfg.sample_rate, pitch, semitones);

  std::lock_guard<std::mutex> lock(g_api_mutex);
  Slot& s = g.slots[slot];
  if (s.generation != generation) return fail("The audio changed during analysis. Try again.");
  if (!s.analyzed) {
    s.pitch = std::move(pitch);
    s.median_hz = median_hz;
    s.semitones = std::move(semitones);
    s.prosody = std::move(prosody);
    s.analyzed = true;
  }
  return static_cast<int32_t>(s.pitch.hz.size());
}

int64_t echo_pitch_hop_us(int32_t slot) {
  if (!valid_slot(slot)) return 0;
  return static_cast<int64_t>(std::llround(g.slots[slot].pitch.hop_s * 1e6));
}

float echo_pitch_median_hz(int32_t slot) { return valid_slot(slot) ? g.slots[slot].median_hz : 0.0f; }

float echo_pitch_voiced_fraction(int32_t slot) {
  return valid_slot(slot) ? echo::voiced_fraction(g.slots[slot].pitch) : 0.0f;
}

int32_t echo_copy_pitch(int32_t slot, float* hz, float* confidence, float* semitones, int32_t max_frames) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot)) return fail("Invalid slot.");
  const Slot& s = g.slots[slot];
  if (!s.analyzed) return fail("Analyze the slot first.");
  const int32_t n = std::min<int32_t>(max_frames, static_cast<int32_t>(s.pitch.hz.size()));
  for (int32_t i = 0; i < n; ++i) {
    if (hz) hz[i] = s.pitch.hz[i];
    if (confidence) confidence[i] = s.pitch.confidence[i];
    if (semitones) semitones[i] = s.semitones[i];
  }
  return n;
}

int32_t echo_copy_intensity(int32_t slot, float* db, int32_t max_frames) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot) || db == nullptr) return fail("Invalid argument.");
  const Slot& s = g.slots[slot];
  if (!s.analyzed) return fail("Analyze the slot first.");
  const int32_t n = std::min<int32_t>(max_frames, static_cast<int32_t>(s.prosody.intensity_db.size()));
  std::copy(s.prosody.intensity_db.begin(), s.prosody.intensity_db.begin() + n, db);
  return n;
}

int32_t echo_prosody(int32_t slot, EchoProsody* out) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot) || out == nullptr) return fail("Invalid argument.");
  const Slot& s = g.slots[slot];
  if (!s.analyzed) return fail("Analyze the slot first.");
  const auto& p = s.prosody;
  out->speech_start_us = p.speech_start_s < 0 ? -1 : std::llround(p.speech_start_s * 1e6);
  out->speech_end_us = p.speech_end_s < 0 ? -1 : std::llround(p.speech_end_s * 1e6);
  out->speech_level_db = p.speech_level_db;
  out->speaking_rate = p.speaking_rate;
  out->articulation_rate = p.articulation_rate;
  out->pitch_range_st = p.pitch_range_st;
  out->pauses = static_cast<int32_t>(p.pauses.size());
  out->nuclei = static_cast<int32_t>(p.nuclei.size());
  return 0;
}

int32_t echo_copy_pauses(int32_t slot, int64_t* start_us, int64_t* end_us, int32_t max) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot)) return fail("Invalid slot.");
  const Slot& s = g.slots[slot];
  if (!s.analyzed) return fail("Analyze the slot first.");
  const int32_t n = std::min<int32_t>(max, static_cast<int32_t>(s.prosody.pauses.size()));
  for (int32_t i = 0; i < n; ++i) {
    if (start_us) start_us[i] = std::llround(s.prosody.pauses[i].start_s * 1e6);
    if (end_us) end_us[i] = std::llround(s.prosody.pauses[i].end_s * 1e6);
  }
  return n;
}

namespace {

int32_t fail_into(char* err, int32_t cap, const std::string& msg) {
  if (err && cap > 0) {
    const auto n = std::min<std::size_t>(msg.size(), static_cast<std::size_t>(cap - 1));
    std::memcpy(err, msg.data(), n);
    err[n] = '\0';
  }
  return -1;
}

}  // namespace

int32_t echo_analyze_file_to(const char* in_path, const char* out_path, char* err, int32_t err_cap) {
  if (in_path == nullptr || out_path == nullptr) return fail_into(err, err_cap, "Invalid argument.");
  FlushDenormals ftz;
  ma_decoder_config dcfg = ma_decoder_config_init(ma_format_f32, 1, kRate);
  dcfg.resampling.linear.lpfOrder = MA_MAX_FILTER_ORDER;
  ma_decoder dec;
#if defined(_WIN32)
  ma_result r = ma_decoder_init_file_w(widen(in_path).c_str(), &dcfg, &dec);
#else
  ma_result r = ma_decoder_init_file(in_path, &dcfg, &dec);
#endif
  if (r != MA_SUCCESS) return fail_into(err, err_cap, "Unsupported or corrupt audio file.");
  std::vector<float> pcm;
  std::vector<float> chunk(1 << 15);
  for (;;) {
    ma_uint64 read = 0;
    r = ma_decoder_read_pcm_frames(&dec, chunk.data(), chunk.size(), &read);
    pcm.insert(pcm.end(), chunk.begin(), chunk.begin() + static_cast<long>(read));
    if (r != MA_SUCCESS || read < chunk.size()) break;
  }
  ma_decoder_uninit(&dec);
  if (pcm.empty()) return fail_into(err, err_cap, "The file contains no audio.");

  const auto x16 = echo::decimate(pcm.data(), pcm.size(), kAnalysisFactor);
  std::vector<float>().swap(pcm);
  echo::PitchConfig cfg;
  cfg.sample_rate = kRate / kAnalysisFactor;
  const auto pitch = echo::extract_pitch(x16.data(), x16.size(), cfg);
  const float median = echo::median_voiced_hz(pitch);
  const auto semitones = echo::to_semitones(pitch, median);
  const auto prosody = echo::analyze_prosody(x16.data(), x16.size(), cfg.sample_rate, pitch, semitones);

  const auto frames = static_cast<int32_t>(pitch.hz.size());
  std::vector<float> intensity(prosody.intensity_db);
  intensity.resize(static_cast<std::size_t>(frames), -120.0f);

FILE* f = nullptr;
#if defined(_WIN32)
  if (_wfopen_s(&f, widen(out_path).c_str(), L"wb") != 0) f = nullptr;
#else
  f = std::fopen(out_path, "wb");
#endif
  if (f == nullptr) return fail_into(err, err_cap, "Can't write the feature file.");
  const int32_t zero = 0;
  const float zf = 0.0f;
  bool ok = std::fwrite("ECHOFT01", 1, 8, f) == 8;
  ok = ok && std::fwrite(&frames, 4, 1, f) == 1 && std::fwrite(&zero, 4, 1, f) == 1;
  ok = ok && std::fwrite(&pitch.hop_s, 8, 1, f) == 1;
  ok = ok && std::fwrite(&median, 4, 1, f) == 1;
  ok = ok && std::fwrite(&prosody.pitch_range_st, 4, 1, f) == 1;
  ok = ok && std::fwrite(&prosody.speech_level_db, 4, 1, f) == 1;
  ok = ok && std::fwrite(&zf, 4, 1, f) == 1;
  const std::size_t n = static_cast<std::size_t>(frames);
  ok = ok && std::fwrite(pitch.hz.data(), 4, n, f) == n;
  ok = ok && std::fwrite(pitch.confidence.data(), 4, n, f) == n;
  ok = ok && std::fwrite(semitones.data(), 4, n, f) == n;
  ok = ok && std::fwrite(intensity.data(), 4, n, f) == n;
  ok = (std::fclose(f) == 0) && ok;
  if (!ok) return fail_into(err, err_cap, "Writing the feature file failed (disk full?).");
  return frames;
}

int32_t echo_copy_nuclei(int32_t slot, EchoNucleus* out, int32_t max) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot) || out == nullptr) return fail("Invalid argument.");
  const Slot& s = g.slots[slot];
  if (!s.analyzed) return fail("Analyze the slot first.");
  const int32_t n = std::min<int32_t>(max, static_cast<int32_t>(s.prosody.nuclei.size()));
  for (int32_t i = 0; i < n; ++i) {
    const auto& nu = s.prosody.nuclei[i];
    out[i].time_us = std::llround(nu.time_s * 1e6);
    out[i].start_us = std::llround(nu.start_s * 1e6);
    out[i].end_us = std::llround(nu.end_s * 1e6);
    out[i].intensity_db = nu.intensity_db;
    out[i].pitch_st = nu.pitch_st;
    out[i].excursion_st = nu.excursion_st;
    out[i].prominence = nu.prominence;
    out[i].prominent = nu.prominent ? 1 : 0;
  }
  return n;
}

int32_t echo_slot_quality(int32_t slot, EchoQuality* out) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot) || out == nullptr) return fail("Invalid argument.");
  const Slot& s = g.slots[slot];
  if (s.pcm.empty()) return fail("Slot is empty.");
  const auto& q = s.quality;
  *out = {q.peak_dbfs, q.clip_fraction, q.noise_floor_db, q.speech_level_db, q.snr_db, q.dropouts, q.flags};
  return 0;
}

// --------------------------------------------------------- calibration ---

namespace {
struct DuplexRun {
  const echo::ClickTrain* train = nullptr;
  std::vector<float> recorded;
  std::atomic<int64_t> pos{0};
};
DuplexRun* g_duplex = nullptr;

void duplex_cb(ma_device*, void* out, const void* in, ma_uint32 frames) {
  DuplexRun* run = g_duplex;
  float* dst = static_cast<float*>(out);
  const float* src = static_cast<const float*>(in);
  if (run == nullptr) {
    std::memset(dst, 0, sizeof(float) * frames);
    return;
  }
  const int64_t p = run->pos.load(std::memory_order_relaxed);
  const int64_t total = static_cast<int64_t>(run->train->signal.size());
  for (ma_uint32 i = 0; i < frames; ++i) {
    const int64_t k = p + i;
    dst[i] = k < total ? run->train->signal[static_cast<size_t>(k)] : 0.0f;
    if (k < total && src != nullptr) run->recorded[static_cast<size_t>(k)] = src[i];
  }
  run->pos.store(p + frames, std::memory_order_release);
}
}  // namespace

int32_t echo_measure_round_trip(EchoLoopback* out) {
  if (out == nullptr) return fail("Invalid argument.");
  *out = {-1.0, -1.0, 0.0, 0, 0.0f};
  echo::LoopbackConfig cfg;
  const auto train = echo::make_click_train(cfg);
  DuplexRun run;
  run.train = &train;
  run.recorded.assign(train.signal.size(), 0.0f);
  ma_device duplex;
  {
    std::lock_guard<std::mutex> lock(g_api_mutex);
    if (!g.initialized) return fail("Engine not initialized.");
    if (g.take_open.load()) return fail("Stop recording first.");
    if (g.calibrating.exchange(true)) return fail("Calibration is already running.");
    stop_playback_locked();
    ma_device_config dc = ma_device_config_init(ma_device_type_duplex);
    dc.playback.format = ma_format_f32;
    dc.playback.channels = 1;
    dc.playback.pDeviceID = selected(ECHO_DEVICE_OUTPUT);
    dc.capture.format = ma_format_f32;
    dc.capture.channels = 1;
    dc.capture.pDeviceID = selected(ECHO_DEVICE_INPUT);
    dc.sampleRate = kRate;
    dc.dataCallback = duplex_cb;
    dc.performanceProfile = ma_performance_profile_low_latency;
    g_duplex = &run;
    if (ma_device_init(&g.context, &dc, &duplex) != MA_SUCCESS) {
      g_duplex = nullptr;
      g.calibrating.store(false);
      return fail("Could not open the speakers and microphone together.");
    }
    if (ma_device_start(&duplex) != MA_SUCCESS) {
      ma_device_uninit(&duplex);
      g_duplex = nullptr;
      g.calibrating.store(false);
      return fail("Could not start the calibration stream.");
    }
  }
  // Wait outside the lock so meters and polling keep working.
  const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(10);
  while (run.pos.load(std::memory_order_acquire) < static_cast<int64_t>(train.signal.size()) &&
         std::chrono::steady_clock::now() < deadline)
    std::this_thread::sleep_for(std::chrono::milliseconds(20));

  double input_buffer_ms = 0;
  {
    std::lock_guard<std::mutex> lock(g_api_mutex);
    const int64_t period = duplex.capture.internalPeriodSizeInFrames;
    const int64_t rate = duplex.capture.internalSampleRate;
    input_buffer_ms = rate > 0 ? 1000.0 * static_cast<double>(period) / static_cast<double>(rate) : 0.0;
    ma_device_uninit(&duplex);
    g_duplex = nullptr;
    g.calibrating.store(false);
  }
  if (run.pos.load() < static_cast<int64_t>(train.signal.size())) return fail("The calibration stream stalled.");

  const auto r = echo::estimate_round_trip(run.recorded.data(), run.recorded.size(), train, cfg);
  out->detected = r.detected;
  out->confidence = r.confidence;
  out->spread_ms = r.spread_ms;
  if (r.round_trip_s < 0) {
    return fail("The microphone did not hear the test clicks. Turn the volume up, or use speakers instead of headphones.");
  }
  out->round_trip_ms = r.round_trip_s * 1000.0;
  out->output_latency_ms = std::max(0.0, out->round_trip_ms - input_buffer_ms);
  return 0;
}

}  // extern "C"
