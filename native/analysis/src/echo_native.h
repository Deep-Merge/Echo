// Echo native engine: C ABI consumed by Dart FFI.
//
// Time base: every *_us value is microseconds on the slot's own timeline,
// measured from the slot's first sample. The playback clock is derived from
// frames handed to the audio device (single source of time, spec §05).
//
// Slots: 0 = reference, 1 = learner take. All functions return >= 0 on
// success and < 0 on failure unless documented otherwise; echo_last_error()
// describes the most recent failure on the calling thread.
//
// Threading: functions may be called from any thread. Position, level and
// event polling never block on audio work.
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

// ---------------------------------------------------------------- Devices --
#define ECHO_DEVICE_OUTPUT 0
#define ECHO_DEVICE_INPUT 1

// Re-enumerates devices. Returns the number of devices of `kind` afterwards.
ECHO_API int32_t echo_devices_refresh(int32_t kind);
ECHO_API int32_t echo_device_count(int32_t kind);
// Copy UTF-8, NUL-terminated. Return the full length (may exceed cap - 1).
ECHO_API int32_t echo_device_name(int32_t kind, int32_t index, char* buf, int32_t cap);
ECHO_API int32_t echo_device_id(int32_t kind, int32_t index, char* buf, int32_t cap);
ECHO_API int32_t echo_device_is_default(int32_t kind, int32_t index);
// Selects a device by id; NULL or "" follows the Windows default. When the id
// is not found the default is used and -1 is returned with a message.
ECHO_API int32_t echo_set_device(int32_t kind, const char* id);
// Name of the device in use (follows reroutes to a new default).
ECHO_API int32_t echo_current_device_name(int32_t kind, char* buf, int32_t cap);

// ----------------------------------------------------------------- Events --
#define ECHO_EVENT_PLAYBACK_FINISHED 1  // plan finished and drained
#define ECHO_EVENT_SPEECH_START 2       // value = us into the take
#define ECHO_EVENT_SPEECH_END 3         // value = us into the take
#define ECHO_EVENT_CAPTURE_AUTO_STOPPED 4  // end of speech stopped the recording
#define ECHO_EVENT_CAPTURE_LIMIT 5      // 120 s reached; recording stopped
#define ECHO_EVENT_DEVICE_LOST 6        // a = kind; playback/recording stopped
#define ECHO_EVENT_DEVICE_CHANGED 7     // a = kind; rerouted to a new default

typedef struct {
  int32_t type;
  int32_t a;
  int64_t value;
} EchoEvent;

// Returns 1 and fills `out` when an event was pending, 0 otherwise.
ECHO_API int32_t echo_poll_event(EchoEvent* out);

// ------------------------------------------------------------------ Media --
ECHO_API int32_t echo_load_file(int32_t slot, const char* utf8_path);

// Progress of a load (kind 0) or analysis (kind 1) running on another
// thread, in per mille. -1 when none is running, -2 when running but the
// total is unknown. Lock-free: safe to poll every frame.
ECHO_API int32_t echo_slot_progress(int32_t slot, int32_t kind);
ECHO_API int32_t echo_save_wav(int32_t slot, const char* utf8_path);
ECHO_API int64_t echo_slot_duration_us(int32_t slot);

// ---------------------------------------------------------------- Capture --
// Opening the input arms the microphone: level meter, noise floor and a
// 300 ms pre-roll so recordings keep their first consonant.
ECHO_API int32_t echo_input_open(void);
ECHO_API void echo_input_close(void);
ECHO_API int32_t echo_input_is_open(void);
ECHO_API float echo_input_level_db(void);        // ~50 ms RMS, dBFS
ECHO_API float echo_input_noise_floor_db(void);  // tracked while not recording

#define ECHO_CAPTURE_AUTO_STOP 1      // stop after speech + trailing silence
#define ECHO_CAPTURE_KEEP_PLAYBACK 2  // do not stop playback when recording starts

// Opens the input if needed. trailing_silence_us <= 0 uses 700 ms.
ECHO_API int32_t echo_capture_start_ex(int32_t slot, int32_t flags, int64_t trailing_silence_us);
ECHO_API int32_t echo_capture_start(int32_t slot);  // = _ex(slot, 0, 0)
// As _ex. expected_speech_us > 0: until that much speech is heard, a pause
// ends the take only after 2.5 s (someone reading a long sentence pauses).
ECHO_API int32_t echo_capture_start_ex2(int32_t slot, int32_t flags, int64_t trailing_silence_us,
                                        int64_t expected_speech_us);
// Finishes the take into its slot (also after an auto stop or the limit).
ECHO_API int32_t echo_capture_stop(void);
ECHO_API int32_t echo_is_capturing(void);        // 1 while samples are appended
ECHO_API float echo_capture_peak(void);          // 0..1 peak since last call
ECHO_API int64_t echo_capture_elapsed_us(void);
ECHO_API int64_t echo_capture_preroll_us(void);  // pre-roll included in the current/last take

// --------------------------------------------------------------- Playback --
typedef struct {
  int32_t slot;
  float gain;
  int64_t start_us;
  int64_t end_us;  // <= 0: to the end of the slot
} EchoPlayItem;

