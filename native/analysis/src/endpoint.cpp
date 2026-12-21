#include "endpoint.h"

#include <algorithm>
#include <cmath>

namespace echo {

Endpointer::Endpointer(const EndpointConfig& cfg)
    : cfg_(cfg),
      frame_len_(std::max(1, static_cast<int>(std::lround(cfg.sample_rate * cfg.frame_ms / 1000.0)))),
      floor_db_(-60.0) {}

void Endpointer::reset(double noise_floor_db) {
  fill_ = 0;
  acc_ = 0;
  frames_ = 0;
  learn_left_ = std::isnan(noise_floor_db) ? std::max(1, static_cast<int>(std::lround(cfg_.learn_ms / cfg_.frame_ms))) : 0;
  floor_db_ = std::isnan(noise_floor_db) ? 0.0 : std::clamp(noise_floor_db, -90.0, -20.0);
  last_db_ = -120;
  in_speech_ = confirmed_ = ended_ = false;
  loud_run_ = quiet_run_ = 0;
  speech_frames_ = 0;
  candidate_start_ = speech_start_ = speech_end_ = -1;
}

EndpointEvent Endpointer::push(const float* x, int n) {
  EndpointEvent first = EndpointEvent::none;
  for (int i = 0; i < n; ++i) {
    acc_ += static_cast<double>(x[i]) * x[i];
    if (++fill_ == frame_len_) {
      const double db = 10.0 * std::log10(acc_ / frame_len_ + 1e-12);
      fill_ = 0;
      acc_ = 0;
      const EndpointEvent e = frame(db);
      if (first == EndpointEvent::none) first = e;
    }
  }
  return first;
}

EndpointEvent Endpointer::frame(double db) {
  const int64_t f = frames_++;
  last_db_ = db;
  if (ended_) return EndpointEvent::none;
  if (learn_left_ > 0) {
    // Unseeded: the quietest frame of the first 100 ms is the room.
    floor_db_ = std::clamp(std::min(floor_db_, db), -90.0, -20.0);
    --learn_left_;
    return EndpointEvent::none;
  }

  const double ms = cfg_.frame_ms;
  const int onset_frames = std::max(1, static_cast<int>(std::lround(cfg_.onset_ms / ms)));
  const double on = std::max(floor_db_ + cfg_.speech_above_floor_db, cfg_.min_speech_db);
  const double off = std::max(floor_db_ + cfg_.release_above_floor_db, cfg_.min_speech_db - 6.0);
  EndpointEvent event = EndpointEvent::none;

  if (!in_speech_) {
    if (db > on) {
      if (loud_run_++ == 0) candidate_start_ = f;
      if (loud_run_ >= onset_frames) {
        in_speech_ = true;
        quiet_run_ = 0;
        speech_frames_ += loud_run_;
        speech_end_ = (f + 1) * frame_len_;
        if (speech_start_ < 0) {
          speech_start_ = candidate_start_ * frame_len_;
          event = EndpointEvent::speech_start;
        }
      }
    } else {
      loud_run_ = 0;
      // Track the room: fall quickly, rise slowly (5 dB/s) so speech never becomes "floor".
      if (db < floor_db_) floor_db_ += (db - floor_db_) * 0.3;
      else floor_db_ += std::min(db - floor_db_, 0.05 * ms / 10.0);
      floor_db_ = std::clamp(floor_db_, -90.0, -20.0);
    }
  } else if (db > off) {
    ++speech_frames_;
    quiet_run_ = 0;
    speech_end_ = (f + 1) * frame_len_;
  } else if (++quiet_run_ >= onset_frames) {
    in_speech_ = false;
    loud_run_ = 0;
  }

  if (!confirmed_ && speech_frames_ * ms >= cfg_.min_speech_ms) confirmed_ = true;
  if (confirmed_ && !in_speech_ && speech_end_ >= 0) {
    const double silent_ms = static_cast<double>((f + 1) * frame_len_ - speech_end_) * 1000.0 / cfg_.sample_rate;
    const bool short_of_expected =
        cfg_.expected_speech_ms > 0 && static_cast<double>(speech_frames_) * ms < cfg_.expected_speech_ms;
    const double limit = short_of_expected ? std::max(cfg_.trailing_silence_ms, cfg_.hesitation_ms) : cfg_.trailing_silence_ms;
    if (silent_ms >= limit) {
      ended_ = true;
      event = EndpointEvent::speech_end;
    }
  }
  return event;
}

}  // namespace echo
