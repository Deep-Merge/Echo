// Echo playback sequencer: renders a play plan (items, repeats, gaps, speed)
// into an output buffer. Pure DSP with no device dependency, so the whole
// transport is testable offline; the audio callback only calls render().
//
// Clock model: every contiguous run of rendered frames is logged as a span
// (first output frame, item, repeat, source position, rate). The audible
// source position for any output frame is read back from that log, so loops,
// gaps and speed changes never make the cursor drift from what is heard.
#pragma once

#include <array>
#include <atomic>
#include <cstdint>
#include <memory>
#include <vector>

namespace echo {

struct PlayItem {
  int slot = 0;
  int64_t start = 0;  // source frames, inclusive
  int64_t end = 0;    // source frames, exclusive
  float gain = 1.0f;
};

struct PlayPlan {
  std::vector<PlayItem> items;
  int repeats = 1;          // passes over all items; <= 0 means until stopped
  int64_t gap_frames = 0;   // silence after each item except the very last
};

struct PcmView {
  const float* data = nullptr;
  int64_t size = 0;
};

enum class PlayState : int32_t { idle = 0, item = 1, gap = 2, draining = 3 };

struct PlayPosition {
  PlayState state = PlayState::idle;
  int32_t item = -1;
  int32_t repeat = -1;
  int32_t slot = -1;
  int64_t source_frame = -1;  // audible source frame (gap: end of the item)
};

class Stretcher;  // wraps Signalsmith Stretch; defined in player.cpp

class Player {
 public:
  explicit Player(int sample_rate);
  ~Player();
  Player(const Player&) = delete;
  Player& operator=(const Player&) = delete;

  // Not real-time safe (may allocate). Call only while render() cannot run.
  void start(const PlayPlan& plan, const std::array<PcmView, 2>& slots, double speed);
  void stop();

  // Real-time safe. Takes effect at the next render() call.
  void set_speed(double speed);
  double speed() const { return speed_target_.load(std::memory_order_relaxed); }
  void set_slot_gain(int slot, float gain);

  // Real-time safe. Always writes `frames` samples. Returns false once the
  // plan has finished and `drain_frames` of silence followed it.
  bool render(float* out, int frames, int64_t drain_frames);

  bool active() const { return state_.load(std::memory_order_acquire) != PlayState::idle; }
  // Total output frames rendered since construction (the device clock).
  int64_t output_frames() const { return out_total_.load(std::memory_order_acquire); }
  // What is audible at output frame `out_frame` (typically output_frames() - latency).
  PlayPosition position_at(int64_t out_frame) const;

  static constexpr double kMinSpeed = 0.5;
  static constexpr double kMaxSpeed = 1.25;

 private:
  struct Span {
    std::atomic<int64_t> out_start{0};
    std::atomic<int64_t> src_start{0};   // source frame * 1024 (fixed point)
    std::atomic<int32_t> item{-1};
    std::atomic<int32_t> repeat{-1};
    std::atomic<int32_t> slot{-1};
    std::atomic<int32_t> state{0};
    std::atomic<int32_t> rate_q{1024};   // rate * 1024
  };
  static constexpr int kSpans = 64;

  void log_span(PlayState st, double src);
  void begin_item(int index);
  bool advance_after_item();  // false when the plan is done
  float slot_gain(int slot) const;
  float sample_at(int64_t src) const;

  int sample_rate_;
  PlayPlan plan_;
  std::array<PcmView, 2> slots_{};
  std::array<std::atomic<float>, 2> slot_gain_{};
  std::unique_ptr<Stretcher> stretch_;
  std::vector<float> scratch_in_;
  std::vector<float> scratch_out_;

  std::atomic<PlayState> state_{PlayState::idle};
  std::atomic<double> speed_target_{1.0};
  std::atomic<int64_t> out_total_{0};

  // Render-thread state.
  int item_ = -1;
  int pending_item_ = 0;
  int repeat_ = 0;
  int64_t cursor_out_ = 0;  // output frame being rendered (for span logging)
  double src_out_ = 0;     // source frame of the next output sample
  double feed_pos_ = 0;    // next source frame to feed the stretcher
  double rate_ = 1.0;      // rate in effect
  bool stretching_ = false;
  int64_t gap_left_ = 0;
  int64_t drain_done_ = 0;

  std::array<Span, kSpans> spans_;
  std::atomic<uint32_t> span_count_{0};
  // First span of the current plan; earlier spans belong to previous plans.
  std::atomic<uint32_t> epoch_{0};
  std::atomic<int64_t> epoch_start_src_{0};
  std::atomic<int32_t> epoch_slot_{-1};
};

}  // namespace echo
