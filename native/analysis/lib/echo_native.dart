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

  static Slot? fromId(int id) => switch (id) { 0 => reference, 1 => take, _ => null };
}

enum DeviceKind {
  output(0),
  input(1);

  const DeviceKind(this.id);
  final int id;
}

/// Thrown when a native call fails; [message] comes from echo_last_error().
class EchoException implements Exception {
  EchoException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AudioDevice {
  const AudioDevice({required this.id, required this.name, required this.isDefault});
  final String id;
  final String name;
  final bool isDefault;

  @override
  bool operator ==(Object other) => other is AudioDevice && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

enum EngineEventType {
  playbackFinished(1),
  speechStart(2),
  speechEnd(3),
  captureAutoStopped(4),
  captureLimit(5),
  deviceLost(6),
  deviceChanged(7);

  const EngineEventType(this.code);
  final int code;
}

class EngineEvent {
  const EngineEvent(this.type, {this.kind, this.valueUs = 0});
  final EngineEventType type;

  /// Device kind for device events.
  final DeviceKind? kind;

  /// Time into the take for speech and capture events.
  final int valueUs;

  @override
  String toString() => 'EngineEvent(${type.name}, ${kind?.name}, $valueUs us)';
}

/// One entry of a play plan.
class PlayItem {
  const PlayItem(this.slot, {this.startUs = 0, this.endUs = 0, this.gain = 1.0});
  final Slot slot;
  final int startUs;

  /// <= 0 plays to the end of the slot.
  final int endUs;
  final double gain;
}

enum PlayState { idle, item, gap, draining }

class PlayPosition {
  const PlayPosition(this.state, {this.item = -1, this.repeat = -1, this.slot, this.positionUs});
  static const idle = PlayPosition(PlayState.idle);

  final PlayState state;
  final int item;
  final int repeat;
  final Slot? slot;

  /// Audible position on [slot]'s timeline; null when idle or draining.
  final int? positionUs;

  bool get isActive => state != PlayState.idle;
}

enum QualityFlag {
  clipping(1, 'Clipping'),
  tooQuiet(2, 'Too quiet'),
  noisy(4, 'Noisy room'),
  noSpeech(8, 'No speech heard'),
  dropouts(16, 'Audio dropouts'),
  truncated(32, 'Hit the 2-minute limit'),
  interrupted(64, 'Microphone disconnected');

  const QualityFlag(this.bit, this.label);
  final int bit;
  final String label;
}

class QualityReport {
  const QualityReport({
    required this.peakDbfs,
    required this.clipFraction,
    required this.noiseFloorDb,
    required this.speechLevelDb,
    required this.snrDb,
    required this.dropouts,
    required this.flags,
  });
  final double peakDbfs;
  final double clipFraction;
  final double noiseFloorDb;
  final double speechLevelDb;
  final double snrDb;
  final int dropouts;
  final Set<QualityFlag> flags;

  bool get passes => flags.isEmpty;
}

class Pause {
  const Pause(this.startUs, this.endUs);
  final int startUs;
  final int endUs;
  int get durationUs => endUs - startUs;
}

/// A syllable nucleus with its prominence evidence.
class Nucleus {
  const Nucleus({
    required this.timeUs,
    required this.startUs,
    required this.endUs,
    required this.intensityDb,
    required this.pitchSt,
    required this.excursionSt,
    required this.prominence,
    required this.prominent,
  });
  final int timeUs;
  final int startUs;
  final int endUs;
  final double intensityDb;

  /// Speaker-relative semitones; NaN when unvoiced.
  final double pitchSt;
  final double excursionSt;
  final double prominence;
  final bool prominent;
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

/// Pitch plus prosody features of one slot (spec §5.2).
class SlotAnalysis {
  SlotAnalysis({
    required this.pitch,
    required this.intensityDb,
    required this.speechStartUs,
    required this.speechEndUs,
    required this.speechLevelDb,
    required this.speakingRate,
    required this.articulationRate,
    required this.pitchRangeSt,
    required this.pauses,
    required this.nuclei,
  });
  final PitchTrack pitch;

  /// Per pitch frame, dBFS.
  final Float32List intensityDb;
  final int? speechStartUs;
  final int? speechEndUs;
  final double speechLevelDb;
  final double speakingRate;
  final double articulationRate;
  final double pitchRangeSt;
  final List<Pause> pauses;
  final List<Nucleus> nuclei;
}

class LoopbackResult {
  const LoopbackResult({
    required this.roundTripMs,
    required this.outputLatencyMs,
    required this.spreadMs,
    required this.detected,
    required this.confidence,
  });
  final double roundTripMs;
  final double outputLatencyMs;
  final double spreadMs;
  final int detected;
  final double confidence;
}

// ------------------------------------------------------------ native types --

final class _Event extends Struct {
  @Int32()
  external int type;
  @Int32()
  external int a;
  @Int64()
  external int value;
}

final class _PlayItem extends Struct {
  @Int32()
  external int slot;
  @Float()
  external double gain;
  @Int64()
  external int startUs;
  @Int64()
  external int endUs;
}

final class _PlayPosition extends Struct {
  @Int32()
  external int state;
  @Int32()
  external int item;
  @Int32()
  external int repeat;
  @Int32()
  external int slot;
  @Int64()
  external int positionUs;
}

final class _Quality extends Struct {
  @Float()
  external double peakDbfs;
  @Float()
  external double clipFraction;
  @Float()
  external double noiseFloorDb;
  @Float()
  external double speechLevelDb;
  @Float()
  external double snrDb;
  @Int32()
  external int dropouts;
  @Int32()
  external int flags;
}

final class _Prosody extends Struct {
  @Int64()
  external int speechStartUs;
  @Int64()
  external int speechEndUs;
  @Float()
  external double speechLevelDb;
  @Float()
  external double speakingRate;
  @Float()
  external double articulationRate;
  @Float()
  external double pitchRangeSt;
  @Int32()
  external int pauses;
  @Int32()
  external int nuclei;
}

final class _Nucleus extends Struct {
  @Int64()
  external int timeUs;
  @Int64()
  external int startUs;
  @Int64()
  external int endUs;
  @Float()
  external double intensityDb;
  @Float()
  external double pitchSt;
  @Float()
  external double excursionSt;
  @Float()
  external double prominence;
  @Int32()
  external int prominent;
}

final class _Loopback extends Struct {
  @Double()
  external double roundTripMs;
  @Double()
  external double outputLatencyMs;
  @Double()
  external double spreadMs;
  @Int32()
  external int detected;
  @Float()
  external double confidence;
}

final DynamicLibrary _lib = () {
  if (Platform.isWindows) return DynamicLibrary.open('echo_native.dll');
  if (Platform.isAndroid || Platform.isLinux) return DynamicLibrary.open('libecho_native.so');
  throw UnsupportedError('Echo supports Windows and Android.');
}();

typedef _I32 = Int32 Function();
typedef _DI32 = int Function();

final _init = _lib.lookupFunction<_I32, _DI32>('echo_engine_init');
final _shutdown = _lib.lookupFunction<Void Function(), void Function()>('echo_engine_shutdown');
final _lastError = _lib.lookupFunction<Pointer<Utf8> Function(), Pointer<Utf8> Function()>('echo_last_error');

final _devicesRefresh = _lib.lookupFunction<Int32 Function(Int32), int Function(int)>('echo_devices_refresh');
typedef _StrAt = Int32 Function(Int32, Int32, Pointer<Utf8>, Int32);
typedef _DStrAt = int Function(int, int, Pointer<Utf8>, int);
final _deviceName = _lib.lookupFunction<_StrAt, _DStrAt>('echo_device_name');
final _deviceId = _lib.lookupFunction<_StrAt, _DStrAt>('echo_device_id');
final _deviceIsDefault = _lib.lookupFunction<Int32 Function(Int32, Int32), int Function(int, int)>('echo_device_is_default');
final _setDevice = _lib.lookupFunction<Int32 Function(Int32, Pointer<Utf8>), int Function(int, Pointer<Utf8>)>('echo_set_device');
final _currentDeviceName = _lib.lookupFunction<Int32 Function(Int32, Pointer<Utf8>, Int32),
    int Function(int, Pointer<Utf8>, int)>('echo_current_device_name');
final _pollEvent = _lib.lookupFunction<Int32 Function(Pointer<_Event>), int Function(Pointer<_Event>)>('echo_poll_event');

final _analyzeFileTo = _lib.lookupFunction<Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Int32),
    int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, int)>('echo_analyze_file_to');
final _loadFile = _lib.lookupFunction<Int32 Function(Int32, Pointer<Utf8>), int Function(int, Pointer<Utf8>)>('echo_load_file');
final _saveWav = _lib.lookupFunction<Int32 Function(Int32, Pointer<Utf8>), int Function(int, Pointer<Utf8>)>('echo_save_wav');
final _durationUs = _lib.lookupFunction<Int64 Function(Int32), int Function(int)>('echo_slot_duration_us');
final _slotProgress = _lib.lookupFunction<Int32 Function(Int32, Int32), int Function(int, int)>('echo_slot_progress');

final _inputOpen = _lib.lookupFunction<_I32, _DI32>('echo_input_open');
final _inputClose = _lib.lookupFunction<Void Function(), void Function()>('echo_input_close');
final _inputIsOpen = _lib.lookupFunction<_I32, _DI32>('echo_input_is_open');
final _inputLevelDb = _lib.lookupFunction<Float Function(), double Function()>('echo_input_level_db');
final _inputNoiseFloorDb = _lib.lookupFunction<Float Function(), double Function()>('echo_input_noise_floor_db');
final _captureStartEx = _lib.lookupFunction<Int32 Function(Int32, Int32, Int64, Int64), int Function(int, int, int, int)>(
    'echo_capture_start_ex2');
final _captureStop = _lib.lookupFunction<_I32, _DI32>('echo_capture_stop');
final _isCapturing = _lib.lookupFunction<_I32, _DI32>('echo_is_capturing');
final _capturePeak = _lib.lookupFunction<Float Function(), double Function()>('echo_capture_peak');
final _captureElapsed = _lib.lookupFunction<Int64 Function(), int Function()>('echo_capture_elapsed_us');
final _capturePreroll = _lib.lookupFunction<Int64 Function(), int Function()>('echo_capture_preroll_us');

final _playPlan = _lib.lookupFunction<Int32 Function(Pointer<_PlayItem>, Int32, Int32, Int64),
    int Function(Pointer<_PlayItem>, int, int, int)>('echo_play_plan');
final _stop = _lib.lookupFunction<Void Function(), void Function()>('echo_stop');
final _isPlaying = _lib.lookupFunction<_I32, _DI32>('echo_is_playing');
final _setSpeed = _lib.lookupFunction<Int32 Function(Double), int Function(double)>('echo_set_speed');
final _speed = _lib.lookupFunction<Double Function(), double Function()>('echo_speed');
final _setSlotGain = _lib.lookupFunction<Void Function(Int32, Float), void Function(int, double)>('echo_set_slot_gain');
final _playPosition = _lib.lookupFunction<Int32 Function(Pointer<_PlayPosition>), int Function(Pointer<_PlayPosition>)>('echo_play_position');
final _latencyUs = _lib.lookupFunction<Int64 Function(), int Function()>('echo_output_latency_us');
final _setLatencyUs = _lib.lookupFunction<Void Function(Int64), void Function(int)>('echo_set_output_latency_us');

final _analyze = _lib.lookupFunction<Int32 Function(Int32), int Function(int)>('echo_analyze');
final _hopUs = _lib.lookupFunction<Int64 Function(Int32), int Function(int)>('echo_pitch_hop_us');
final _medianHz = _lib.lookupFunction<Float Function(Int32), double Function(int)>('echo_pitch_median_hz');
final _voicedFraction = _lib.lookupFunction<Float Function(Int32), double Function(int)>('echo_pitch_voiced_fraction');
final _copyPitch = _lib.lookupFunction<Int32 Function(Int32, Pointer<Float>, Pointer<Float>, Pointer<Float>, Int32),
    int Function(int, Pointer<Float>, Pointer<Float>, Pointer<Float>, int)>('echo_copy_pitch');
final _copyIntensity = _lib.lookupFunction<Int32 Function(Int32, Pointer<Float>, Int32),
    int Function(int, Pointer<Float>, int)>('echo_copy_intensity');
final _prosody = _lib.lookupFunction<Int32 Function(Int32, Pointer<_Prosody>), int Function(int, Pointer<_Prosody>)>('echo_prosody');
final _copyPauses = _lib.lookupFunction<Int32 Function(Int32, Pointer<Int64>, Pointer<Int64>, Int32),
    int Function(int, Pointer<Int64>, Pointer<Int64>, int)>('echo_copy_pauses');
final _copyNuclei = _lib.lookupFunction<Int32 Function(Int32, Pointer<_Nucleus>, Int32),
    int Function(int, Pointer<_Nucleus>, int)>('echo_copy_nuclei');
final _slotQuality = _lib.lookupFunction<Int32 Function(Int32, Pointer<_Quality>), int Function(int, Pointer<_Quality>)>('echo_slot_quality');
final _measureRoundTrip = _lib.lookupFunction<Int32 Function(Pointer<_Loopback>), int Function(Pointer<_Loopback>)>('echo_measure_round_trip');

int _check(int result) {
  if (result < 0) throw EchoException(_lastError().toDartString());
  return result;
}

int _withString(String? s, int Function(Pointer<Utf8>) call) {
  final p = s == null ? nullptr.cast<Utf8>() : s.toNativeUtf8();
  try {
    return call(p);
  } finally {
    if (p != nullptr) calloc.free(p);
  }
}

String _readString(int Function(Pointer<Utf8>, int) call) {
  const cap = 1024;
  final buf = calloc<Uint8>(cap).cast<Utf8>();
  try {
    _check(call(buf, cap));
    return buf.toDartString();
  } finally {
    calloc.free(buf);
  }
}

// Reused for calls made every frame.
final Pointer<_PlayPosition> _posBuf = calloc<_PlayPosition>();
final Pointer<_Event> _eventBuf = calloc<_Event>();

/// Process-wide audio engine. Native state is shared by every isolate.
class EchoEngine {
  EchoEngine._();
  static final EchoEngine instance = EchoEngine._();

