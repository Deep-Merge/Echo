// Tells a device that was lost from one that is only being moved.
//
// When the Windows default output changes, the audio library stops the stream
// itself, reopens it on the new default and starts it again, and it may do
// so once per role Windows announces (console, multimedia, communications).
// Each of those stops looks exactly like a device going away. Reporting them
// as lost made the app reopen the device while the library was still moving
// it, and the two waited on each other: the app froze.
//
// So a stop nobody asked for is only reported once the device has stayed
// stopped for a grace period; a restart or a reroute within it cancels it.
// Lock-free: the audio library's threads mark, the event poller checks.
#pragma once

#include <atomic>
#include <cstdint>

namespace echo {

class DeviceWatch {
 public:
  // The device stopped without being asked to, at [now_ms].
  void stopped(int64_t now_ms) {
    int64_t none = 0;
    since_.compare_exchange_strong(none, now_ms <= 0 ? 1 : now_ms);
  }

  // It is running again (restarted, or moved to another device).
  void running() { since_.store(0); }

  // True once, when the device has been stopped for [grace_ms] and is still
  // not [is_running]: then it is gone.
  bool lost(int64_t now_ms, int64_t grace_ms, bool is_running) {
    const int64_t since = since_.load();
    if (since == 0) return false;
    if (is_running) {
      since_.store(0);
      return false;
    }
    if (now_ms - since < grace_ms) return false;
    int64_t expected = since;
    return since_.compare_exchange_strong(expected, 0);
  }

  // A device change at [now_ms] worth telling the app about: the first of a
  // burst (one switch can reroute up to three times in a row).
  bool changed(int64_t now_ms, int64_t quiet_ms) {
    const int64_t last = last_change_.exchange(now_ms);
    return last == 0 || now_ms - last >= quiet_ms;
  }

 private:
  std::atomic<int64_t> since_{0};
  std::atomic<int64_t> last_change_{0};
};

}  // namespace echo
