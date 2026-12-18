// Dev tool: echo_pitch_dump <in.wav> <out.csv>
// Writes time_s,hz,confidence,semitones per frame for comparison with Praat.
#define _CRT_SECURE_NO_WARNINGS
#include <cstdio>
#include <vector>

#include "echo_native.h"

int main(int argc, char** argv) {
  if (argc < 3) { std::printf("usage: echo_pitch_dump <in.wav> <out.csv>\n"); return 2; }
  if (echo_engine_init() != 0 || echo_load_file(0, argv[1]) != 0) {
    std::printf("error: %s\n", echo_last_error());
    return 1;
  }
  const int n = echo_analyze(0);
  std::vector<float> hz(n), conf(n), st(n);
  echo_copy_pitch(0, hz.data(), conf.data(), st.data(), n);
  const double hop = echo_pitch_hop_us(0) / 1e6;
  FILE* f = std::fopen(argv[2], "w");
  std::fprintf(f, "time_s,hz,confidence,semitones\n");
  for (int i = 0; i < n; ++i) std::fprintf(f, "%.3f,%.2f,%.3f,%.3f\n", i * hop, hz[i], conf[i], st[i]);
  std::fclose(f);
  echo_engine_shutdown();
  std::printf("%d frames, median %.1f Hz, voiced %.0f%%\n", n, echo_pitch_median_hz(0),
              echo_pitch_voiced_fraction(0) * 100);
  return 0;
}