  static const minSpeed = 0.5;
  static const maxSpeed = 1.25;

  void init() => _check(_init());
  void shutdown() => _shutdown();

  // ---------------------------------------------------------------- devices

  /// Re-enumerates and returns the devices of [kind].
  List<AudioDevice> devices(DeviceKind kind) {
    final n = _check(_devicesRefresh(kind.id));
    return [
      for (var i = 0; i < n; i++)
        AudioDevice(
          id: _readString((b, c) => _deviceId(kind.id, i, b, c)),
          name: _readString((b, c) => _deviceName(kind.id, i, b, c)),
          isDefault: _deviceIsDefault(kind.id, i) != 0,
        ),
    ];
  }

  /// Selects a device by id; null follows the Windows default. Throws when
  /// the device is missing (the default is then in use).
  void setDevice(DeviceKind kind, String? id) => _check(_withString(id, (p) => _setDevice(kind.id, p)));

  String currentDeviceName(DeviceKind kind) => _readString((b, c) => _currentDeviceName(kind.id, b, c));

  /// Drains pending engine events.
  List<EngineEvent> pollEvents() {
    final out = <EngineEvent>[];
    while (_pollEvent(_eventBuf) == 1) {
      final e = _eventBuf.ref;
      final type = EngineEventType.values.where((t) => t.code == e.type).firstOrNull;
      if (type == null) continue;
      final isDevice = type == EngineEventType.deviceLost || type == EngineEventType.deviceChanged;
      out.add(EngineEvent(type, kind: isDevice ? DeviceKind.values[e.a.clamp(0, 1)] : null, valueUs: e.value));
    }
    return out;
  }

