import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'engine_provider.dart';

/// The engine as the Studio uses it: the lesson in the reference slot, the
/// learner's takes in the take slot. A seam so practice can be tested
/// without audio hardware.
abstract class StudioAudio {
  /// Loads [path] into the reference slot unless it is already there.
  void loadReference(String path);

  /// Plays [items] in order, [repeats] times (0 = until stopped), with
  /// [gapUs] of silence between repeats.
  void playPlan(List<PlayItem> items, {int repeats = 1, int gapUs = 0});
  void stop();
  bool get isPlaying;

  /// Pitch-preserving playback speed, 0.5–1.25.
  double get speed;
  set speed(double value);

  /// What is audible now (latency-compensated).
  PlayPosition position();

  /// Records into the take slot until speech is followed by
  /// [trailingSilenceUs] of silence, or [stopCapture].
  void startCapture({int trailingSilenceUs = 700000});
  void stopCapture();
  bool get isCapturing;

  /// Peak input level (0–1) since the last call.
  double takeCapturePeak();
  int get captureElapsedUs;

  QualityReport takeQuality();
  Future<SlotAnalysis> analyzeTake();
  void saveTake(String path);

  /// Loads an earlier take back into the take slot.
  void loadTake(String path);
  int get takeDurationUs;
}

class EngineStudioAudio implements StudioAudio {
  EngineStudioAudio(this._e);
  final EchoEngine _e;
  String? _reference;
  String? _take;

  @override
  void loadReference(String path) {
    if (_reference == path) return;
    _e.stop();
    _e.loadFile(Slot.reference, path);
    _reference = path;
  }

  @override
  void playPlan(List<PlayItem> items, {int repeats = 1, int gapUs = 0}) => _e.playPlan(items, repeats: repeats, gapUs: gapUs);
  @override
  void stop() => _e.stop();
  @override
  bool get isPlaying => _e.isPlaying;
  @override
  double get speed => _e.speed;
  @override
  set speed(double value) => _e.speed = value;
  @override
  PlayPosition position() => _e.position();

  @override
  void startCapture({int trailingSilenceUs = 700000}) {
    _e.stop();
    if (!_e.isInputOpen) _e.openInput();
    _take = null;
    _e.startCapture(Slot.take, autoStop: true, trailingSilenceUs: trailingSilenceUs);
  }

  @override
  void stopCapture() => _e.stopCapture();
  @override
  bool get isCapturing => _e.isCapturing;
  @override
  double takeCapturePeak() => _e.takeCapturePeak();
  @override
  int get captureElapsedUs => _e.captureElapsedUs;
  @override
  QualityReport takeQuality() => _e.quality(Slot.take);
  @override
  Future<SlotAnalysis> analyzeTake() => _e.analyzeFull(Slot.take);

  @override
  void saveTake(String path) {
    _e.saveWav(Slot.take, path);
    _take = path;
  }

  @override
  void loadTake(String path) {
    if (_take == path) return;
    _e.stop();
    _e.loadFile(Slot.take, path);
    _take = path;
  }

  @override
  int get takeDurationUs => _e.durationUs(Slot.take);
}

/// Null when the native engine failed to start.
final studioAudioProvider = Provider<StudioAudio?>((ref) {
  if (ref.watch(engineErrorProvider) != null) return null;
  return EngineStudioAudio(EchoEngine.instance);
});
