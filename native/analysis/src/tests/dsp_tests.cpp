// Offline tests for the D2 engine DSP: playback sequencer and speed (clock
// accuracy), end-of-speech detection, quality gate, prosody features and
// loopback latency estimation. Synthetic fixtures only; no audio devices.
// Exit code = number of failures.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <random>
#include <string>
#include <vector>

#include "device_watch.h"
#include "endpoint.h"
#include "loopback.h"
#include "pitch.h"
#include "player.h"
#include "prosody.h"
#include "quality.h"

namespace {

constexpr double kPi = 3.14159265358979323846;
constexpr int kRate = 48000;
int failures = 0;

void check(const char* name, bool ok, const std::string& detail = "") {
  std::printf("%s  %-58s %s\n", ok ? "PASS" : "FAIL", name, detail.c_str());
  if (!ok) ++failures;
}

template <typename... A>
std::string fmt(const char* f, A... a) {
  char buf[256];
  std::snprintf(buf, sizeof buf, f, a...);
  return buf;
}

// Voice-like harmonic tone.
void add_voice(std::vector<float>& x, int sr, double t0, double dur, double hz, double amp, bool hann) {
  const int64_t a = static_cast<int64_t>(t0 * sr), n = static_cast<int64_t>(dur * sr);
  if (static_cast<int64_t>(x.size()) < a + n) x.resize(static_cast<size_t>(a + n), 0.0f);
  double phase = 0;
  for (int64_t i = 0; i < n; ++i) {
    phase += 2 * kPi * hz / sr;
    double v = 0;
    for (int k = 1; k <= 8; ++k) v += std::sin(k * phase) / k;
    const double env = hann ? 0.5 - 0.5 * std::cos(2 * kPi * (i + 0.5) / n)
                            : std::min({1.0, i / (0.01 * sr), (n - i) / (0.01 * sr)});
    x[static_cast<size_t>(a + i)] += static_cast<float>(amp * env * v);
  }
}

void add_noise(std::vector<float>& x, double dbfs, unsigned seed) {
  std::mt19937 rng(seed);
  std::normal_distribution<float> g(0.0f, static_cast<float>(std::pow(10.0, dbfs / 20.0)));
  for (auto& v : x) v += g(rng);
}

// ---------------------------------------------------------------- player ---

struct Render {
  std::vector<float> out;
  std::vector<echo::PlayPosition> pos;  // per output frame (latency 0)
};

Render render_all(echo::Player& p, int block, int64_t max_frames, double change_at_s = -1,
                  double new_speed = 1.0) {
  Render r;
  std::vector<float> buf(static_cast<size_t>(block));
  const int64_t t0 = p.output_frames();
  bool changed = false;
  while (static_cast<int64_t>(r.out.size()) < max_frames) {
    if (!changed && change_at_s >= 0 && r.out.size() >= change_at_s * kRate) {
      p.set_speed(new_speed);
      changed = true;
    }
    const bool more = p.render(buf.data(), block, 0);
    for (int i = 0; i < block; ++i) {
      r.out.push_back(buf[i]);
      r.pos.push_back(p.position_at(t0 + static_cast<int64_t>(r.out.size()) - 1));
    }
    if (!more) break;
  }
  return r;
}

// Bursts of a 440 Hz tone; returns burst centres in source frames.
std::vector<float> burst_track(double seconds, double every_s, double burst_s, std::vector<double>* centres) {
  std::vector<float> x(static_cast<size_t>(seconds * kRate), 0.0f);
  for (double t = 0.2; t + burst_s < seconds - 0.2; t += every_s) {
    const int64_t a = static_cast<int64_t>(t * kRate), n = static_cast<int64_t>(burst_s * kRate);
    for (int64_t i = 0; i < n; ++i)
      x[static_cast<size_t>(a + i)] = static_cast<float>(0.5 * std::sin(2 * kPi * 440 * i / kRate) *
                                                         (0.5 - 0.5 * std::cos(2 * kPi * (i + 0.5) / n)));
    centres->push_back(static_cast<double>(a) + n / 2.0);
  }
  return x;
}

// Energy-weighted centres of bursts in a rendered output.
std::vector<double> burst_centres(const std::vector<float>& y) {
  std::vector<double> c;
  const int win = kRate / 100;
  double sum = 0, wsum = 0;
  bool in = false;
  int quiet = 0;
  for (size_t s = 0; s + win <= y.size(); s += win) {
    double e = 0;
    for (int i = 0; i < win; ++i) e += static_cast<double>(y[s + i]) * y[s + i];
    e /= win;
    if (e > 1e-4) {
      in = true;
      quiet = 0;
      sum += e * (s + win / 2.0);
      wsum += e;
    } else if (in && ++quiet >= 3) {
      c.push_back(sum / wsum);
      sum = wsum = 0;
      in = false;
    }
  }
  return c;
}

void player_tests() {
  std::vector<float> a(kRate * 2), b(kRate * 2);
  for (size_t i = 0; i < a.size(); ++i) {
    a[i] = static_cast<float>(i % 1000) / 1000.0f;
    b[i] = -static_cast<float>(i % 500) / 500.0f;
  }
  const std::array<echo::PcmView, 2> slots{{{a.data(), (int64_t)a.size()}, {b.data(), (int64_t)b.size()}}};

  {  // 1. Exact copy of a range at 1x, with sample-accurate positions.
    echo::Player p(kRate);
    echo::PlayPlan plan;
    plan.items = {{0, 1000, 5000, 1.0f}};
    p.start(plan, slots, 1.0);
    const auto r = render_all(p, 480, kRate);
    bool same = true, pos_ok = true;
    for (int i = 0; i < 4000; ++i) {
      same &= r.out[i] == a[1000 + i];
      pos_ok &= r.pos[i].source_frame == 1000 + i && r.pos[i].slot == 0 && r.pos[i].state == echo::PlayState::item;
    }
    bool silent_after = true;
    for (size_t i = 4000; i < r.out.size(); ++i) silent_after &= r.out[i] == 0.0f;
    check("1x range plays the exact samples", same);
    check("1x position is sample-accurate", pos_ok);
    check("silence after the range; player goes idle", silent_after && !p.active(),
          fmt("%zu frames rendered", r.out.size()));
  }

  {  // 2. A-B loop: 3 repeats with 10 ms gaps.
    echo::Player p(kRate);
    echo::PlayPlan plan;
    plan.items = {{0, 2000, 4400, 1.0f}};
    plan.repeats = 3;
    plan.gap_frames = 480;
    p.start(plan, slots, 1.0);
    const auto r = render_all(p, 256, kRate);
    const int len = 2400, gap = 480;
    bool ok = true;
    for (int rep = 0; rep < 3; ++rep) {
      const int base = rep * (len + gap);
      for (int i = 0; i < len; ++i) ok &= r.out[base + i] == a[2000 + i] && r.pos[base + i].repeat == rep;
      if (rep < 2)
        for (int i = 0; i < gap; ++i) ok &= r.out[base + len + i] == 0.0f && r.pos[base + len + i].state == echo::PlayState::gap;
    }
    check("A-B loop: 3 repeats, 10 ms gaps, repeat index reported", ok);
    check("loop ends after the last repeat (no trailing gap)",
          r.pos[3 * len + 2 * gap].state == echo::PlayState::draining || r.pos[3 * len + 2 * gap].state == echo::PlayState::idle);
  }

  {  // 3. Alternate original / mine, twice, with per-slot gain.
    echo::Player p(kRate);
    echo::PlayPlan plan;
    plan.items = {{0, 0, 1000, 1.0f}, {1, 0, 800, 0.5f}};
    plan.repeats = 2;
    p.set_slot_gain(1, 0.5f);
    p.start(plan, slots, 1.0);
    const auto r = render_all(p, 300, kRate);
    std::vector<int> order;
    for (const auto& q : r.pos)
      if (q.state == echo::PlayState::item && (order.empty() || order.back() != q.slot * 10 + q.repeat))
        order.push_back(q.slot * 10 + q.repeat);
    check("alternate plays original, mine, original, mine", order == std::vector<int>({0, 10, 1, 11}));
    check("item gain x slot gain applied", std::fabs(r.out[1000 + 400] - b[400] * 0.25f) < 1e-6f,
          fmt("%.4f vs %.4f", r.out[1400], b[400] * 0.25f));
  }

  {  // 4. Position before the first frame is audible reports the start.
    echo::Player p(kRate);
    echo::PlayPlan plan;
    plan.items = {{0, 12345, 20000, 1.0f}};
    p.start(plan, slots, 1.0);
    const auto q = p.position_at(p.output_frames() - 2000);
    check("not-yet-audible start reports the start position",
          q.state == echo::PlayState::item && q.source_frame == 12345);
    std::vector<float> buf(4800);
    p.render(buf.data(), 4800, 0);
    p.stop();
    const auto s = p.position_at(p.output_frames() - 2000);
    check("stop clears the position immediately (buffered audio ignored)", s.state == echo::PlayState::idle);
  }

  // 5. Speed: cursor stays on what is heard (exit test: within 50 ms).
  std::vector<double> src_centres;
  const auto bursts = burst_track(4.0, 0.4, 0.12, &src_centres);
  const std::array<echo::PcmView, 2> bslots{{{bursts.data(), (int64_t)bursts.size()}, {}}};
  for (double speed : {0.5, 0.75, 1.25}) {
    echo::Player p(kRate);
    echo::PlayPlan plan;
    plan.items = {{0, 0, (int64_t)bursts.size(), 1.0f}};
    p.start(plan, bslots, speed);
    const auto r = render_all(p, 480, (int64_t)(bursts.size() / speed) + kRate);
    const auto out_c = burst_centres(r.out);
    double worst = 0;
    const size_t m = std::min(out_c.size(), src_centres.size());
    for (size_t k = 0; k < m; ++k) {
      const auto& q = r.pos[static_cast<size_t>(out_c[k])];
      worst = std::max(worst, std::fabs(q.source_frame - src_centres[k]) * 1000.0 / kRate);
    }
    const double expect_len = bursts.size() / speed;
    const double got_len = static_cast<double>(r.out.size());
    check(fmt("speed %.2fx: cursor within 50 ms of the heard audio", speed).c_str(),
          m == src_centres.size() && worst < 50.0, fmt("%zu/%zu bursts, worst %.1f ms", m, src_centres.size(), worst));
    check(fmt("speed %.2fx: duration scales", speed).c_str(), std::fabs(got_len - expect_len) < 0.05 * kRate,
          fmt("%.2f s (expected %.2f)", got_len / kRate, expect_len / kRate));
  }

  {  // 6. Speed changed during playback keeps the cursor aligned.
    echo::Player p(kRate);
    echo::PlayPlan plan;
    plan.items = {{0, 0, (int64_t)bursts.size(), 1.0f}};
    p.start(plan, bslots, 1.0);
    const auto r = render_all(p, 480, kRate * 8, 1.0, 0.75);
    const auto out_c = burst_centres(r.out);
    double worst = 0;
    const size_t m = std::min(out_c.size(), src_centres.size());
    for (size_t k = 0; k < m; ++k)
      worst = std::max(worst, std::fabs(r.pos[(size_t)out_c[k]].source_frame - src_centres[k]) * 1000.0 / kRate);
    check("speed change 1.0 -> 0.75 mid-play: cursor within 50 ms", m == src_centres.size() && worst < 50.0,
          fmt("worst %.1f ms", worst));
  }
}

// -------------------------------------------------------------- endpoint ---

struct EpRun {
  int64_t start_event = -1, end_event = -1;  // sample index where the event fired
  echo::Endpointer ep;
};

EpRun run_endpoint(const std::vector<float>& x, double floor_db, double expected_speech_ms = 0) {
  EpRun r;
  echo::EndpointConfig cfg;
  cfg.expected_speech_ms = expected_speech_ms;
  r.ep = echo::Endpointer(cfg);
  r.ep.reset(floor_db);
  const int block = 441;  // odd block size on purpose
  for (size_t s = 0; s < x.size(); s += block) {
    const int n = static_cast<int>(std::min<size_t>(block, x.size() - s));
    const auto e = r.ep.push(x.data() + s, n);
    if (e == echo::EndpointEvent::speech_start && r.start_event < 0) r.start_event = static_cast<int64_t>(s + n);
    if ((e == echo::EndpointEvent::speech_end || r.ep.ended()) && r.end_event < 0) r.end_event = static_cast<int64_t>(s + n);
  }
  return r;
}

void endpoint_tests() {
  auto ms = [](int64_t samples) { return samples * 1000.0 / kRate; };
  {  // Phrase with two short internal pauses.
    std::vector<float> x(static_cast<size_t>(3.6 * kRate), 0.0f);
    add_voice(x, kRate, 0.50, 0.40, 130, 0.25, false);
    add_voice(x, kRate, 1.10, 0.30, 120, 0.25, false);  // 200 ms pause before
    add_voice(x, kRate, 1.60, 0.35, 110, 0.25, false);  // 200 ms pause before; speech ends 1.95 s
    add_noise(x, -60, 1);
    const auto r = run_endpoint(x, NAN);
    check("speech start found at onset (+-30 ms)", std::fabs(ms(r.ep.speech_start()) - 500) <= 30,
          fmt("%.0f ms", ms(r.ep.speech_start())));
    check("internal 200 ms pauses do not end the take", r.end_event < 0 || ms(r.end_event) > 2400);
    check("speech end at last word (+-30 ms)", std::fabs(ms(r.ep.speech_end()) - 1950) <= 30,
          fmt("%.0f ms", ms(r.ep.speech_end())));
    check("end fires after 700 ms trailing silence (+-40 ms)", r.end_event > 0 && std::fabs(ms(r.end_event) - 2650) <= 40,
          fmt("%.0f ms", ms(r.end_event)));
  }
  {  // Reading a long sentence: a 1.2 s pause after 1 s of speech, 2 s more to come.
    std::vector<float> x(static_cast<size_t>(6.5 * kRate), 0.0f);
    add_voice(x, kRate, 0.50, 1.00, 130, 0.25, false);
    add_voice(x, kRate, 2.70, 2.00, 120, 0.25, false);  // speech ends 4.70 s
    add_noise(x, -60, 5);
    const auto plain = run_endpoint(x, NAN);
    check("no expectation: a 1.2 s pause ends the take", plain.end_event > 0 && ms(plain.end_event) < 2400,
          fmt("%.0f ms", ms(plain.end_event)));
    const auto r = run_endpoint(x, NAN, 2400);  // half of a ~4.8 s sentence
    check("expected 2.4 s of speech: the pause does not end it", r.end_event < 0 || ms(r.end_event) > 4700,
          fmt("%.0f ms", ms(r.end_event)));
    check("expected speech heard: 700 ms after the last word ends it",
          r.end_event > 0 && std::fabs(ms(r.end_event) - 5400) <= 40, fmt("%.0f ms", ms(r.end_event)));
  }
  {  // Gave up after one word: a long silence still ends it.
    std::vector<float> x(static_cast<size_t>(5.0 * kRate), 0.0f);
    add_voice(x, kRate, 0.50, 0.60, 130, 0.25, false);  // speech ends 1.10 s
    add_noise(x, -60, 6);
    const auto r = run_endpoint(x, NAN, 3000);
    check("short of the expected speech: 2.5 s of silence ends it",
          r.end_event > 0 && std::fabs(ms(r.end_event) - 3600) <= 40, fmt("%.0f ms", ms(r.end_event)));
  }
  {  // A 150 ms cough never ends the take on its own.
    std::vector<float> x(static_cast<size_t>(2.5 * kRate), 0.0f);
    add_voice(x, kRate, 0.5, 0.15, 200, 0.3, false);
    add_noise(x, -60, 2);
    const auto r = run_endpoint(x, NAN);
    check("150 ms blip does not end the take (needs 300 ms speech)", !r.ep.ended());
  }
  {  // Noisy room: floor -38 dBFS, speech still separated.
    std::vector<float> x(static_cast<size_t>(3.0 * kRate), 0.0f);
    add_voice(x, kRate, 0.6, 0.9, 140, 0.3, false);
    add_noise(x, -38, 3);
    const auto r = run_endpoint(x, NAN);
    check("noisy room: start and end still detected",
          std::fabs(ms(r.ep.speech_start()) - 600) <= 40 && r.ep.ended() && std::fabs(ms(r.ep.speech_end()) - 1500) <= 40,
          fmt("start %.0f, end %.0f ms, floor %.1f dB", ms(r.ep.speech_start()), ms(r.ep.speech_end()), r.ep.noise_floor_db()));
  }
  {  // Silence only.
    std::vector<float> x(static_cast<size_t>(2.0 * kRate), 0.0f);
    add_noise(x, -60, 4);
    const auto r = run_endpoint(x, NAN);
    check("silence: no speech, no end", r.ep.speech_start() < 0 && !r.ep.ended());
  }
}

// --------------------------------------------------------------- quality ---

void quality_tests() {
  {
    std::vector<float> x(kRate * 2, 0.0f);
    add_voice(x, kRate, 0.3, 1.2, 150, 0.2, false);
    add_noise(x, -70, 5);
    const auto q = echo::assess_quality(x.data(), x.size(), kRate);
    check("clean take passes the gate", q.flags == 0, fmt("flags %d, snr %.1f dB, level %.1f", q.flags, q.snr_db, q.speech_level_db));
  }
  {
    std::vector<float> x(kRate * 2, 0.0f);
    add_voice(x, kRate, 0.3, 1.2, 150, 1.2, false);
    for (auto& v : x) v = std::clamp(v, -1.0f, 1.0f);
    const auto q = echo::assess_quality(x.data(), x.size(), kRate);
    check("clipped take is flagged", (q.flags & echo::kQualityClipping) != 0, fmt("%.2f%% clipped", q.clip_fraction * 100));
  }
  {
    std::vector<float> x(kRate * 2, 0.0f);
    add_voice(x, kRate, 0.3, 1.2, 150, 0.004, false);
    add_noise(x, -85, 6);
    const auto q = echo::assess_quality(x.data(), x.size(), kRate);
    check("very quiet take is flagged too quiet", (q.flags & echo::kQualityTooQuiet) != 0,
          fmt("level %.1f dBFS", q.speech_level_db));
  }
  {
    std::vector<float> x(kRate * 2, 0.0f);
    add_voice(x, kRate, 0.3, 1.2, 150, 0.1, false);
    add_noise(x, -32, 7);
    const auto q = echo::assess_quality(x.data(), x.size(), kRate);
    check("noisy take is flagged noisy", (q.flags & echo::kQualityNoisy) != 0, fmt("snr %.1f dB", q.snr_db));
  }
  {
    std::vector<float> x(kRate * 2, 0.0f);
    add_noise(x, -60, 8);
    const auto q = echo::assess_quality(x.data(), x.size(), kRate);
    check("noise only is flagged no speech", (q.flags & echo::kQualityNoSpeech) != 0);
  }
  {
    std::vector<float> x(kRate * 2, 0.0f);
    add_voice(x, kRate, 0.3, 1.2, 150, 0.2, false);
    add_noise(x, -70, 9);
    std::fill(x.begin() + kRate, x.begin() + kRate + 480, 0.0f);
    const auto q = echo::assess_quality(x.data(), x.size(), kRate);
    check("10 ms digital hole is a dropout", q.dropouts == 1 && (q.flags & echo::kQualityDropouts));
  }
}

// --------------------------------------------------------------- prosody ---

void prosody_tests() {
  const int sr = 16000;
  struct Syl { double hz, dur, amp; };
  // S3 is stressed (higher and longer); S6 is only louder.
  const std::vector<Syl> syl = {{120, 0.16, 0.20}, {118, 0.16, 0.20}, {150, 0.26, 0.20}, {115, 0.16, 0.20},
                                {112, 0.16, 0.20}, {110, 0.16, 0.40}, {105, 0.16, 0.20}};
  std::vector<float> x(static_cast<size_t>(0.3 * sr), 0.0f);
  double t = 0.3;
  for (size_t k = 0; k < syl.size(); ++k) {
    add_voice(x, sr, t, syl[k].dur, syl[k].hz, syl[k].amp, true);
    t += syl[k].dur + 0.03;
    if (k == 3) t += 0.30;  // a real pause after S4
  }
  x.resize(static_cast<size_t>((t + 0.3) * sr), 0.0f);
  add_noise(x, -75, 10);

  echo::PitchConfig pc;
  pc.sample_rate = sr;
  const auto pitch = echo::extract_pitch(x.data(), x.size(), pc);
  const auto st = echo::to_semitones(pitch, echo::median_voiced_hz(pitch));
  const auto pr = echo::analyze_prosody(x.data(), x.size(), sr, pitch, st);

  check("intensity track aligned with pitch frames", pr.intensity_db.size() == pitch.hz.size());
  check("one nucleus per syllable", pr.nuclei.size() == syl.size(), fmt("%zu nuclei", pr.nuclei.size()));
  double pause_ms = 0;
  for (const auto& p : pr.pauses) pause_ms = std::max(pause_ms, (p.end_s - p.start_s) * 1000);
  check("300 ms pause found; syllable gaps are not pauses", pr.pauses.size() == 1 && std::fabs(pause_ms - 300) < 80,
        fmt("%zu pause(s), longest %.0f ms", pr.pauses.size(), pause_ms));
  if (pr.nuclei.size() == syl.size()) {
    size_t top = 0;
    for (size_t k = 1; k < pr.nuclei.size(); ++k)
      if (pr.nuclei[k].prominence > pr.nuclei[top].prominence) top = k;
    check("stressed syllable (higher + longer) is most prominent", top == 2 && pr.nuclei[2].prominent,
          fmt("top = S%zu (%.2f)", top + 1, pr.nuclei[top].prominence));
    check("louder-only syllable is not marked prominent", !pr.nuclei[5].prominent,
          fmt("S6 prominence %.2f", pr.nuclei[5].prominence));
  }
  check("articulation rate > speaking rate when pausing", pr.articulation_rate > pr.speaking_rate && pr.speaking_rate > 2,
        fmt("%.2f vs %.2f syl/s", pr.articulation_rate, pr.speaking_rate));
  check("pitch range reflects the stressed rise", pr.pitch_range_st > 3.0f, fmt("%.1f st", pr.pitch_range_st));
}

// -------------------------------------------------------------- loopback ---

void loopback_tests() {
  echo::LoopbackConfig cfg;
  const auto train = echo::make_click_train(cfg);
  auto simulate = [&](int delay, float gain, double noise_db, unsigned seed) {
    std::vector<float> rec(train.signal.size(), 0.0f);
    for (size_t i = 0; i + delay < rec.size(); ++i) {
      rec[i + delay] += gain * train.signal[i];
      if (i + delay + 240 < rec.size()) rec[i + delay + 240] += 0.3f * gain * train.signal[i];  // 5 ms echo
    }
    add_noise(rec, noise_db, seed);
    return rec;
  };
  {
    const auto rec = simulate(1800, 0.2f, -55, 11);
    const auto r = echo::estimate_round_trip(rec.data(), rec.size(), train, cfg);
    check("loopback: 37.5 ms round trip measured (+-0.1 ms)", std::fabs(r.round_trip_s * 1000 - 37.5) <= 0.1 && r.confidence > 0.9f,
          fmt("%.2f ms, %d clicks, conf %.2f", r.round_trip_s * 1000, r.detected, r.confidence));
  }
  {
    const auto rec = simulate(9000, -0.05f, -50, 12);  // 187.5 ms, inverted, faint
    const auto r = echo::estimate_round_trip(rec.data(), rec.size(), train, cfg);
    check("loopback: inverted faint path at 187.5 ms", std::fabs(r.round_trip_s * 1000 - 187.5) <= 0.1,
          fmt("%.2f ms, %d clicks", r.round_trip_s * 1000, r.detected));
  }
  {
    // Clicks heard at random lags (e.g. Bluetooth artifacts) are rejected.
    std::vector<float> rec(train.signal.size(), 0.0f);
    std::mt19937 rng(14);
    for (int64_t s : train.starts) {
      const int64_t d = 500 + static_cast<int64_t>(rng() % 20000);
      for (size_t j = 0; j < train.click.size(); ++j) rec[static_cast<size_t>(s + d) + j] += 0.2f * train.click[j];
    }
    add_noise(rec, -55, 15);
    const auto r = echo::estimate_round_trip(rec.data(), rec.size(), train, cfg);
    check("loopback: inconsistent lags are rejected", r.round_trip_s < 0, fmt("spread %.1f ms", r.spread_ms));
  }
  {
    std::vector<float> rec(train.signal.size(), 0.0f);
    add_noise(rec, -40, 13);
    const auto r = echo::estimate_round_trip(rec.data(), rec.size(), train, cfg);
    check("loopback: no acoustic path is reported as not measurable", r.round_trip_s < 0, fmt("%d clicks", r.detected));
  }
}

}  // namespace