  // ------------------------------------------------------------------ media

  void loadFile(Slot slot, String path) => _check(_withString(path, (p) => _loadFile(slot.id, p)));

  /// Like [loadFile], but decodes on a background isolate: a long file takes
  /// seconds, which would freeze the window. Playback and polling stay live.
  Future<void> loadFileAsync(Slot slot, String path) {
    final id = slot.id;
    return Isolate.run(() {
      _check(_withString(path, (p) => _loadFile(id, p)));
    });
  }
  void saveWav(Slot slot, String path) => _check(_withString(path, (p) => _saveWav(slot.id, p)));
  int durationUs(Slot slot) => _durationUs(slot.id);

  /// How far a [loadFileAsync] of [slot] has got: null when none is running,
  /// -1 when running with an unknown length, else 0..1. Safe to poll often.
  double? loadProgress(Slot slot) => _progress(_slotProgress(slot.id, 0));

  /// Like [loadProgress], for [analyzeFull] / [analyze].
  double? analysisProgress(Slot slot) => _progress(_slotProgress(slot.id, 1));

  static double? _progress(int v) => v == -1 ? null : (v < 0 ? -1 : v / 1000);

  // ---------------------------------------------------------------- capture

  /// Arms the microphone: live meter, room noise and pre-roll.
  void openInput() => _check(_inputOpen());
  void closeInput() => _inputClose();
  bool get isInputOpen => _inputIsOpen() != 0;
  double get inputLevelDb => _inputLevelDb();
  double get inputNoiseFloorDb => _inputNoiseFloorDb();

