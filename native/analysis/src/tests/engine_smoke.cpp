// Smoke test of the real audio path on this machine's devices:
//   echo_engine_smoke <reference.wav>
// Loads and analyzes the file, plays it while sampling the clock (1x, 0.75x,
// A-B loop), lists and switches devices, arms the microphone (meter, pre-roll),
// records 1.5 s, saves and reloads the take and runs latency calibration.
#if defined(_WIN32)
#define _CRT_SECURE_NO_WARNINGS  // fopen in a test tool
#endif
#include <algorithm>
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

  {
    // Whole-file features without the slots must match the slot analysis.
    const std::string feat = std::string(argv[1]) + ".features";
    char err[256] = {0};
    const int n = echo_analyze_file_to(argv[1], feat.c_str(), err, sizeof err);
    std::vector<float> slot_hz(static_cast<size_t>(std::max(frames, 0)));
    echo_copy_pitch(0, slot_hz.data(), nullptr, nullptr, frames);
    bool same = n == frames;
    FILE* f = std::fopen(feat.c_str(), "rb");
    char magic[9] = {0};
    int32_t header_frames = -1;
    if (f) {
      same = same && std::fread(magic, 1, 8, f) == 8 && std::string(magic) == "ECHOFT01";
      same = same && std::fread(&header_frames, 4, 1, f) == 1 && header_frames == n;
      std::fseek(f, 8 + 4 + 4 + 8 + 4 * 4, SEEK_SET);
      std::vector<float> hz(static_cast<size_t>(std::max(n, 0)));
      same = same && std::fread(hz.data(), 4, hz.size(), f) == hz.size() && hz == slot_hz;
      std::fclose(f);
    }
    std::remove(feat.c_str());
    std::snprintf(buf, sizeof buf, "%d frames %s", n, err);
    check("file analysis matches slot analysis", same, buf);
    check("file analysis reports bad input", echo_analyze_file_to("Z:/no/such.wav", feat.c_str(), err, sizeof err) < 0 && err[0] != 0, err);
  }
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

  // Devices.
  const int outs = echo_devices_refresh(ECHO_DEVICE_OUTPUT);
  const int ins = echo_device_count(ECHO_DEVICE_INPUT);
  int default_out = -1;
  for (int i = 0; i < outs; ++i) if (echo_device_is_default(ECHO_DEVICE_OUTPUT, i)) default_out = i;
  std::snprintf(buf, sizeof buf, "%d outputs, %d inputs", outs, ins);
  check("devices enumerated with a default output", outs > 0 && ins > 0 && default_out >= 0, buf);
  for (int k = 0; k < 2; ++k)
    for (int i = 0; i < echo_device_count(k); ++i) {
      char name[256];
      echo_device_name(k, i, name, sizeof name);
      std::printf("      %s %d%s %s\n", k == 0 ? "out" : "in ", i, echo_device_is_default(k, i) ? "*" : " ", name);
    }
  if (default_out >= 0) {
    char id[512];
    echo_device_id(ECHO_DEVICE_OUTPUT, default_out, id, sizeof id);
    check("select output by id", echo_set_device(ECHO_DEVICE_OUTPUT, id) == 0, echo_last_error());
  }
  check("unknown device id falls back to default with a message",
        echo_set_device(ECHO_DEVICE_OUTPUT, "no-such-device") < 0 && echo_is_playing() == 0, echo_last_error());
  check("follow Windows default", echo_set_device(ECHO_DEVICE_OUTPUT, nullptr) == 0, echo_last_error());
  char cur[256];
  echo_current_device_name(ECHO_DEVICE_OUTPUT, cur, sizeof cur);
  check("current output device has a name", cur[0] != 0, cur);

  // A-B loop: 3 x 500 ms with 100 ms gaps, finishing with an event.
  {
    EchoEvent ev;
    while (echo_poll_event(&ev)) {}
    const EchoPlayItem item{0, 1.0f, 500000, 1000000};
    const auto t = steady_clock::now();
    check("play A-B loop plan", echo_play_plan(&item, 1, 3, 100000) == 0, echo_last_error());
    int max_repeat = -1;
    bool finished = false;
    while (!finished && steady_clock::now() - t < seconds(5)) {
      EchoPlayPosition p;
      echo_play_position(&p);
      max_repeat = std::max(max_repeat, p.repeat);
      while (echo_poll_event(&ev)) finished |= ev.type == ECHO_EVENT_PLAYBACK_FINISHED;
      std::this_thread::sleep_for(milliseconds(5));
    }
    const double took = duration_cast<microseconds>(steady_clock::now() - t).count() / 1000.0;
    const double expect = 1700.0 + echo_output_latency_us() / 1000.0;
    std::snprintf(buf, sizeof buf, "finished after %.0f ms (expected ~%.0f), repeats seen %d", took, expect, max_repeat + 1);
    check("loop plays 3 passes and reports finished", finished && max_repeat == 2 && std::fabs(took - expect) < 80, buf);
  }

  // Speed 0.75x: the clock advances 750 ms of source per second.
  {
    echo_set_speed(0.75);
    echo_play(0, 0, 0);
    std::this_thread::sleep_for(milliseconds(300));
    const auto w = steady_clock::now();
    const int64_t a = echo_play_position_us();
    std::this_thread::sleep_for(milliseconds(1000));
    const int64_t b = echo_play_position_us();
    const double wall_ms = duration_cast<microseconds>(steady_clock::now() - w).count() / 1000.0;
    const double err = (b - a) / 1000.0 - 0.75 * wall_ms;
    std::snprintf(buf, sizeof buf, "source advanced %.1f ms over %.1f ms wall (error %.1f ms)", (b - a) / 1000.0, wall_ms, err);
    check("0.75x playback clock maps to source time (< 20 ms)", a >= 0 && std::fabs(err) < 20, buf);
    echo_stop();
    echo_set_speed(1.0);
  }

  // Armed microphone: meter, noise floor and pre-roll.
  check("arm microphone", echo_input_open() == 0, echo_last_error());
  std::this_thread::sleep_for(milliseconds(600));
  std::snprintf(buf, sizeof buf, "level %.1f dBFS, room %.1f dBFS", echo_input_level_db(), echo_input_noise_floor_db());
  check("input meter and noise floor are live", echo_input_level_db() > -110 && echo_input_noise_floor_db() < -20, buf);
  check("record with pre-roll", echo_capture_start(1) == 0, echo_last_error());
  std::this_thread::sleep_for(milliseconds(500));
  std::snprintf(buf, sizeof buf, "%.0f ms pre-roll", echo_capture_preroll_us() / 1000.0);
  check("take starts with 300 ms pre-roll", echo_capture_preroll_us() == 300000, buf);
  echo_capture_stop();
  EchoQuality q{};
  echo_slot_quality(1, &q);
  std::snprintf(buf, sizeof buf, "peak %.1f dBFS, floor %.1f, level %.1f, flags %d", q.peak_dbfs, q.noise_floor_db,
                q.speech_level_db, q.flags);
  check("take has a quality report", q.peak_dbfs > -120, buf);
  check("microphone stays armed after the take", echo_input_is_open() == 1);
  echo_input_close();

  // Prosody features on the reference.
  {
    EchoProsody pr{};
    echo_prosody(0, &pr);
    std::snprintf(buf, sizeof buf, "%d syllable nuclei, %d pauses, %.1f syl/s, range %.1f st", pr.nuclei, pr.pauses,
                  pr.speaking_rate, pr.pitch_range_st);
    check("reference prosody summary", pr.nuclei > 0 && pr.speech_end_us > pr.speech_start_us, buf);
  }

  // Latency calibration needs the microphone to hear the speakers.
  {
    EchoLoopback lb{};
    const int r = echo_measure_round_trip(&lb);
    if (r == 0)
      std::snprintf(buf, sizeof buf, "round trip %.1f ms, output ~%.1f ms, spread %.2f ms, %d clicks, conf %.2f",
                    lb.round_trip_ms, lb.output_latency_ms, lb.spread_ms, lb.detected, lb.confidence);
    else
      std::snprintf(buf, sizeof buf, "not measured: %s", echo_last_error());
    std::printf("INFO  %-48s %s\n", "loopback calibration", buf);
    check("calibration completes without engine errors", r == 0 || lb.detected >= 0, buf);
  }

  check("missing file gives a readable error", echo_load_file(0, "Z:/no/such/file.wav") < 0,
        echo_last_error());
  echo_engine_shutdown();
  std::printf("\n%d failure(s)\n", failures);
  return failures;
}