// A speaker switch (stop, then restart) is not a loss; staying stopped is.
void device_watch_tests() {
  echo::DeviceWatch w;
  check("device: nothing stopped, nothing lost", !w.lost(1000, 300, false));

  w.stopped(1000);
  check("device: just stopped is not yet lost", !w.lost(1200, 2500, false));
  w.running();  // the library restarted it on the new default
  check("device: restarted within the grace is not lost", !w.lost(5000, 2500, false));

  w.stopped(1000);
  check("device: running again when checked is not lost", !w.lost(4000, 2500, true));
  check("device: ...and the stop is forgotten", !w.lost(9000, 2500, false));

  w.stopped(1000);
  w.stopped(1800);  // a second stop of the same switch keeps the first time
  check("device: still stopped after the grace is lost", w.lost(3500, 2500, false));
  check("device: lost is reported once", !w.lost(9000, 2500, false));

  w.stopped(10000);
  check("device: a chosen device's stop counts after a short grace", w.lost(10300, 300, false));

  echo::DeviceWatch c;
  check("device: first change of a switch is told", c.changed(1000, 1500));
  check("device: the same switch's other roles are not", !c.changed(1100, 1500) && !c.changed(1250, 1500));
  check("device: a later switch is told again", c.changed(5000, 1500));
}

int main() {
  device_watch_tests();
  player_tests();
  endpoint_tests();
  quality_tests();
  prosody_tests();
  loopback_tests();
  std::printf("\n%d failure(s)\n", failures);
  return failures;
}
