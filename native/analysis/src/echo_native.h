// Echo native engine: C ABI consumed by Dart FFI.
//
// Time base: every *_us value is microseconds on the slot's own timeline,
// measured from the slot's first sample. The playback clock is derived from
// frames handed to the audio device (single source of time, spec §05).
//
// Slots: 0 = reference, 1 = learner take. All functions return >= 0 on
// success and < 0 on failure unless documented otherwise; echo_last_error()
// describes the most recent failure.
#pragma once

#include <stdint.h>

#if defined(_WIN32)
#define ECHO_API __declspec(dllexport)
#else
#define ECHO_API __attribute__((visibility("default"))) __attribute__((used))
#endif

#ifdef __cplusplus
extern "C" {
#endif

#define ECHO_SLOT_REFERENCE 0
#define ECHO_SLOT_TAKE 1

ECHO_API int32_t echo_engine_init(void);
ECHO_API void echo_engine_shutdown(void);
ECHO_API int32_t echo_engine_sample_rate(void);
ECHO_API const char* echo_last_error(void);

// Media
ECHO_API int32_t echo_load_file(int32_t slot, const char* utf8_path);
ECHO_API int32_t echo_save_wav(int32_t slot, const char* utf8_path);
ECHO_API int64_t echo_slot_duration_us(int32_t slot);

// Capture (stops any playback first: one owner at a time)
ECHO_API int32_t echo_capture_start(int32_t slot);
ECHO_API int32_t echo_capture_stop(void);
ECHO_API int32_t echo_is_capturing(void);
ECHO_API float echo_capture_peak(void);      // 0..1 peak since last call
ECHO_API int64_t echo_capture_elapsed_us(void);

// Playback. end_us <= 0 plays to the end of the slot.
ECHO_API int32_t echo_play(int32_t slot, int64_t start_us, int64_t end_us);
ECHO_API void echo_stop(void);
ECHO_API int32_t echo_is_playing(void);
ECHO_API int32_t echo_playing_slot(void);
// Position of the sample currently audible, compensated by the estimated
// output latency. -1 when idle.
ECHO_API int64_t echo_play_position_us(void);
ECHO_API int64_t echo_output_latency_us(void);

// Analysis (16 kHz mono analysis stream decimated from the 48 kHz slot).
// Returns frame count. Results are cached until the slot changes.
ECHO_API int32_t echo_analyze(int32_t slot);
ECHO_API int64_t echo_pitch_hop_us(int32_t slot);
ECHO_API float echo_pitch_median_hz(int32_t slot);
ECHO_API float echo_pitch_voiced_fraction(int32_t slot);
// Copies up to max_frames values into each non-null array. semitones are
// relative to the slot's own median (NaN = unvoiced). Returns frames copied.
ECHO_API int32_t echo_copy_pitch(int32_t slot, float* hz, float* confidence,
                                 float* semitones, int32_t max_frames);

#ifdef __cplusplus
}
#endif
