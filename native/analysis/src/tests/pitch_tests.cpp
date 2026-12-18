// Unit tests for the shared pitch analysis. Signals are synthetic fixtures
// (allowed in tests only, spec Â§12). Each test prints PASS/FAIL; the process
// exit code is the number of failures.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <functional>
#include <random>
#include <string>
#include <vector>

#include "pitch.h"

namespace {

constexpr double kPi = 3.14159265358979323846;
constexpr int kRate = 16000;

struct Segment {
  double hz;        // 0 = silence, < 0 = white noise (unvoiced consonant)
  double seconds;
};

// Voice-like harmonic tone (8 harmonics, 1/k amplitude) with continuous
// phase across segments and short 10 ms ramps between pitch steps.
std::vector<float> synth(const std::vector<Segment>& segs, unsigned seed = 7) {
  std::vector<float> out;
  std::mt19937 rng(seed);
  std::normal_distribution<float> noise(0.0f, 0.08f);
  double phase = 0.0;
  double prev_hz = 0.0;
  for (const auto& s : segs) {
    const int n = static_cast<int>(s.seconds * kRate);
    const int ramp = static_cast<int>(0.010 * kRate);
    for (int i = 0; i < n; ++i) {
      if (s.hz == 0.0) { out.push_back(0.0f); prev_hz = 0.0; continue; }
      if (s.hz < 0.0) { out.push_back(noise(rng)); prev_hz = 0.0; continue; }
      double hz = s.hz;
      if (prev_hz > 0.0 && i < ramp) hz = prev_hz + (s.hz - prev_hz) * i / ramp;
      phase += 2.0 * kPi * hz / kRate;
      double v = 0.0;
      for (int k = 1; k <= 8; ++k) v += std::sin(k * phase) / k;
      out.push_back(static_cast<float>(0.25 * v));
    }
    if (s.hz > 0.0) prev_hz = s.hz;
  }
  return out;
}

echo::PitchTrack analyze(const std::vector<float>& x) {
  echo::PitchConfig cfg;
  cfg.sample_rate = kRate;
  return echo::extract_pitch(x.data(), x.size(), cfg);
}

std::vector<float> relative(const echo::PitchTrack& t) {
  return echo::to_semitones(t, echo::median_voiced_hz(t));
}

// Mean |a - b| over frames voiced in both. Coverage = frames voiced in both
// divided by frames voiced in either (silence is excluded).
double mean_abs_diff(const std::vector<float>& a, const std::vector<float>& b,
                     double* coverage = nullptr) {
  double sum = 0.0;
  int n = 0, either = 0;
  const size_t len = std::min(a.size(), b.size());
  for (size_t i = 0; i < len; ++i) {
    if (!std::isnan(a[i]) || !std::isnan(b[i])) ++either;
    if (std::isnan(a[i]) || std::isnan(b[i])) continue;
    sum += std::fabs(a[i] - b[i]);
    ++n;
  }
  if (coverage) *coverage = either ? static_cast<double>(n) / either : 0.0;
  return n ? sum / n : 1e9;
}

// Median Hz over frames whose centers lie in [t0, t1).
double median_in(const echo::PitchTrack& t, double t0, double t1) {
  std::vector<float> v;
  for (size_t i = 0; i < t.hz.size(); ++i) {
    const double c = i * t.hop_s;
    if (c >= t0 && c < t1 && t.hz[i] > 0) v.push_back(t.hz[i]);
  }
  if (v.empty()) return 0.0;
  std::sort(v.begin(), v.end());
  return v[v.size() / 2];
}

int voiced_in(const echo::PitchTrack& t, double t0, double t1) {
  int c = 0;
  for (size_t i = 0; i < t.hz.size(); ++i) {
    const double ct = i * t.hop_s;
    if (ct >= t0 && ct < t1 && t.hz[i] > 0) ++c;
  }
  return c;
}

int voiced_runs(const echo::PitchTrack& t) {
  int runs = 0;
  bool in = false;
  for (float h : t.hz) {
    if (h > 0 && !in) ++runs;
    in = h > 0;
  }
  return runs;
}

int failures = 0;

void check(const std::string& name, bool ok, const std::string& detail) {
  std::printf("%s  %-58s %s\n", ok ? "PASS" : "FAIL", name.c_str(), detail.c_str());
  if (!ok) ++failures;
}

std::string fmt(const char* f, double a, double b = 0, double c = 0) {
  char buf[160];
  std::snprintf(buf, sizeof buf, f, a, b, c);
  return buf;
}

}  // namespace

