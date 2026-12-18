#include "quality.h"

#include <algorithm>
#include <cmath>
#include <vector>

namespace echo {

namespace {
float percentile(std::vector<float> v, double q) {
  if (v.empty()) return -120.0f;
  const size_t k = static_cast<size_t>(std::clamp(q, 0.0, 1.0) * (v.size() - 1));
  std::nth_element(v.begin(), v.begin() + static_cast<long>(k), v.end());
  return v[k];
}
}  // namespace

QualityReport assess_quality(const float* x, std::size_t n, int sample_rate) {
  QualityReport r;
  if (x == nullptr || n == 0 || sample_rate <= 0) {
    r.flags = kQualityNoSpeech;
    return r;
  }

  float peak = 0;
  std::size_t clipped = 0;
  for (std::size_t i = 0; i < n; ++i) {
    const float a = std::fabs(x[i]);
    peak = std::max(peak, a);
    if (a >= 0.99f) ++clipped;
  }
  r.peak_dbfs = 20.0f * std::log10(std::max(peak, 1e-6f));
  r.clip_fraction = static_cast<float>(clipped) / static_cast<float>(n);

  // 10 ms frame levels.
  const std::size_t hop = static_cast<std::size_t>(sample_rate / 100);
  std::vector<float> levels;
  levels.reserve(n / hop + 1);
  for (std::size_t s = 0; s + hop <= n; s += hop) {
    double acc = 0;
    for (std::size_t i = 0; i < hop; ++i) acc += static_cast<double>(x[s + i]) * x[s + i];
    levels.push_back(static_cast<float>(10.0 * std::log10(acc / hop + 1e-12)));
  }
  r.noise_floor_db = percentile(levels, 0.10);
  r.speech_level_db = percentile(levels, 0.95);
  r.snr_db = r.speech_level_db - r.noise_floor_db;

  // Dropouts: >= 5 ms of exact digital zeros with real signal on both sides.
  // Microphones never produce exact zeros; device glitches do.
  const std::size_t min_run = static_cast<std::size_t>(sample_rate / 200);
  std::size_t run = 0;
  bool seen_signal = false;
  for (std::size_t i = 0; i < n; ++i) {
    if (x[i] == 0.0f) {
      ++run;
    } else {
      if (seen_signal && run >= min_run) ++r.dropouts;
      run = 0;
      seen_signal = true;
    }
  }

  if (r.clip_fraction > 0.001f) r.flags |= kQualityClipping;
  if (r.speech_level_db < -55.0f || r.snr_db < 6.0f) r.flags |= kQualityNoSpeech;
  else if (r.speech_level_db < -40.0f) r.flags |= kQualityTooQuiet;
  if (!(r.flags & kQualityNoSpeech) && r.snr_db < 15.0f) r.flags |= kQualityNoisy;
  if (r.dropouts > 0) r.flags |= kQualityDropouts;
  return r;
}

}  // namespace echo
