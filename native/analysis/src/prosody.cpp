#include "prosody.h"

#include <algorithm>
#include <cmath>
#include <limits>

namespace echo {

namespace {

constexpr float kNaN = std::numeric_limits<float>::quiet_NaN();

float percentile(std::vector<float> v, double q) {
  if (v.empty()) return kNaN;
  const size_t k = static_cast<size_t>(std::clamp(q, 0.0, 1.0) * (v.size() - 1));
  std::nth_element(v.begin(), v.begin() + static_cast<long>(k), v.end());
  return v[k];
}

// z-scores of the finite values; non-finite entries get 0.
std::vector<float> zscores(const std::vector<float>& v) {
  double sum = 0, sq = 0;
  int n = 0;
  for (float x : v)
    if (std::isfinite(x)) { sum += x; sq += static_cast<double>(x) * x; ++n; }
  std::vector<float> z(v.size(), 0.0f);
  if (n < 2) return z;
  const double mean = sum / n;
  const double sd = std::sqrt(std::max(sq / n - mean * mean, 0.0));
  if (sd < 1e-6) return z;
  for (size_t i = 0; i < v.size(); ++i)
    if (std::isfinite(v[i])) z[i] = static_cast<float>((v[i] - mean) / sd);
  return z;
}

}  // namespace

std::vector<float> intensity_track(const float* x, std::size_t n, int sample_rate, double hop_s,
                                   double window_s, std::size_t frames) {
  std::vector<float> out(frames, -120.0f);
  const long long hop = std::max<long long>(1, std::llround(hop_s * sample_rate));
  const long long win = std::max<long long>(2, std::llround(window_s * sample_rate));
  std::vector<double> w(static_cast<size_t>(win));
  double wsum = 0;
  for (long long j = 0; j < win; ++j) {
    w[j] = 0.5 - 0.5 * std::cos(2.0 * 3.14159265358979323846 * (j + 0.5) / win);
    wsum += w[j];
  }
  for (std::size_t f = 0; f < frames; ++f) {
    const long long start = static_cast<long long>(f) * hop - win / 2;
    double acc = 0;
    for (long long j = 0; j < win; ++j) {
      const long long k = start + j;
      if (k < 0 || k >= static_cast<long long>(n)) continue;
      acc += w[j] * x[k] * x[k];
    }
    out[f] = static_cast<float>(10.0 * std::log10(acc / wsum + 1e-12));
  }
  return out;
}

Prosody analyze_prosody(const float* x, std::size_t n, int sample_rate, const PitchTrack& pitch,
                        const std::vector<float>& semitones, const ProsodyConfig& cfg) {
  Prosody p;
  p.hop_s = pitch.hop_s;
  const std::size_t frames = pitch.hz.size();
  if (frames == 0 || n == 0) return p;
  p.intensity_db = intensity_track(x, n, sample_rate, pitch.hop_s, cfg.window_s, frames);
  const auto& I = p.intensity_db;

  // Speech level and silence threshold. The floor term protects noisy takes.
  const float level = percentile(I, 0.95);
  const float floor = percentile(I, 0.10);
  p.speech_level_db = level;
  const float sil = std::min(std::max(level - static_cast<float>(cfg.silence_below_level_db), floor + 6.0f),
                             level - 6.0f);

  // Speech span: first and last runs of >= 3 frames above the silence threshold.
  auto loud = [&](std::size_t i) { return I[i] > sil; };
  long long first = -1, last = -1;
  for (std::size_t i = 0; i + 2 < frames; ++i)
    if (loud(i) && loud(i + 1) && loud(i + 2)) { first = static_cast<long long>(i); break; }
  for (std::size_t i = frames; i-- > 2;)
    if (loud(i) && loud(i - 1) && loud(i - 2)) { last = static_cast<long long>(i); break; }
  if (first < 0 || last <= first) return p;
  p.speech_start_s = first * p.hop_s;
  p.speech_end_s = last * p.hop_s;

  // Pauses inside the span.
  double paused_s = 0;
  for (long long i = first; i <= last;) {
    if (loud(static_cast<std::size_t>(i))) { ++i; continue; }
    long long j = i;
    while (j <= last && !loud(static_cast<std::size_t>(j))) ++j;
    const double dur = (j - i) * p.hop_s;
    if (dur >= cfg.min_pause_s) {
      p.pauses.push_back({i * p.hop_s, j * p.hop_s});
      paused_s += dur;
    }
    i = j;
  }

  // Syllable nuclei: voiced peaks of smoothed intensity separated by dips.
  std::vector<float> s(frames);
  for (std::size_t i = 0; i < frames; ++i) {
    const std::size_t a = i > 0 ? i - 1 : i, b = i + 1 < frames ? i + 1 : i;
    s[i] = (I[a] + I[i] + I[b]) / 3.0f;
  }
  auto voiced_near = [&](long long i) {
    for (long long j = std::max<long long>(0, i - 2); j <= std::min<long long>(frames - 1, i + 2); ++j)
      if (pitch.hz[static_cast<size_t>(j)] > 0) return true;
    return false;
  };
  const float peak_floor = sil + 8.0f;
  const float dip = static_cast<float>(cfg.nucleus_min_dip_db);
  std::vector<long long> peaks;
  for (long long i = std::max<long long>(first, 1); i < std::min<long long>(last, frames - 1); ++i) {
    if (!(s[i] > s[i - 1] && s[i] >= s[i + 1]) || s[i] < peak_floor || !voiced_near(i)) continue;
    if (peaks.empty()) { peaks.push_back(i); continue; }
    const long long a = peaks.back();
    float m = s[a];
    for (long long k = a; k <= i; ++k) m = std::min(m, s[k]);
    if (s[a] - m >= dip && s[i] - m >= dip) peaks.push_back(i);
    else if (s[i] > s[a]) peaks.back() = i;  // same syllable: keep the stronger peak
  }

  const float span_db = static_cast<float>(cfg.nucleus_span_db);
  for (long long pk : peaks) {
    long long a = pk, b = pk;
    while (a > first && s[a - 1] >= s[pk] - span_db) --a;
    while (b < last && s[b + 1] >= s[pk] - span_db) ++b;
    Nucleus nu;
    nu.time_s = pk * p.hop_s;
    nu.start_s = a * p.hop_s;
    nu.end_s = (b + 1) * p.hop_s;
    nu.intensity_db = s[pk];
    double sum = 0;
    int cnt = 0;
    for (long long k = a; k <= b; ++k) {
      const float st = static_cast<size_t>(k) < semitones.size() ? semitones[k] : kNaN;
      if (std::isfinite(st)) { sum += st; ++cnt; }
    }
    nu.pitch_st = cnt > 0 ? static_cast<float>(sum / cnt) : kNaN;
    p.nuclei.push_back(nu);
  }

  // Prominence: pitch excursion against neighbours (robust to declination),
  // nucleus duration and intensity. Loudness alone never makes a syllable prominent.
  const size_t m = p.nuclei.size();
  std::vector<float> exc(m, kNaN), dur(m), inten(m);
  for (size_t k = 0; k < m; ++k) {
    auto& nu = p.nuclei[k];
    dur[k] = static_cast<float>(std::log(nu.end_s - nu.start_s));
    inten[k] = nu.intensity_db;
    if (!std::isfinite(nu.pitch_st)) continue;
    double ns = 0;
    int nc = 0;
    if (k > 0 && std::isfinite(p.nuclei[k - 1].pitch_st)) { ns += p.nuclei[k - 1].pitch_st; ++nc; }
    if (k + 1 < m && std::isfinite(p.nuclei[k + 1].pitch_st)) { ns += p.nuclei[k + 1].pitch_st; ++nc; }
    exc[k] = nc > 0 ? static_cast<float>(nu.pitch_st - ns / nc) : 0.0f;
    nu.excursion_st = exc[k];
  }
  if (m >= 3) {
    const auto zp = zscores(exc), zd = zscores(dur), zi = zscores(inten);
    for (size_t k = 0; k < m; ++k) {
      auto& nu = p.nuclei[k];
      nu.prominence = 0.45f * zp[k] + 0.35f * zd[k] + 0.20f * zi[k];
      nu.prominent = nu.prominence >= cfg.prominent_threshold && (zp[k] > 0.3f || zd[k] > 0.3f);
    }
  }

  const double span = p.speech_end_s - p.speech_start_s;
  if (span > 0) {
    p.speaking_rate = static_cast<float>(m / span);
    p.articulation_rate = static_cast<float>(m / std::max(span - paused_s, 1e-3));
  }
  std::vector<float> voiced;
  for (float st : semitones)
    if (std::isfinite(st)) voiced.push_back(st);
  if (voiced.size() >= 5) p.pitch_range_st = percentile(voiced, 0.90) - percentile(voiced, 0.10);
  return p;
}

}  // namespace echo
