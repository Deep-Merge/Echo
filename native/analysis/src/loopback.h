// Echo latency calibration (spec §5.1): play a click train through the
// speakers, record it with the microphone in the same duplex stream and find
// each click with a matched filter. The median lag is the round-trip latency.
#pragma once

#include <cstddef>
#include <cstdint>
#include <vector>

namespace echo {

struct LoopbackConfig {
  int sample_rate = 48000;
  int clicks = 6;
  double interval_s = 0.6;      // > max_latency_s so windows never overlap
  double lead_s = 0.25;         // silence before the first click
  double max_latency_s = 0.5;
  double click_s = 0.005;       // windowed 1-6 kHz chirp
  float amplitude = 0.5f;
};

struct ClickTrain {
  std::vector<float> signal;        // full stimulus including tail for the last window
  std::vector<int64_t> starts;      // sample index of each click
  std::vector<float> click;         // the template
};

ClickTrain make_click_train(const LoopbackConfig& cfg);

struct LoopbackResult {
  double round_trip_s = -1;  // < 0 when not measurable
  double spread_ms = 0;      // median absolute deviation of per-click lags (> 3 ms: rejected)
  int detected = 0;          // clicks found clearly
  float confidence = 0;      // 0..1
};

LoopbackResult estimate_round_trip(const float* recorded, std::size_t n, const ClickTrain& train,
                                   const LoopbackConfig& cfg);

}  // namespace echo