// Plays items in order; `repeats` passes (<= 0 = until stopped) with
// `gap_us` of silence after each item except the very last.
ECHO_API int32_t echo_play_plan(const EchoPlayItem* items, int32_t count, int32_t repeats, int64_t gap_us);
ECHO_API int32_t echo_play(int32_t slot, int64_t start_us, int64_t end_us);
ECHO_API void echo_stop(void);
ECHO_API int32_t echo_is_playing(void);
ECHO_API int32_t echo_playing_slot(void);
// 0.5 .. 1.25, pitch preserved. Applies immediately, also during playback.
ECHO_API int32_t echo_set_speed(double speed);
ECHO_API double echo_speed(void);
ECHO_API void echo_set_slot_gain(int32_t slot, float gain);

#define ECHO_PLAY_IDLE 0
#define ECHO_PLAY_ITEM 1
#define ECHO_PLAY_GAP 2
#define ECHO_PLAY_DRAINING 3

typedef struct {
  int32_t state;
  int32_t item;
  int32_t repeat;
  int32_t slot;
  int64_t position_us;  // audible position on the slot timeline; -1 when idle
} EchoPlayPosition;

ECHO_API int32_t echo_play_position(EchoPlayPosition* out);
// Audible position of the playing item; -1 when idle.
ECHO_API int64_t echo_play_position_us(void);
ECHO_API int64_t echo_output_latency_us(void);
// Overrides the estimated output latency (e.g. from calibration); < 0 restores the estimate.
ECHO_API void echo_set_output_latency_us(int64_t us);

// --------------------------------------------------------------- Analysis --
// 16 kHz mono analysis stream decimated from the 48 kHz slot. Returns frame
// count. Pitch and prosody are cached until the slot changes.
ECHO_API int32_t echo_analyze(int32_t slot);
ECHO_API int64_t echo_pitch_hop_us(int32_t slot);
ECHO_API float echo_pitch_median_hz(int32_t slot);
ECHO_API float echo_pitch_voiced_fraction(int32_t slot);
// Copies up to max_frames values into each non-null array. semitones are
// relative to the slot's own median (NaN = unvoiced). Returns frames copied.
ECHO_API int32_t echo_copy_pitch(int32_t slot, float* hz, float* confidence,
                                 float* semitones, int32_t max_frames);
ECHO_API int32_t echo_copy_intensity(int32_t slot, float* db, int32_t max_frames);

typedef struct {
  int64_t speech_start_us;  // -1 when no speech
  int64_t speech_end_us;
  float speech_level_db;
  float speaking_rate;      // syllable nuclei per second, pauses included
  float articulation_rate;  // pauses excluded
  float pitch_range_st;     // p90 - p10
  int32_t pauses;
  int32_t nuclei;
} EchoProsody;

typedef struct {
  int64_t time_us;
  int64_t start_us;
  int64_t end_us;
  float intensity_db;
  float pitch_st;      // NaN when unvoiced
  float excursion_st;
  float prominence;
  int32_t prominent;
} EchoNucleus;

ECHO_API int32_t echo_prosody(int32_t slot, EchoProsody* out);
ECHO_API int32_t echo_copy_pauses(int32_t slot, int64_t* start_us, int64_t* end_us, int32_t max);
ECHO_API int32_t echo_copy_nuclei(int32_t slot, EchoNucleus* out, int32_t max);

// Whole-file features without touching the playback slots (lesson import).
// Decodes `in_path` exactly like echo_load_file (48 kHz, decimated to 16 kHz),
// runs pitch and intensity, and writes `out_path`:
//   "ECHOFT01" | int32 frames | int32 0 | f64 hop_s | f32 median_hz
//   | f32 pitch_range_st | f32 speech_level_db | f32 0
//   | f32 hz[frames] | f32 confidence[frames] | f32 semitones[frames] (NaN unvoiced)
//   | f32 intensity_db[frames]                    (all little-endian)
// Returns frames (>= 0) or -1 with a message in err. Thread-safe; does not
// need echo_engine_init.
ECHO_API int32_t echo_analyze_file_to(const char* in_path, const char* out_path, char* err, int32_t err_cap);

// ---------------------------------------------------------------- Quality --
#define ECHO_QUALITY_CLIPPING 1
#define ECHO_QUALITY_TOO_QUIET 2
#define ECHO_QUALITY_NOISY 4
#define ECHO_QUALITY_NO_SPEECH 8
#define ECHO_QUALITY_DROPOUTS 16
#define ECHO_QUALITY_TRUNCATED 32
#define ECHO_QUALITY_INTERRUPTED 64

typedef struct {
  float peak_dbfs;
  float clip_fraction;
  float noise_floor_db;
  float speech_level_db;
  float snr_db;
  int32_t dropouts;
  int32_t flags;
} EchoQuality;

// Computed when a slot is loaded or recorded.
ECHO_API int32_t echo_slot_quality(int32_t slot, EchoQuality* out);

// ------------------------------------------------------ Latency calibration --
typedef struct {
  double round_trip_ms;        // < 0 when not measurable
  double output_latency_ms;    // round trip minus the input buffer estimate
  double spread_ms;
  int32_t detected;            // clicks found
  float confidence;            // 0..1
} EchoLoopback;

// Plays a click train on the selected output and records it on the selected
// input (~4 s, blocks the caller; run it off the UI thread). Playback and
// recording must be stopped.
ECHO_API int32_t echo_measure_round_trip(EchoLoopback* out);

#ifdef __cplusplus
}
#endif
