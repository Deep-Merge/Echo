#include "loopback.h"

#include <algorithm>
#include <cmath>

namespace echo {

namespace {
constexpr double kPi = 3.14159265358979323846;

double median(std::vector<double> v) {
  if (v.empty()) return 0;
  const size_t k = v.size() / 2;
  std::nth_element(v.begin(), v.begin() + static_cast<long>(k), v.end());
  return v[k];
}
}  // namespace

ClickTrain make_click_train(const LoopbackConfig& cfg) {
  ClickTrain t;
  const int sr = cfg.sample_rate;
  const int len = std::max(8, static_cast<int>(std::lround(cfg.click_s * sr)));
  t.click.resize(static_cast<size_t>(len));
  const double f0 = 1000.0, f1 = 6000.0, dur = static_cast<double>(len) / sr;
  for (int i = 0; i < len; ++i) {
    const double tt = static_cast<double>(i) / sr;
    const double phase = 2 * kPi * (f0 * tt + 0.5 * (f1 - f0) / dur * tt * tt);
    const double w = 0.5 - 0.5 * std::cos(2 * kPi * (i + 0.5) / len);
    t.click[i] = static_cast<float>(cfg.amplitude * w * std::sin(phase));
  }
  const int64_t lead = std::llround(cfg.lead_s * sr);
  const int64_t step = std::llround(cfg.interval_s * sr);
  for (int k = 0; k < cfg.clicks; ++k) t.starts.push_back(lead + k * step);
  const int64_t total = t.starts.back() + std::llround(cfg.max_latency_s * sr) + len + sr / 10;
  t.signal.assign(static_cast<size_t>(total), 0.0f);
  for (int64_t s : t.starts)
    for (int i = 0; i < len; ++i) t.signal[static_cast<size_t>(s + i)] = t.click[i];
  return t;
}

LoopbackResult estimate_round_trip(const float* recorded, std::size_t n, const ClickTrain& train,
                                   const LoopbackConfig& cfg) {
  LoopbackResult r;
  const int64_t window = std::llround(cfg.max_latency_s * cfg.sample_rate);
  const int64_t len = static_cast<int64_t>(train.click.size());
  std::vector<double> lags;
  std::vector<double> corr(static_cast<size_t>(window));
  for (int64_t s : train.starts) {
    if (s + window + len > static_cast<int64_t>(n)) break;
    for (int64_t d = 0; d < window; ++d) {
      double acc = 0;
      const float* rec = recorded + s + d;
      for (int64_t j = 0; j < len; ++j) acc += static_cast<double>(train.click[j]) * rec[j];
      corr[d] = std::fabs(acc);  // the acoustic path may invert polarity
    }
    const auto it = std::max_element(corr.begin(), corr.end());
    const double peak = *it;
    const double typical = median(corr);
    if (peak <= 0 || peak < 8.0 * std::max(typical, 1e-9)) continue;  // not a clear click
    lags.push_back(static_cast<double>(it - corr.begin()));
  }
  r.detected = static_cast<int>(lags.size());
  if (r.detected < 3) return r;

  const double med = median(lags);
  std::vector<double> dev;
  for (double l : lags) dev.push_back(std::fabs(l - med));
  r.spread_ms = median(dev) * 1000.0 / cfg.sample_rate;
  if (r.spread_ms > 3.0) return r;  // clicks found at inconsistent lags: not a real acoustic path
  r.round_trip_s = med / cfg.sample_rate;
  const double found = static_cast<double>(r.detected) / cfg.clicks;
  r.confidence = static_cast<float>(found * (r.spread_ms <= 1.0 ? 1.0 : r.spread_ms <= 3.0 ? 0.6 : 0.2));
  return r;
}

}  // namespace echo
