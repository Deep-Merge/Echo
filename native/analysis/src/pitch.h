// Echo shared analysis: pitch extraction and speaker-relative normalization.
//
// Pure functions with no audio-device dependencies so they can be unit tested
// on any host. Times are measured from the first sample of the analysis signal
// (time origin = sample 0). Frame i is centered at i * hop.
#pragma once

#include <cstddef>
#include <vector>

namespace echo {

struct PitchConfig {
  int sample_rate = 16000;     // analysis stream rate
  double hop_s = 0.010;        // 10 ms hop (spec §07)
  double window_s = 0.040;     // integration window
  double min_hz = 60.0;        // broad search range: low male voices
  double max_hz = 500.0;       // to high female voices
  double yin_threshold = 0.20;       // CMND: clearly periodic, seeds voicing
  double yin_loose_threshold = 0.40; // CMND: may extend an adjacent voiced run
  double continuity_semitones = 3.0; // max pitch step for extending a run
  double silence_db = -35.0;   // frame RMS gate relative to loudest frame
  double abs_floor_rms = 1e-4; // never voice frames below this RMS
  int min_voiced_run = 3;      // min clearly periodic frames per voiced run
  int smooth_window = 5;       // median filter (frames) inside voiced runs
};

struct PitchTrack {
  double hop_s = 0.010;
  std::vector<float> hz;          // 0 = unvoiced / unreliable
  std::vector<float> confidence;  // 0..1, 1 - CMND minimum
};

// Low-pass and decimate by an integer factor. Linear-phase FIR, centered, so
// output sample k corresponds exactly to input sample k * factor.
std::vector<float> decimate(const float* x, std::size_t n, int factor);

// YIN-based f0 tracking with an energy gate, voicing hysteresis, octave-jump smoothing inside voiced
// runs and removal of short voiced islands. Never bridges silent gaps.
PitchTrack extract_pitch(const float* x, std::size_t n, const PitchConfig& cfg);

// Robust median of voiced frames. Returns 0 when nothing is voiced.
float median_voiced_hz(const PitchTrack& track);

// 12 * log2(hz / ref_hz) per frame; NaN for unvoiced frames or ref <= 0.
std::vector<float> to_semitones(const PitchTrack& track, float ref_hz);

// Fraction of frames that are voiced (0..1).
float voiced_fraction(const PitchTrack& track);

}  // namespace echo
