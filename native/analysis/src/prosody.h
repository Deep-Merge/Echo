// Echo prosody features beyond pitch (spec §5.2): intensity, pauses, syllable
// nuclei, prominence and rates. Pure functions over the 16 kHz analysis
// stream and its pitch track; frame i is centered at i * hop like the pitch.
#pragma once

#include <cstddef>
#include <vector>

#include "pitch.h"

namespace echo {

struct ProsodyConfig {
  double window_s = 0.040;           // intensity integration window
  double silence_below_level_db = 25; // silence = this far below the speech level (p95)
  double min_pause_s = 0.120;        // shorter silences are closures, not pauses
  double nucleus_min_dip_db = 2.0;   // dip between neighbouring syllable peaks
  double nucleus_span_db = 3.0;      // nucleus extends while within this of its peak
  double prominent_threshold = 0.75; // combined z-score
};

struct Pause {
  double start_s = 0;
  double end_s = 0;
};

struct Nucleus {
  double time_s = 0;    // intensity peak
  double start_s = 0;   // span within nucleus_span_db of the peak
  double end_s = 0;
  float intensity_db = 0;
  float pitch_st = 0;     // mean speaker-relative semitones over the span (NaN if none)
  float excursion_st = 0; // pitch relative to neighbouring nuclei
  float prominence = 0;   // weighted z-score; 0 when fewer than 3 nuclei
  bool prominent = false;
};

struct Prosody {
  double hop_s = 0.010;
  std::vector<float> intensity_db;  // per frame, dBFS
  double speech_start_s = -1;
  double speech_end_s = -1;
  float speech_level_db = -120;
  std::vector<Pause> pauses;
  std::vector<Nucleus> nuclei;
  float speaking_rate = 0;      // nuclei per second, pauses included
  float articulation_rate = 0;  // nuclei per second, pauses excluded
  float pitch_range_st = 0;     // p90 - p10 of voiced semitones
};

// Intensity per frame (dBFS) aligned with a pitch track of `frames` frames.
std::vector<float> intensity_track(const float* x, std::size_t n, int sample_rate, double hop_s,
                                   double window_s, std::size_t frames);

Prosody analyze_prosody(const float* x, std::size_t n, int sample_rate, const PitchTrack& pitch,
                        const std::vector<float>& semitones, const ProsodyConfig& cfg = {});

}  // namespace echo
