// Echo end-of-speech detection for captured takes (spec §5.1).
//
// Streaming and real-time safe: push() is called from the capture callback
// with any block size and works on 10 ms frames. Speech is energy above an
// adaptive noise floor. A take "ends" when at least `min_speech_ms` of speech
// has been heard and is followed by `trailing_silence_ms` of silence.
#pragma once

#include <cstdint>

namespace echo {

struct EndpointConfig {
  int sample_rate = 48000;
  double frame_ms = 10.0;
  double min_speech_ms = 300.0;       // speech needed before an end can fire
  double trailing_silence_ms = 700.0; // silence that ends the take
  // Speech the take is expected to hold (0: unknown). Until that much has been
  // heard, a pause is someone reading on, and only `hesitation_ms` of silence
  // ends the take.
  double expected_speech_ms = 0.0;
  double hesitation_ms = 2500.0;
  double onset_ms = 30.0;             // consecutive loud frames that open speech
  double speech_above_floor_db = 12.0;
  double release_above_floor_db = 6.0;  // hysteresis: stays speech until below this
  double min_speech_db = -50.0;       // absolute: quieter is never speech
  double learn_ms = 100.0;  // unseeded: floor = quietest frame of this window
};

enum class EndpointEvent { none = 0, speech_start = 1, speech_end = 2 };

class Endpointer {
 public:
  explicit Endpointer(const EndpointConfig& cfg = {});

  // Starts a new take. `noise_floor_db` seeds the floor (measured while the
  // microphone was armed); pass NaN to learn it from the first 100 ms.
  void reset(double noise_floor_db);

  // Feeds samples. Returns the first event raised inside this block (at most
  // one start and one end per take).
  EndpointEvent push(const float* x, int n);

  bool in_speech() const { return in_speech_; }
  bool ended() const { return ended_; }
  // Sample index (from reset) of the first speech frame / last speech frame; -1 if unknown.
  int64_t speech_start() const { return speech_start_; }
  int64_t speech_end() const { return speech_end_; }
  double noise_floor_db() const { return floor_db_; }
  double last_frame_db() const { return last_db_; }

 private:
  EndpointEvent frame(double db);

  EndpointConfig cfg_;
  int frame_len_;
  int fill_ = 0;
  double acc_ = 0;
  int64_t frames_ = 0;
  double floor_db_;
  double last_db_ = -120;
  bool in_speech_ = false;
  bool confirmed_ = false;
  bool ended_ = false;
  int loud_run_ = 0;
  int quiet_run_ = 0;
  int learn_left_ = 0;
  int64_t speech_frames_ = 0;
  int64_t candidate_start_ = -1;
  int64_t speech_start_ = -1;
  int64_t speech_end_ = -1;
};

}  // namespace echo