  /// [expectedSpeechUs]: speech the take should hold; until it is heard, a
  /// pause ends an auto-stopped take only after 2.5 s.
  void startCapture(Slot slot,
          {bool autoStop = false, bool keepPlayback = false, int trailingSilenceUs = 0, int expectedSpeechUs = 0}) =>
      _check(_captureStartEx(slot.id, (autoStop ? 1 : 0) | (keepPlayback ? 2 : 0), trailingSilenceUs, expectedSpeechUs));
  void stopCapture() => _check(_captureStop());
  bool get isCapturing => _isCapturing() != 0;

  /// Peak input level (0..1) since the previous call.
  double takeCapturePeak() => _capturePeak();
  int get captureElapsedUs => _captureElapsed();
  int get capturePrerollUs => _capturePreroll();

  // --------------------------------------------------------------- playback

  void playPlan(List<PlayItem> items, {int repeats = 1, int gapUs = 0}) {
    final p = calloc<_PlayItem>(items.length);
    try {
      for (var i = 0; i < items.length; i++) {
        p[i]
          ..slot = items[i].slot.id
          ..gain = items[i].gain
          ..startUs = items[i].startUs
          ..endUs = items[i].endUs;
      }
      _check(_playPlan(p, items.length, repeats, gapUs));
    } finally {
      calloc.free(p);
    }
  }

