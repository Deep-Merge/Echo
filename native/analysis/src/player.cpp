#include "player.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <limits>

#if defined(_MSC_VER)
#pragma warning(push, 0)
#endif
#include "third_party/signalsmith-stretch/signalsmith-stretch.h"
#if defined(_MSC_VER)
#pragma warning(pop)
#endif

namespace echo {

class Stretcher {
 public:
  // Fixed seed: identical renders for identical input (deterministic tests).
  Stretcher() : s(20261217L) {}
  signalsmith::stretch::SignalsmithStretch<float> s;
};

namespace {
constexpr int kChunk = 2048;  // max output frames per stretch call
constexpr double kQ = 1024.0;  // fixed point for logged positions and rates
}  // namespace

Player::Player(int sample_rate) : sample_rate_(sample_rate), stretch_(std::make_unique<Stretcher>()) {
  stretch_->s.presetDefault(1, static_cast<float>(sample_rate));
  const int seek_max = static_cast<int>(stretch_->s.inputLatency() +
                                        kMaxSpeed * stretch_->s.outputLatency()) + 16;
  scratch_in_.assign(static_cast<size_t>(std::max(seek_max, static_cast<int>(kChunk * kMaxSpeed) + 16)), 0.0f);
  scratch_out_.assign(kChunk, 0.0f);
  for (auto& g : slot_gain_) g.store(1.0f);
}

Player::~Player() = default;

void Player::start(const PlayPlan& plan, const std::array<PcmView, 2>& slots, double speed) {
  plan_ = plan;
  slots_ = slots;
  for (auto& it : plan_.items) {
    const int64_t size = (it.slot >= 0 && it.slot < 2) ? slots_[it.slot].size : 0;
    it.start = std::clamp<int64_t>(it.start, 0, size);
    it.end = std::clamp<int64_t>(it.end <= 0 ? size : it.end, it.start, size);
  }
  plan_.items.erase(std::remove_if(plan_.items.begin(), plan_.items.end(),
                                   [](const PlayItem& i) { return i.end <= i.start; }),
                    plan_.items.end());
  set_speed(speed);
  stretching_ = false;
  rate_ = 1.0;
  repeat_ = 0;
  item_ = -1;
  cursor_out_ = out_total_.load(std::memory_order_relaxed);
  if (plan_.items.empty()) {
    state_.store(PlayState::idle, std::memory_order_release);
    log_span(PlayState::idle, 0);
    return;
  }
  epoch_start_src_.store(plan_.items[0].start, std::memory_order_relaxed);
  epoch_slot_.store(plan_.items[0].slot, std::memory_order_relaxed);
  epoch_.store(span_count_.load(std::memory_order_relaxed), std::memory_order_release);
  begin_item(0);
}

void Player::stop() {
  item_ = -1;
  // A stop is immediate: the cursor disappears even while buffered audio drains.
  cursor_out_ = std::numeric_limits<int64_t>::min();
  state_.store(PlayState::idle, std::memory_order_release);
  epoch_.store(span_count_.load(std::memory_order_relaxed), std::memory_order_release);
  log_span(PlayState::idle, 0);
}

void Player::set_speed(double speed) {
  speed_target_.store(std::clamp(speed, kMinSpeed, kMaxSpeed), std::memory_order_relaxed);
}

void Player::set_slot_gain(int slot, float gain) {
  if (slot >= 0 && slot < 2) slot_gain_[slot].store(std::clamp(gain, 0.0f, 4.0f), std::memory_order_relaxed);
}

float Player::slot_gain(int slot) const {
  return (slot >= 0 && slot < 2) ? slot_gain_[slot].load(std::memory_order_relaxed) : 0.0f;
}

float Player::sample_at(int64_t src) const {
  const PlayItem& it = plan_.items[item_];
  if (src < it.start || src >= it.end) return 0.0f;
  return slots_[it.slot].data[src];
}

void Player::log_span(PlayState st, double src) {
  const uint32_t n = span_count_.load(std::memory_order_relaxed);
  Span& s = spans_[n % kSpans];
  s.out_start.store(cursor_out_, std::memory_order_relaxed);
  s.src_start.store(static_cast<int64_t>(std::llround(src * kQ)), std::memory_order_relaxed);
  s.item.store(st == PlayState::idle || st == PlayState::draining ? -1 : item_, std::memory_order_relaxed);
  s.repeat.store(st == PlayState::idle || st == PlayState::draining ? -1 : repeat_, std::memory_order_relaxed);
  s.slot.store(item_ >= 0 && item_ < static_cast<int>(plan_.items.size()) ? plan_.items[item_].slot : -1,
               std::memory_order_relaxed);
  s.state.store(static_cast<int32_t>(st), std::memory_order_relaxed);
  s.rate_q.store(static_cast<int32_t>(std::lround((st == PlayState::item ? rate_ : 0.0) * kQ)),
                 std::memory_order_relaxed);
  span_count_.store(n + 1, std::memory_order_release);
}

void Player::begin_item(int index) {
  item_ = index;
  src_out_ = static_cast<double>(plan_.items[index].start);
  stretching_ = false;  // a new item always starts from a clean stretcher seek
  rate_ = 1.0;
  state_.store(PlayState::item, std::memory_order_release);
  log_span(PlayState::item, src_out_);
}

bool Player::advance_after_item() {
  int next = item_ + 1;
  if (next >= static_cast<int>(plan_.items.size())) {
    next = 0;
    ++repeat_;
    if (plan_.repeats > 0 && repeat_ >= plan_.repeats) return false;
  }
  pending_item_ = next;
  return true;
}

bool Player::render(float* out, int frames, int64_t drain_frames) {
  const int64_t base = out_total_.load(std::memory_order_relaxed);
  int produced = 0;
  while (produced < frames) {
    cursor_out_ = base + produced;
    const int want = frames - produced;
    const PlayState st = state_.load(std::memory_order_acquire);

    if (st == PlayState::idle) {
      std::memset(out + produced, 0, sizeof(float) * want);
      produced = frames;
      break;
    }
    if (st == PlayState::draining) {
      std::memset(out + produced, 0, sizeof(float) * want);
      produced = frames;
      if (base + frames >= drain_done_ + drain_frames) {
        cursor_out_ = base + frames;
        state_.store(PlayState::idle, std::memory_order_release);
        log_span(PlayState::idle, 0);
      }
      break;
    }
    if (st == PlayState::gap) {
      const int n = static_cast<int>(std::min<int64_t>(want, gap_left_));
      std::memset(out + produced, 0, sizeof(float) * n);
      produced += n;
      gap_left_ -= n;
      if (gap_left_ <= 0) {
        cursor_out_ = base + produced;
        begin_item(pending_item_);
      }
      continue;
    }

    // Playing an item.
    const PlayItem& it = plan_.items[item_];
    const float gain = it.gain * slot_gain(it.slot);
    const double target = speed_target_.load(std::memory_order_relaxed);
    if (std::fabs(target - 1.0) < 1e-6) {
      if (stretching_ || rate_ != 1.0) {
        stretching_ = false;
        rate_ = 1.0;
        src_out_ = std::round(src_out_);
        log_span(PlayState::item, src_out_);
      }
    } else if (!stretching_ || std::fabs(target - rate_) > 1e-6) {
      if (!stretching_) {
        // Pre-roll the stretcher so its next output sample is exactly src_out_.
        const int len = static_cast<int>(std::lround(stretch_->s.inputLatency() +
                                                     target * stretch_->s.outputLatency()));
        const int64_t p = static_cast<int64_t>(std::llround(src_out_));
        for (int i = 0; i < len; ++i) scratch_in_[i] = sample_at(p + i);
        float* in_ch[1] = {scratch_in_.data()};
        stretch_->s.outputSeek(in_ch, len);
        src_out_ = static_cast<double>(p);
        feed_pos_ = static_cast<double>(p + len);
        stretching_ = true;
      }
      rate_ = target;
      log_span(PlayState::item, src_out_);
    }

    const double remaining = static_cast<double>(it.end) - src_out_;
    int n = 0;
    if (!stretching_) {
      n = static_cast<int>(std::min<double>(want, std::ceil(remaining)));
      const int64_t s0 = static_cast<int64_t>(src_out_);
      for (int i = 0; i < n; ++i) out[produced + i] = sample_at(s0 + i) * gain;
      src_out_ += n;
    } else {
      n = static_cast<int>(std::min<double>({static_cast<double>(want), static_cast<double>(kChunk),
                                             std::ceil(remaining / rate_)}));
      const double new_feed = feed_pos_ + n * rate_;
      const int64_t f0 = static_cast<int64_t>(std::floor(feed_pos_));
      const int n_in = static_cast<int>(static_cast<int64_t>(std::floor(new_feed)) - f0);
      for (int i = 0; i < n_in; ++i) scratch_in_[i] = sample_at(f0 + i);
      float* in_ch[1] = {scratch_in_.data()};
      float* out_ch[1] = {scratch_out_.data()};
      stretch_->s.process(in_ch, n_in, out_ch, n);
      for (int i = 0; i < n; ++i) out[produced + i] = scratch_out_[i] * gain;
      feed_pos_ = new_feed;
      src_out_ += n * rate_;
    }
    produced += n;

    if (src_out_ >= static_cast<double>(it.end) - 0.5) {
      cursor_out_ = base + produced;
      if (!advance_after_item()) {
        drain_done_ = cursor_out_;
        state_.store(PlayState::draining, std::memory_order_release);
        log_span(PlayState::draining, static_cast<double>(it.end));
      } else if (plan_.gap_frames > 0) {
        gap_left_ = plan_.gap_frames;
        state_.store(PlayState::gap, std::memory_order_release);
        log_span(PlayState::gap, static_cast<double>(it.end));
      } else {
        begin_item(pending_item_);
      }
    }
  }
  out_total_.store(base + frames, std::memory_order_release);
  return state_.load(std::memory_order_acquire) != PlayState::idle;
}

PlayPosition Player::position_at(int64_t out_frame) const {
  PlayPosition pos;
  const uint32_t count = span_count_.load(std::memory_order_acquire);
  const uint32_t epoch = epoch_.load(std::memory_order_relaxed);
  if (count == 0) return pos;
  const uint32_t oldest = count > static_cast<uint32_t>(kSpans - 2) ? count - (kSpans - 2) : 0;
  for (uint32_t i = count; i-- > std::max(oldest, epoch);) {
    const Span& s = spans_[i % kSpans];
    const int64_t o = s.out_start.load(std::memory_order_relaxed);
    if (o > out_frame) {
      if (i == epoch) {
        // The plan has started but its first frame is not audible yet.
        pos.state = PlayState::item;
        pos.item = 0;
        pos.repeat = 0;
        pos.slot = epoch_slot_.load(std::memory_order_relaxed);
        pos.source_frame = epoch_start_src_.load(std::memory_order_relaxed);
        return pos;
      }
      continue;
    }
    pos.state = static_cast<PlayState>(s.state.load(std::memory_order_relaxed));
    if (pos.state == PlayState::idle || pos.state == PlayState::draining) {
      pos.state = pos.state == PlayState::draining ? PlayState::draining : PlayState::idle;
      return pos;
    }
    pos.item = s.item.load(std::memory_order_relaxed);
    pos.repeat = s.repeat.load(std::memory_order_relaxed);
    pos.slot = s.slot.load(std::memory_order_relaxed);
    const double src = s.src_start.load(std::memory_order_relaxed) / kQ;
    const double rate = s.rate_q.load(std::memory_order_relaxed) / kQ;
    pos.source_frame = static_cast<int64_t>(src + static_cast<double>(out_frame - o) * rate);
    return pos;
  }
  return pos;
}

}  // namespace echo
