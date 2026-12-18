// Smoke test of the real audio path on this machine's devices:
//   echo_engine_smoke <reference.wav>
// Loads and analyzes the file, plays 1 s while sampling the clock, records
// 1.5 s from the default microphone, then saves and reloads the take.
#include <chrono>
#include <cmath>
#include <cstdio>
#include <string>
#include <thread>
#include <vector>

#include "echo_native.h"

using namespace std::chrono;

static int failures = 0;
static void check(const char* name, bool ok, const std::string& detail = "") {
  std::printf("%s  %-48s %s\n", ok ? "PASS" : "FAIL", name, detail.c_str());
  if (!ok) ++failures;
}

int main(int argc, char** argv) {
  if (argc < 2) { std::printf("usage: echo_engine_smoke <file.wav>\n"); return 2; }
  char buf[256];

  check("engine init (default output device)", echo_engine_init() == 0, echo_last_error());

  check("load reference file", echo_load_file(0, argv[1]) == 0, echo_last_error());
  const int64_t dur = echo_slot_duration_us(0);
  std::snprintf(buf, sizeof buf, "%.3f s", dur / 1e6);
  check("reference has duration", dur > 500000, buf);

  auto t0 = steady_clock::now();
  const int frames = echo_analyze(0);
  const auto ms = duration_cast<milliseconds>(steady_clock::now() - t0).count();
  std::snprintf(buf, sizeof buf, "%d frames in %lld ms, median %.1f Hz, voiced %.0f%%", frames,
                (long long)ms, echo_pitch_median_hz(0), echo_pitch_voiced_fraction(0) * 100);
  check("analyze reference", frames > 0 && echo_pitch_median_hz(0) > 50, buf);
  std::snprintf(buf, sizeof buf, "%lld ms per second of audio", (long long)(ms * 1000000 / dur));
  check("analysis is fast enough for interactive use", ms * 1000000 / dur < 400, buf);

  // Playback clock: position must advance at real-time rate.
  std::snprintf(buf, sizeof buf, "%.1f ms", echo_output_latency_us() / 1000.0);
  check("output latency estimate available", echo_output_latency_us() >= 0, buf);
  check("play from 0", echo_play(0, 0, 0) == 0, echo_last_error());
  std::this_thread::sleep_for(milliseconds(300));
  const auto w0 = steady_clock::now();
  const int64_t p0 = echo_play_position_us();
  std::this_thread::sleep_for(milliseconds(700));
  const int64_t p1 = echo_play_position_us();
  const double wall = static_cast<double>(duration_cast<microseconds>(steady_clock::now() - w0).count());
  const double drift_ms = ((p1 - p0) - wall) / 1000.0;
  std::snprintf(buf, sizeof buf, "clock advanced %.1f ms over %.1f ms wall (drift %.1f ms)",
                (p1 - p0) / 1000.0, wall / 1000.0, drift_ms);
  check("playback clock tracks real time (|drift| < 20 ms)", p0 >= 0 && std::fabs(drift_ms) < 20, buf);
  echo_stop();
  check("stop clears position", echo_play_position_us() == -1);

  // Capture from the default microphone.
  const int cap = echo_capture_start(1);
  check("capture start (default microphone)", cap == 0, echo_last_error());
  if (cap == 0) {
    std::this_thread::sleep_for(milliseconds(1500));
    const float peak = echo_capture_peak();
    check("capture stop", echo_capture_stop() == 0, echo_last_error());
    const int64_t tdur = echo_slot_duration_us(1);
    std::snprintf(buf, sizeof buf, "%.3f s captured, input peak %.4f", tdur / 1e6, peak);
    check("captured ~1.5 s of audio", tdur > 1300000 && tdur < 1800000, buf);
    const std::string out = std::string(argv[1]) + ".smoke_take.wav";
    check("save take as WAV", echo_save_wav(1, out.c_str()) == 0, echo_last_error());
    check("reload saved take", echo_load_file(1, out.c_str()) == 0, echo_last_error());
    const int64_t rdur = echo_slot_duration_us(1);
    check("reloaded duration matches", std::llabs(rdur - tdur) < 1000);
    std::remove(out.c_str());
  }

  check("missing file gives a readable error", echo_load_file(0, "Z:/no/such/file.wav") < 0,
        echo_last_error());
  echo_engine_shutdown();
  std::printf("\n%d failure(s)\n", failures);
  return failures;
}
