/// Dart bindings for the Echo native engine (src/echo_native.h).
///
/// All times are microseconds on a slot's own timeline. The playback position
/// comes from frames handed to the audio device and is the single clock that
/// the UI should follow.
library;

import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// Which buffer a call addresses.
enum Slot {
  reference(0),
  take(1);

  const Slot(this.id);
  final int id;
}

/// Thrown when a native call fails; [message] comes from echo_last_error().
class EchoException implements Exception {
  EchoException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Frame-level pitch analysis of one slot.
class PitchTrack {
  PitchTrack({
    required this.hopUs,
    required this.hz,
    required this.confidence,
    required this.semitones,
    required this.medianHz,
    required this.voicedFraction,
  });

  /// Frame i is centered at i * hopUs.
  final int hopUs;

  /// Fundamental frequency per frame; 0 = unvoiced.
  final Float32List hz;
  final Float32List confidence;

  /// Speaker-relative pitch: 12 * log2(hz / medianHz). NaN = unvoiced.
  final Float32List semitones;
  final double medianHz;
  final double voicedFraction;

  int get length => hz.length;
}

final DynamicLibrary _lib = () {
  if (Platform.isWindows) return DynamicLibrary.open('echo_native.dll');
  if (Platform.isAndroid || Platform.isLinux) {
    return DynamicLibrary.open('libecho_native.so');
  }
  throw UnsupportedError('Echo supports Windows and Android.');
}();

final _init = _lib.lookupFunction<Int32 Function(), int Function()>('echo_engine_init');
final _shutdown = _lib.lookupFunction<Void Function(), void Function()>('echo_engine_shutdown');
final _lastError = _lib.lookupFunction<Pointer<Utf8> Function(), Pointer<Utf8> Function()>(
    'echo_last_error');
final _loadFile = _lib.lookupFunction<Int32 Function(Int32, Pointer<Utf8>),
    int Function(int, Pointer<Utf8>)>('echo_load_file');
final _saveWav = _lib.lookupFunction<Int32 Function(Int32, Pointer<Utf8>),
    int Function(int, Pointer<Utf8>)>('echo_save_wav');
final _durationUs =
    _lib.lookupFunction<Int64 Function(Int32), int Function(int)>('echo_slot_duration_us');
final _captureStart =
    _lib.lookupFunction<Int32 Function(Int32), int Function(int)>('echo_capture_start');
final _captureStop = _lib.lookupFunction<Int32 Function(), int Function()>('echo_capture_stop');
final _isCapturing = _lib.lookupFunction<Int32 Function(), int Function()>('echo_is_capturing');
final _capturePeak = _lib.lookupFunction<Float Function(), double Function()>('echo_capture_peak');
final _captureElapsed =
    _lib.lookupFunction<Int64 Function(), int Function()>('echo_capture_elapsed_us');
final _play = _lib.lookupFunction<Int32 Function(Int32, Int64, Int64), int Function(int, int, int)>(
    'echo_play');
final _stop = _lib.lookupFunction<Void Function(), void Function()>('echo_stop');
final _isPlaying = _lib.lookupFunction<Int32 Function(), int Function()>('echo_is_playing');
final _playingSlot = _lib.lookupFunction<Int32 Function(), int Function()>('echo_playing_slot');
final _positionUs = _lib.lookupFunction<Int64 Function(), int Function()>('echo_play_position_us');
final _latencyUs = _lib.lookupFunction<Int64 Function(), int Function()>('echo_output_latency_us');
final _analyze = _lib.lookupFunction<Int32 Function(Int32), int Function(int)>('echo_analyze');
final _hopUs = _lib.lookupFunction<Int64 Function(Int32), int Function(int)>('echo_pitch_hop_us');
final _medianHz =
    _lib.lookupFunction<Float Function(Int32), double Function(int)>('echo_pitch_median_hz');
final _voicedFraction = _lib.lookupFunction<Float Function(Int32), double Function(int)>(
    'echo_pitch_voiced_fraction');
final _copyPitch = _lib.lookupFunction<
    Int32 Function(Int32, Pointer<Float>, Pointer<Float>, Pointer<Float>, Int32),
    int Function(int, Pointer<Float>, Pointer<Float>, Pointer<Float>, int)>('echo_copy_pitch');

int _check(int result) {
  if (result < 0) throw EchoException(_lastError().toDartString());
  return result;
}

int _withPath(String path, int Function(Pointer<Utf8>) call) {
  final p = path.toNativeUtf8();
  try {
    return call(p);
  } finally {
    calloc.free(p);
  }
}

/// Process-wide audio engine. Native state is shared by every isolate.
class EchoEngine {
  EchoEngine._();
  static final EchoEngine instance = EchoEngine._();

  void init() => _check(_init());
  void shutdown() => _shutdown();

  void loadFile(Slot slot, String path) => _check(_withPath(path, (p) => _loadFile(slot.id, p)));
  void saveWav(Slot slot, String path) => _check(_withPath(path, (p) => _saveWav(slot.id, p)));
  int durationUs(Slot slot) => _durationUs(slot.id);

  void startCapture(Slot slot) => _check(_captureStart(slot.id));
  void stopCapture() => _check(_captureStop());
  bool get isCapturing => _isCapturing() != 0;

  /// Peak input level (0..1) since the previous call.
  double takeCapturePeak() => _capturePeak();
  int get captureElapsedUs => _captureElapsed();

  void play(Slot slot, {int startUs = 0, int endUs = 0}) => _check(_play(slot.id, startUs, endUs));
  void stop() => _stop();
  bool get isPlaying => _isPlaying() != 0;
  Slot? get playingSlot => switch (_playingSlot()) { 0 => Slot.reference, 1 => Slot.take, _ => null };

  /// Audible position, latency-compensated; null when idle.
  int? get positionUs {
    final p = _positionUs();
    return p < 0 ? null : p;
  }

  int get outputLatencyUs => _latencyUs();

  /// Runs pitch analysis off the UI isolate and returns the track.
  Future<PitchTrack> analyze(Slot slot) => Isolate.run(() => _analyzeSync(slot.id));
}

PitchTrack _analyzeSync(int slot) {
  final n = _check(_analyze(slot));
  final hz = calloc<Float>(n), conf = calloc<Float>(n), st = calloc<Float>(n);
  try {
    _check(_copyPitch(slot, hz, conf, st, n));
    return PitchTrack(
      hopUs: _hopUs(slot),
      hz: Float32List.fromList(hz.asTypedList(n)),
      confidence: Float32List.fromList(conf.asTypedList(n)),
      semitones: Float32List.fromList(st.asTypedList(n)),
      medianHz: _medianHz(slot),
      voicedFraction: _voicedFraction(slot),
    );
  } finally {
    calloc.free(hz);
    calloc.free(conf);
    calloc.free(st);
  }
}
