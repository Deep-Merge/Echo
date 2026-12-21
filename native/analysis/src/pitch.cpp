#include "pitch.h"

#include <algorithm>
#include <cmath>
#include <limits>

namespace echo {
namespace {

constexpr double kPi = 3.14159265358979323846;

// Windowed-sinc low-pass taps (Blackman), cutoff in cycles/sample.
std::vector<float> lowpass_taps(int taps, double cutoff) {
  std::vector<float> h(taps);
  const int m = taps - 1;
  double sum = 0.0;
  for (int i = 0; i < taps; ++i) {
    const double k = i - m / 2.0;
    const double sinc = k == 0.0 ? 2.0 * cutoff
                                 : std::sin(2.0 * kPi * cutoff * k) / (kPi * k);
    const double w = 0.42 - 0.5 * std::cos(2.0 * kPi * i / m) +
                     0.08 * std::cos(4.0 * kPi * i / m);
    h[i] = static_cast<float>(sinc * w);
    sum += h[i];
  }
  for (auto& v : h) v = static_cast<float>(v / sum);
  return h;
}

float median_of(std::vector<float> v) {
  if (v.empty()) return 0.0f;
  const std::size_t mid = v.size() / 2;
  std::nth_element(v.begin(), v.begin() + mid, v.end());
  float m = v[mid];
  if (v.size() % 2 == 0) {
    const float lower = *std::max_element(v.begin(), v.begin() + mid);
    m = 0.5f * (m + lower);
  }
  return m;
}

}  // namespace

std::vector<float> decimate(const float* x, std::size_t n, int factor, const ProgressSink* progress) {
  if (factor <= 1) return std::vector<float>(x, x + n);
  // Cutoff slightly below the new Nyquist to limit aliasing.
  const auto h = lowpass_taps(16 * factor + 1, 0.45 / factor);
  const int half = static_cast<int>(h.size() / 2);
  const std::size_t out_n = (n + factor - 1) / factor;
  std::vector<float> y(out_n, 0.0f);
  for (std::size_t k = 0; k < out_n; ++k) {
    if (progress != nullptr && (k & 4095) == 0) progress->report(k, out_n);
    // Taps j with 0 <= c + j - half < n; the same sum, in the same order, as
    // checking each index, without a branch in the inner loop.
    const long long base = static_cast<long long>(k) * factor - half;
    const int taps = static_cast<int>(h.size());
    const int lo = static_cast<int>(std::max(0LL, -base));
    const int hi = static_cast<int>(std::min<long long>(taps, static_cast<long long>(n) - base));
    double acc = 0.0;
    for (int j = lo; j < hi; ++j) acc += h[j] * x[base + j];
    y[k] = static_cast<float>(acc);
  }
  return y;
}

PitchTrack extract_pitch(const float* x, std::size_t n, const PitchConfig& cfg) {
  PitchTrack track;
  track.hop_s = cfg.hop_s;
  if (n == 0 || cfg.sample_rate <= 0) return track;

  const double sr = cfg.sample_rate;
  const int hop = std::max(1, static_cast<int>(std::lround(cfg.hop_s * sr)));
  const int win = std::max(16, static_cast<int>(std::lround(cfg.window_s * sr)));
  const int tau_min = std::max(2, static_cast<int>(std::floor(sr / cfg.max_hz)));
  const int tau_max = static_cast<int>(std::ceil(sr / cfg.min_hz));
  const std::size_t frames = n / hop + 1;

  auto sample = [&](long long i) -> double {
    return (i >= 0 && i < static_cast<long long>(n)) ? x[i] : 0.0;
  };

  // Frame RMS over the integration window, used for the silence gate.
  std::vector<double> rms(frames, 0.0);
  double max_rms = 0.0;
  for (std::size_t f = 0; f < frames; ++f) {
    const long long start = static_cast<long long>(f) * hop - win / 2;
    double e = 0.0;
    for (int j = 0; j < win; ++j) {
      const double s = sample(start + j);
      e += s * s;
    }
    rms[f] = std::sqrt(e / win);
    max_rms = std::max(max_rms, rms[f]);
  }
  const double gate =
      std::max(cfg.abs_floor_rms, max_rms * std::pow(10.0, cfg.silence_db / 20.0));

  track.hz.assign(frames, 0.0f);
  track.confidence.assign(frames, 0.0f);
  // Per-frame best period candidate and its CMND value (1 = aperiodic).
  std::vector<float> cand_hz(frames, 0.0f);
  std::vector<float> cand_cmnd(frames, 1.0f);
  std::vector<double> d(tau_max + 2, 0.0);
  std::vector<double> cmnd(tau_max + 2, 1.0);
  std::vector<double> buf(win + tau_max + 2, 0.0);

  for (std::size_t f = 0; f < frames; ++f) {
    if (cfg.progress != nullptr && (f & 255) == 0) cfg.progress->report(f, frames);
    if (rms[f] < gate) continue;
    const long long start = static_cast<long long>(f) * hop - win / 2;
    for (std::size_t j = 0; j < buf.size(); ++j) buf[j] = sample(start + j);

    // Difference function and cumulative-mean normalization (YIN steps 2-3).
    double running = 0.0;
    cmnd[0] = 1.0;
    for (int tau = 1; tau <= tau_max; ++tau) {
      double acc = 0.0;
      for (int j = 0; j < win; ++j) {
        const double diff = buf[j] - buf[j + tau];
        acc += diff * diff;
      }
      d[tau] = acc;
      running += acc;
      cmnd[tau] = running > 0.0 ? acc * tau / running : 1.0;
    }

    // Step 4: the first dip below the strict threshold (then its minimum)
    // avoids subharmonic picks; without one, fall back to the global minimum.
    int best = -1;
    for (int tau = tau_min; tau <= tau_max; ++tau) {
      if (cmnd[tau] < cfg.yin_threshold) {
        while (tau + 1 <= tau_max && cmnd[tau + 1] < cmnd[tau]) ++tau;
        best = tau;
        break;
      }
    }
    if (best < 0) {
      best = tau_min;
      for (int tau = tau_min + 1; tau <= tau_max; ++tau)
        if (cmnd[tau] < cmnd[best]) best = tau;
    }
    if (cmnd[best] >= cfg.yin_loose_threshold) continue;  // aperiodic

    // Parabolic interpolation (step 5).
    double refined = best;
    if (best > tau_min && best < tau_max) {
      const double a = cmnd[best - 1], b = cmnd[best], c = cmnd[best + 1];
      const double denom = a - 2.0 * b + c;
      if (std::fabs(denom) > 1e-12) refined = best + 0.5 * (a - c) / denom;
    }
    const double hz = sr / refined;
    if (hz < cfg.min_hz * 0.97 || hz > cfg.max_hz * 1.03) continue;
    cand_hz[f] = static_cast<float>(hz);
    cand_cmnd[f] = static_cast<float>(cmnd[best]);
  }

  // Voicing hysteresis: clearly periodic frames seed voiced regions; weaker
  // candidates join only when adjacent to a voiced frame with continuous
  // pitch. Isolated weak candidates (noise, breath) stay unvoiced.
  std::vector<char> voiced(frames, 0);
  for (std::size_t f = 0; f < frames; ++f)
    voiced[f] = cand_hz[f] > 0.0f && cand_cmnd[f] < cfg.yin_threshold;
  const float max_jump = static_cast<float>(cfg.continuity_semitones / 12.0);
  auto joins = [&](std::size_t f, std::size_t nb) {
    return !voiced[f] && voiced[nb] && cand_hz[f] > 0.0f &&
           std::fabs(std::log2(cand_hz[f] / cand_hz[nb])) <= max_jump;
  };
  for (bool grew = true; grew;) {
    grew = false;
    for (std::size_t f = 1; f < frames; ++f)
      if (joins(f, f - 1)) { voiced[f] = 1; grew = true; }
    for (std::size_t f = frames - 1; f-- > 0;)
      if (joins(f, f + 1)) { voiced[f] = 1; grew = true; }
  }
  for (std::size_t f = 0; f < frames; ++f) {
    if (!voiced[f]) continue;
    track.hz[f] = cand_hz[f];
    track.confidence[f] = std::clamp(1.0f - cand_cmnd[f], 0.0f, 1.0f);
  }

  // Post-processing within voiced runs only; silent gaps are never bridged.
  auto for_each_run = [&](auto&& fn) {
    std::size_t i = 0;
    while (i < frames) {
      if (track.hz[i] <= 0.0f) { ++i; continue; }
      std::size_t j = i;
      while (j < frames && track.hz[j] > 0.0f) ++j;
      fn(i, j);
      i = j;
    }
  };

  // 1) Drop weak voiced islands: a run must contain at least min_voiced_run
  //    clearly periodic (seed) frames. Window spreading alone cannot turn a
  //    click into a "voiced" run.
  for_each_run([&](std::size_t a, std::size_t b) {
    int seeds = 0;
    for (std::size_t k = a; k < b; ++k)
      if (cand_cmnd[k] < cfg.yin_threshold) ++seeds;
    if (seeds < cfg.min_voiced_run) {
      for (std::size_t k = a; k < b; ++k) { track.hz[k] = 0.0f; track.confidence[k] = 0.0f; }
    }
  });

  // 2) Octave-jump repair and median smoothing in the log domain.
  const int half = std::max(0, cfg.smooth_window / 2);
  std::vector<float> smoothed = track.hz;
  for_each_run([&](std::size_t a, std::size_t b) {
    std::vector<float> run_log;
    for (std::size_t k = a; k < b; ++k) run_log.push_back(std::log2(track.hz[k]));
    const float run_median = median_of(run_log);
    for (std::size_t k = a; k < b; ++k) {
      float v = std::log2(track.hz[k]);
      // A frame about one octave off the run median is folded back.
      const float off = v - run_median;
      if (off > 0.75f && std::fabs(off - 1.0f) < 0.25f) v -= 1.0f;
      if (off < -0.75f && std::fabs(off + 1.0f) < 0.25f) v += 1.0f;
      run_log[k - a] = v;
    }
    for (std::size_t k = a; k < b; ++k) {
      const std::size_t lo = k - a >= static_cast<std::size_t>(half) ? k - half : a;
      const std::size_t hi = std::min(b, k + half + 1);
      std::vector<float> w(run_log.begin() + (lo - a), run_log.begin() + (hi - a));
      smoothed[k] = std::exp2(median_of(w));
    }
  });
  track.hz = std::move(smoothed);
  return track;
}

float median_voiced_hz(const PitchTrack& track) {
  std::vector<float> v;
  for (float h : track.hz) if (h > 0.0f) v.push_back(h);
  return median_of(v);
}

std::vector<float> to_semitones(const PitchTrack& track, float ref_hz) {
  std::vector<float> out(track.hz.size(), std::numeric_limits<float>::quiet_NaN());
  if (ref_hz <= 0.0f) return out;
  for (std::size_t i = 0; i < track.hz.size(); ++i) {
    if (track.hz[i] > 0.0f) out[i] = 12.0f * std::log2(track.hz[i] / ref_hz);
  }
  return out;
}

float voiced_fraction(const PitchTrack& track) {
  if (track.hz.empty()) return 0.0f;
  std::size_t c = 0;
  for (float h : track.hz) if (h > 0.0f) ++c;
  return static_cast<float>(c) / track.hz.size();
}

}  // namespace echo