int main() {
  // 1. Accuracy on steady tones across the vocal range.
  for (double hz : {85.0, 110.0, 150.0, 220.0, 330.0, 440.0}) {
    const auto t = analyze(synth({{0, 0.1}, {hz, 0.5}, {0, 0.1}}));
    const double est = median_in(t, 0.15, 0.55);
    const double cents = est > 0 ? 1200.0 * std::log2(est / hz) : 1e9;
    check("steady " + std::to_string(static_cast<int>(hz)) + " Hz within 20 cents",
          std::fabs(cents) < 20.0, fmt("est %.2f Hz (%.1f cents)", est, cents));
  }

  // 2. Spec Â§07 fixture: 200/240/180 Hz vs 100/120/90 Hz are equivalent in
  //    speaker-relative semitones; a flat 100 Hz take stays distinguishable.
  const auto female = analyze(synth({{0, 0.1}, {200, 0.3}, {240, 0.3}, {180, 0.3}, {0, 0.1}}));
  const auto male = analyze(synth({{0, 0.1}, {100, 0.3}, {120, 0.3}, {90, 0.3}, {0, 0.1}}));
  const auto flat = analyze(synth({{0, 0.1}, {100, 0.9}, {0, 0.1}}));
  double cov = 0.0;
  const double d_same = mean_abs_diff(relative(female), relative(male), &cov);
  check("cross-register contours match in relative semitones", d_same < 0.3 && cov > 0.90,
        fmt("mean diff %.3f st, joint coverage %.0f%%", d_same, cov * 100));
  const double d_flat = mean_abs_diff(relative(female), relative(flat));
  check("flat take is distinguishable from the moving contour", d_flat > 1.5,
        fmt("mean diff %.3f st", d_flat));
  {
    const auto rel = relative(male);
    const double rise = median_in(male, 0.45, 0.65) > 0
                            ? 12.0 * std::log2(median_in(male, 0.45, 0.65) / median_in(male, 0.15, 0.35))
                            : 0.0;
    check("rise 100->120 Hz measures ~3.16 st", std::fabs(rise - 3.156) < 0.2,
          fmt("measured %.3f st", rise));
    (void)rel;
  }

  // 3. Inverted contour (falling where the reference rises) is far apart.
  const auto inverted = analyze(synth({{0, 0.1}, {120, 0.3}, {100, 0.3}, {133, 0.3}, {0, 0.1}}));
  const double d_inv = mean_abs_diff(relative(male), relative(inverted));
  check("inverted contour differs from the reference", d_inv > 1.5,
        fmt("mean diff %.3f st", d_inv));

  // 4. Regression #3: a 400 ms silence between two words is never bridged.
  const auto gap = analyze(synth({{0, 0.1}, {200, 0.3}, {0, 0.4}, {200, 0.3}, {0, 0.1}}));
  const int inside = voiced_in(gap, 0.45, 0.75);
  check("400 ms silence stays unvoiced", inside == 0, fmt("%.0f voiced frames inside", inside));
  check("two words produce two voiced runs", voiced_runs(gap) == 2,
        fmt("%.0f runs", voiced_runs(gap)));

  // 5. Regression #4: phrase ending on an unvoiced consonant (noise burst)
  //    produces no artificial pitch drop: noise frames are unvoiced.
  const auto fric = analyze(synth({{0, 0.1}, {180, 0.4}, {-1, 0.15}, {0, 0.1}}));
  const int noise_voiced = voiced_in(fric, 0.53, 0.64);
  double min_tail = 1e9;
  for (size_t i = 0; i < fric.hz.size(); ++i)
    if (fric.hz[i] > 0) min_tail = std::min<double>(min_tail, fric.hz[i]);
  check("unvoiced final consonant is not tracked as pitch", noise_voiced <= 1,
        fmt("%.0f voiced frames in the noise", noise_voiced));
  check("no artificial drop below the real ending", min_tail > 170.0,
        fmt("lowest tracked %.1f Hz", min_tail));

  // 6. Pure silence and a tiny click return no pitch (insufficient evidence).
  const auto silent = analyze(synth({{0, 1.0}}));
  check("silence yields no voiced frames", echo::voiced_fraction(silent) == 0.0f, "");
  check("median of empty track is 0", echo::median_voiced_hz(silent) == 0.0f, "");
  const auto blip = analyze(synth({{0, 0.3}, {200, 0.02}, {0, 0.3}}));
  check("20 ms blip is dropped as a short island", voiced_runs(blip) == 0,
        fmt("%.0f runs", voiced_runs(blip)));

  // 7. A copy delayed by 300 ms keeps the same shape (timing is separate).
  const auto delayed = analyze(synth({{0, 0.4}, {100, 0.3}, {120, 0.3}, {90, 0.3}, {0, 0.1}}));
  std::vector<float> a = relative(male), b = relative(delayed);
  b.erase(b.begin(), b.begin() + 30);  // remove the known 300 ms offset
  const double d_shift = mean_abs_diff(a, b);
  check("300 ms delayed copy matches shape after offset", d_shift < 0.3,
        fmt("mean diff %.3f st", d_shift));
  const int first_a = [&] { for (size_t i = 0; i < male.hz.size(); ++i) if (male.hz[i] > 0) return (int)i; return -1; }();
  const int first_b = [&] { for (size_t i = 0; i < delayed.hz.size(); ++i) if (delayed.hz[i] > 0) return (int)i; return -1; }();
  check("timing delay remains measurable (~300 ms)", std::abs((first_b - first_a) - 30) <= 2,
        fmt("onset delta %.0f ms", (first_b - first_a) * 10.0));

  // 8. Decimation keeps time origin: a 48 kHz onset maps to the same time.
  {
    std::vector<float> x48(48000, 0.0f);
    for (int i = 24000; i < 48000; ++i) x48[i] = static_cast<float>(0.3 * std::sin(2 * kPi * 200 * i / 48000.0));
    const auto y = echo::decimate(x48.data(), x48.size(), 3);
    int onset = -1;
    for (size_t i = 0; i < y.size(); ++i) if (std::fabs(y[i]) > 0.05f) { onset = (int)i; break; }
    check("decimation preserves time origin", y.size() == 16000 && std::abs(onset - 8000) <= 3,
          fmt("%.0f samples, onset at %.0f (expected 8000)", (double)y.size(), onset));
  }

  std::printf("\n%d failure(s)\n", failures);
  return failures;
}