  void play(Slot slot, {int startUs = 0, int endUs = 0}) =>
      playPlan([PlayItem(slot, startUs: startUs, endUs: endUs)]);

  /// Loops [startUs]..[endUs]; [repeats] <= 0 loops until stopped.
  void loop(Slot slot, int startUs, int endUs, {int repeats = 0, int gapUs = 0}) =>
      playPlan([PlayItem(slot, startUs: startUs, endUs: endUs)], repeats: repeats, gapUs: gapUs);

  void stop() => _stop();
  bool get isPlaying => _isPlaying() != 0;

  double get speed => _speed();
  set speed(double value) => _check(_setSpeed(value));
  void setSlotGain(Slot slot, double gain) => _setSlotGain(slot.id, gain);

  PlayPosition position() {
    _playPosition(_posBuf);
    final p = _posBuf.ref;
    final state = PlayState.values[p.state.clamp(0, 3)];
    if (state == PlayState.idle) return PlayPosition.idle;
    return PlayPosition(state,
        item: p.item, repeat: p.repeat, slot: Slot.fromId(p.slot), positionUs: p.positionUs < 0 ? null : p.positionUs);
  }

  /// Audible position of the playing item, latency-compensated; null when idle.
  int? get positionUs => position().positionUs;
  Slot? get playingSlot => isPlaying ? position().slot : null;

  int get outputLatencyUs => _latencyUs();

  /// Overrides the estimated output latency; null restores the estimate.
  set outputLatencyOverrideUs(int? us) => _setLatencyUs(us ?? -1);

  // --------------------------------------------------------------- analysis

  /// Runs pitch analysis off the UI isolate and returns the track.
  Future<PitchTrack> analyze(Slot slot) => Isolate.run(() => _pitchSync(slot.id));

  /// Pitch plus prosody features, off the UI isolate.
  Future<SlotAnalysis> analyzeFull(Slot slot) => Isolate.run(() => _analysisSync(slot.id));

  QualityReport quality(Slot slot) {
    final q = calloc<_Quality>();
    try {
      _check(_slotQuality(slot.id, q));
      final r = q.ref;
      return QualityReport(
        peakDbfs: r.peakDbfs,
        clipFraction: r.clipFraction,
        noiseFloorDb: r.noiseFloorDb,
        speechLevelDb: r.speechLevelDb,
        snrDb: r.snrDb,
        dropouts: r.dropouts,
        flags: {for (final f in QualityFlag.values) if (r.flags & f.bit != 0) f},
      );
    } finally {
      calloc.free(q);
    }
  }

  /// Speakers-to-microphone latency test (~4 s), off the UI isolate.
  Future<LoopbackResult> measureRoundTrip() => Isolate.run(_loopbackSync);
}

/// Pitch and intensity of a whole file, as written by `echo_analyze_file_to`.
class FeatureFile {
  FeatureFile({
    required this.hopUs,
    required this.medianHz,
    required this.pitchRangeSt,
    required this.speechLevelDb,
    required this.hz,
    required this.confidence,
    required this.semitones,
    required this.intensityDb,
  });

  static const magic = 'ECHOFT01';
  static const _headerBytes = 8 + 4 + 4 + 8 + 4 * 4;

  final int hopUs;
  final double medianHz;
  final double pitchRangeSt;
  final double speechLevelDb;
  final Float32List hz;
  final Float32List confidence;

  /// Relative to [medianHz]; NaN where unvoiced.
  final Float32List semitones;
  final Float32List intensityDb;

