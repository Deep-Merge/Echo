// Echo audio engine: miniaudio devices, slot storage and the C ABI.
#include "echo_native.h"

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstring>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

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

#include "pitch.h"

namespace {

constexpr int kRate = 48000;           // playback and capture stream
constexpr int kAnalysisFactor = 3;     // 48 kHz -> 16 kHz analysis stream
constexpr int kMaxCaptureSeconds = 120;
constexpr int kSlots = 2;

struct Slot {
  std::vector<float> pcm;  // mono f32 at kRate
  bool analyzed = false;
  echo::PitchTrack pitch;
  float median_hz = 0.0f;
  std::vector<float> semitones;
};

struct Engine {
  bool initialized = false;
  ma_context context{};
  ma_device playback{};
  ma_device capture{};
  bool capture_open = false;
  int64_t latency_frames = 0;

  Slot slots[kSlots];

  // Playback state shared with the audio thread.
  std::atomic<int> play_slot{-1};
  std::atomic<int64_t> play_cursor{0};   // next frame to hand to the device
  std::atomic<int64_t> play_end{0};
  std::atomic<bool> playing{false};
  std::atomic<int> callback_active{0};   // playback callback in progress

  // Capture state shared with the audio thread.
  std::vector<float> capture_buf;
  std::atomic<int64_t> capture_len{0};
  std::atomic<bool> capturing{false};
  std::atomic<float> capture_peak{0.0f};
  int capture_slot = -1;
};

Engine g;
std::mutex g_api_mutex;  // serializes API calls; never taken on audio threads
thread_local std::string g_error;

int32_t fail(const std::string& msg) {
  g_error = msg;
  return -1;
}

bool valid_slot(int32_t s) { return s >= 0 && s < kSlots; }

int64_t frames_to_us(int64_t f) { return f * 1000000 / kRate; }
int64_t us_to_frames(int64_t us) { return us * kRate / 1000000; }

struct CallbackScope {
  CallbackScope() { g.callback_active.fetch_add(1); }
  ~CallbackScope() { g.callback_active.fetch_sub(1); }
};

void playback_cb(ma_device*, void* out, const void*, ma_uint32 frames) {
  CallbackScope scope;
  float* dst = static_cast<float*>(out);
  std::memset(dst, 0, sizeof(float) * frames);
  if (!g.playing.load()) return;
  const int s = g.play_slot.load();
  if (s < 0) return;
  const auto& pcm = g.slots[s].pcm;
  int64_t cur = g.play_cursor.load(std::memory_order_relaxed);
  const int64_t end = std::min<int64_t>(g.play_end.load(), pcm.size());
  const int64_t n = std::max<int64_t>(0, std::min<int64_t>(frames, end - cur));
  if (n > 0) std::memcpy(dst, pcm.data() + cur, sizeof(float) * n);
  cur += frames;  // the clock advances with the device, even past the end
  g.play_cursor.store(cur, std::memory_order_release);
  // Keep "playing" until the tail has drained through the output latency.
  if (cur >= end + g.latency_frames) g.playing.store(false, std::memory_order_release);
}

void capture_cb(ma_device*, void*, const void* in, ma_uint32 frames) {
  if (!g.capturing.load(std::memory_order_acquire) || in == nullptr) return;
  const float* src = static_cast<const float*>(in);
  const int64_t len = g.capture_len.load(std::memory_order_relaxed);
  const int64_t room = static_cast<int64_t>(g.capture_buf.size()) - len;
  const int64_t n = std::max<int64_t>(0, std::min<int64_t>(frames, room));
  float peak = g.capture_peak.load(std::memory_order_relaxed);
  for (int64_t i = 0; i < n; ++i) {
    g.capture_buf[len + i] = src[i];
    peak = std::max(peak, std::fabs(src[i]));
  }
  g.capture_peak.store(peak, std::memory_order_relaxed);
  g.capture_len.store(len + n, std::memory_order_release);
}

#if defined(_WIN32)
std::wstring widen(const char* utf8) {
  const int n = MultiByteToWideChar(CP_UTF8, 0, utf8, -1, nullptr, 0);
  std::wstring w(n > 0 ? n - 1 : 0, L'\0');
  if (n > 1) MultiByteToWideChar(CP_UTF8, 0, utf8, -1, w.data(), n);
  return w;
}
#endif

// Stops playback and waits until no playback callback is still reading slot
// data or the cursor, so callers may then mutate them safely.
void stop_playback_locked() {
  g.playing.store(false);
  while (g.callback_active.load() > 0) std::this_thread::yield();
  g.play_slot.store(-1);
}

void invalidate(Slot& s) {
  s.analyzed = false;
  s.pitch = {};
  s.median_hz = 0.0f;
  s.semitones.clear();
}

}  // namespace

