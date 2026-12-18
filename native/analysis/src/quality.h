// Echo signal-quality gate for recorded takes (spec §5.1 "Quality flags").
// A take that fails the gate is explained and retaken, never scored.
#pragma once

#include <cstddef>
#include <cstdint>

namespace echo {

enum QualityFlag : int32_t {
  kQualityClipping = 1 << 0,   // > 0.1 % of samples at full scale
  kQualityTooQuiet = 1 << 1,   // speech level below -40 dBFS
  kQualityNoisy = 1 << 2,      // speech-to-noise below 15 dB
  kQualityNoSpeech = 1 << 3,   // nothing above the noise floor
  kQualityDropouts = 1 << 4,   // digital-silence holes inside the signal
  kQualityTruncated = 1 << 5,  // hit the recording length limit (set by the engine)
};

struct QualityReport {
  float peak_dbfs = -120;
  float clip_fraction = 0;
  float noise_floor_db = -120;  // 10th percentile of 10 ms frame levels
  float speech_level_db = -120; // 95th percentile of 10 ms frame levels
  float snr_db = 0;
  int32_t dropouts = 0;
  int32_t flags = 0;
};

QualityReport assess_quality(const float* x, std::size_t n, int sample_rate);

}  // namespace echo