  int get length => hz.length;

  /// Analyzes [input] into [output] on a background isolate. Doesn't touch the
  /// playback slots and doesn't need the engine to be initialized.
  static Future<int> analyze(String input, String output) => Isolate.run(() => analyzeSync(input, output));

  static int analyzeSync(String input, String output) {
    final inp = input.toNativeUtf8(), out = output.toNativeUtf8();
    final err = calloc<Uint8>(512).cast<Utf8>();
    try {
      final n = _analyzeFileTo(inp, out, err, 512);
      if (n < 0) throw EchoException(err.toDartString());
      return n;
    } finally {
      calloc.free(inp);
      calloc.free(out);
      calloc.free(err);
    }
  }

  static FeatureFile parse(Uint8List bytes) {
    if (bytes.length < _headerBytes || String.fromCharCodes(bytes.sublist(0, 8)) != magic) {
      throw const FormatException('Not an Echo feature file.');
    }
    final data = ByteData.sublistView(bytes);
    final n = data.getInt32(8, Endian.little);
    if (n < 0 || bytes.length < _headerBytes + 16 * n) {
      throw const FormatException('Truncated Echo feature file.');
    }
    Float32List floats(int index) {
      final out = Float32List(n);
      final base = _headerBytes + 4 * n * index;
      for (var i = 0; i < n; i++) {
        out[i] = data.getFloat32(base + 4 * i, Endian.little);
      }
      return out;
    }

    return FeatureFile(
      hopUs: (data.getFloat64(16, Endian.little) * 1e6).round(),
      medianHz: data.getFloat32(24, Endian.little),
      pitchRangeSt: data.getFloat32(28, Endian.little),
      speechLevelDb: data.getFloat32(32, Endian.little),
      hz: floats(0),
      confidence: floats(1),
      semitones: floats(2),
      intensityDb: floats(3),
    );
  }
}

PitchTrack _pitchSync(int slot) {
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

SlotAnalysis _analysisSync(int slot) {
  final pitch = _pitchSync(slot);
  final n = pitch.length;
  final inten = calloc<Float>(n);
  final pr = calloc<_Prosody>();
  try {
    _check(_copyIntensity(slot, inten, n));
    _check(_prosody(slot, pr));
    final s = pr.ref;
    final pauses = <Pause>[];
    if (s.pauses > 0) {
      final a = calloc<Int64>(s.pauses), b = calloc<Int64>(s.pauses);
      try {
        final m = _check(_copyPauses(slot, a, b, s.pauses));
        for (var i = 0; i < m; i++) {
          pauses.add(Pause(a[i], b[i]));
        }
      } finally {
        calloc.free(a);
        calloc.free(b);
      }
    }
    final nuclei = <Nucleus>[];
    if (s.nuclei > 0) {
      final nb = calloc<_Nucleus>(s.nuclei);
      try {
        final m = _check(_copyNuclei(slot, nb, s.nuclei));
        for (var i = 0; i < m; i++) {
          final x = nb[i];
          nuclei.add(Nucleus(
            timeUs: x.timeUs,
            startUs: x.startUs,
            endUs: x.endUs,
            intensityDb: x.intensityDb,
            pitchSt: x.pitchSt,
            excursionSt: x.excursionSt,
            prominence: x.prominence,
            prominent: x.prominent != 0,
          ));
        }
      } finally {
        calloc.free(nb);
      }
    }
    return SlotAnalysis(
      pitch: pitch,
      intensityDb: Float32List.fromList(inten.asTypedList(n)),
      speechStartUs: s.speechStartUs < 0 ? null : s.speechStartUs,
      speechEndUs: s.speechEndUs < 0 ? null : s.speechEndUs,
      speechLevelDb: s.speechLevelDb,
      speakingRate: s.speakingRate,
      articulationRate: s.articulationRate,
      pitchRangeSt: s.pitchRangeSt,
      pauses: pauses,
      nuclei: nuclei,
    );
  } finally {
    calloc.free(inten);
    calloc.free(pr);
  }
}

LoopbackResult _loopbackSync() {
  final r = calloc<_Loopback>();
  try {
    _check(_measureRoundTrip(r));
    final x = r.ref;
    return LoopbackResult(
      roundTripMs: x.roundTripMs,
      outputLatencyMs: x.outputLatencyMs,
      spreadMs: x.spreadMs,
      detected: x.detected,
      confidence: x.confidence,
    );
  } finally {
    calloc.free(r);
  }
}