extern "C" {

int32_t echo_engine_init(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (g.initialized) return 0;
  if (ma_context_init(nullptr, 0, nullptr, &g.context) != MA_SUCCESS)
    return fail("Could not initialize the audio system.");

  ma_device_config cfg = ma_device_config_init(ma_device_type_playback);
  cfg.playback.format = ma_format_f32;
  cfg.playback.channels = 1;
  cfg.sampleRate = kRate;
  cfg.dataCallback = playback_cb;
  cfg.performanceProfile = ma_performance_profile_low_latency;
  if (ma_device_init(&g.context, &cfg, &g.playback) != MA_SUCCESS) {
    ma_context_uninit(&g.context);
    return fail("No audio output device is available.");
  }
  // Estimated output latency: the device's internal buffer. Real end-to-end
  // latency (driver + hardware) must be measured on each device (M0 test).
  const int64_t period = g.playback.playback.internalPeriodSizeInFrames;
  const int64_t periods = g.playback.playback.internalPeriods;
  const int64_t internal_rate = g.playback.playback.internalSampleRate;
  g.latency_frames = internal_rate > 0 ? period * periods * kRate / internal_rate : 0;

  // The output stream runs continuously so the clock never restarts.
  if (ma_device_start(&g.playback) != MA_SUCCESS) {
    ma_device_uninit(&g.playback);
    ma_context_uninit(&g.context);
    return fail("Could not start audio output.");
  }
  g.capture_buf.assign(static_cast<size_t>(kRate) * kMaxCaptureSeconds, 0.0f);
  g.initialized = true;
  return 0;
}

void echo_engine_shutdown(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return;
  g.capturing.store(false);
  if (g.capture_open) { ma_device_uninit(&g.capture); g.capture_open = false; }
  stop_playback_locked();
  ma_device_uninit(&g.playback);
  ma_context_uninit(&g.context);
  g.initialized = false;
}

int32_t echo_engine_sample_rate(void) { return kRate; }

const char* echo_last_error(void) { return g_error.c_str(); }

int32_t echo_load_file(int32_t slot, const char* utf8_path) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return fail("Engine not initialized.");
  if (!valid_slot(slot) || utf8_path == nullptr) return fail("Invalid argument.");
  if (g.capturing.load()) return fail("Stop recording first.");

  ma_decoder_config dcfg = ma_decoder_config_init(ma_format_f32, 1, kRate);
  dcfg.resampling.linear.lpfOrder = MA_MAX_FILTER_ORDER;
  ma_decoder dec;
#if defined(_WIN32)
  const std::wstring wpath = widen(utf8_path);
  ma_result r = ma_decoder_init_file_w(wpath.c_str(), &dcfg, &dec);
#else
  ma_result r = ma_decoder_init_file(utf8_path, &dcfg, &dec);
#endif
  if (r != MA_SUCCESS)
    return fail("Unsupported or corrupt audio file. WAV, MP3 and FLAC are supported.");

  std::vector<float> pcm;
  std::vector<float> chunk(4096);
  for (;;) {
    ma_uint64 read = 0;
    r = ma_decoder_read_pcm_frames(&dec, chunk.data(), chunk.size(), &read);
    pcm.insert(pcm.end(), chunk.begin(), chunk.begin() + static_cast<long>(read));
    if (r != MA_SUCCESS || read < chunk.size()) break;
    if (pcm.size() > static_cast<size_t>(kRate) * 60 * 30) break;  // 30 min cap
  }
  ma_decoder_uninit(&dec);
  if (pcm.empty()) return fail("The file contains no audio.");

  if (g.play_slot.load() == slot) stop_playback_locked();
  g.slots[slot].pcm = std::move(pcm);
  invalidate(g.slots[slot]);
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

int32_t echo_capture_start(int32_t slot) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return fail("Engine not initialized.");
  if (!valid_slot(slot)) return fail("Invalid slot.");
  if (g.capture_open) return fail("Already recording.");
  stop_playback_locked();

  ma_device_config cfg = ma_device_config_init(ma_device_type_capture);
  cfg.capture.format = ma_format_f32;
  cfg.capture.channels = 1;
  cfg.sampleRate = kRate;
  cfg.dataCallback = capture_cb;
  if (ma_device_init(&g.context, &cfg, &g.capture) != MA_SUCCESS)
    return fail("No microphone is available, or microphone access is denied.");
  g.capture_open = true;
  g.capture_slot = slot;
  g.capture_len.store(0);
  g.capture_peak.store(0.0f);
  g.capturing.store(true, std::memory_order_release);
  if (ma_device_start(&g.capture) != MA_SUCCESS) {
    g.capturing.store(false);
    ma_device_uninit(&g.capture);
    g.capture_open = false;
    return fail("Could not start the microphone.");
  }
  return 0;
}

int32_t echo_capture_stop(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.capture_open) return fail("Not recording.");
  g.capturing.store(false, std::memory_order_release);
  ma_device_uninit(&g.capture);  // joins the audio thread
  g.capture_open = false;
  const int64_t len = g.capture_len.load(std::memory_order_acquire);
  Slot& s = g.slots[g.capture_slot];
  s.pcm.assign(g.capture_buf.begin(), g.capture_buf.begin() + len);
  invalidate(s);
  if (len == 0) return fail("No audio was captured.");
  return 0;
}

int32_t echo_is_capturing(void) { return g.capturing.load() ? 1 : 0; }

float echo_capture_peak(void) { return g.capture_peak.exchange(0.0f); }

int64_t echo_capture_elapsed_us(void) { return frames_to_us(g.capture_len.load()); }

int32_t echo_play(int32_t slot, int64_t start_us, int64_t end_us) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!g.initialized) return fail("Engine not initialized.");
  if (!valid_slot(slot)) return fail("Invalid slot.");
  if (g.capture_open) return fail("Stop recording first.");
  const int64_t total = static_cast<int64_t>(g.slots[slot].pcm.size());
  if (total == 0) return fail("Nothing to play.");
  const int64_t a = std::clamp<int64_t>(us_to_frames(std::max<int64_t>(0, start_us)), 0, total);
  const int64_t b = end_us > 0 ? std::clamp<int64_t>(us_to_frames(end_us), a, total) : total;
  stop_playback_locked();
  g.play_slot.store(slot, std::memory_order_release);
  g.play_cursor.store(a, std::memory_order_release);
  g.play_end.store(b, std::memory_order_release);
  g.playing.store(true, std::memory_order_release);
  return 0;
}

void echo_stop(void) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  stop_playback_locked();
}

int32_t echo_is_playing(void) { return g.playing.load() ? 1 : 0; }

int32_t echo_playing_slot(void) { return g.playing.load() ? g.play_slot.load() : -1; }

int64_t echo_play_position_us(void) {
  if (!g.playing.load(std::memory_order_acquire)) return -1;
  const int64_t audible = g.play_cursor.load(std::memory_order_acquire) - g.latency_frames;
  const int64_t end = g.play_end.load();
  return frames_to_us(std::clamp<int64_t>(audible, 0, end));
}

int64_t echo_output_latency_us(void) { return frames_to_us(g.latency_frames); }

int32_t echo_analyze(int32_t slot) {
  std::lock_guard<std::mutex> lock(g_api_mutex);
  if (!valid_slot(slot)) return fail("Invalid slot.");
  Slot& s = g.slots[slot];
  if (s.pcm.empty()) return fail("Nothing to analyze.");
  if (!s.analyzed) {
    const auto x16 = echo::decimate(s.pcm.data(), s.pcm.size(), kAnalysisFactor);
    echo::PitchConfig cfg;
    cfg.sample_rate = kRate / kAnalysisFactor;
    s.pitch = echo::extract_pitch(x16.data(), x16.size(), cfg);
    s.median_hz = echo::median_voiced_hz(s.pitch);
    s.semitones = echo::to_semitones(s.pitch, s.median_hz);
    s.analyzed = true;
  }
  return static_cast<int32_t>(s.pitch.hz.size());
}

int64_t echo_pitch_hop_us(int32_t slot) {
  if (!valid_slot(slot)) return 0;
  return static_cast<int64_t>(std::llround(g.slots[slot].pitch.hop_s * 1e6));
}

float echo_pitch_median_hz(int32_t slot) {
  return valid_slot(slot) ? g.slots[slot].median_hz : 0.0f;
}

float echo_pitch_voiced_fraction(int32_t slot) {
  return valid_slot(slot) ? echo::voiced_fraction(g.slots[slot].pitch) : 0.0f;
}

int32_t echo_copy_pitch(int32_t slot, float* hz, float* confidence, float* semitones,
                        int32_t max_frames) {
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

}  // extern "C"
