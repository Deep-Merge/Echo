import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'engine_provider.dart';
import 'reference_slot.dart';

/// Plays stretches of a lesson's audio. A seam over the native engine's
/// reference slot so the Editor can be tested without audio hardware.
abstract class LessonPlayer {
  /// Loads [path] unless it is already loaded. Decoding runs off the UI
  /// thread; a long lesson takes seconds.
  Future<void> load(String path);
  void play(int startUs, int endUs);
  void stop();
  bool get isPlaying;

  /// Media time of what is audible now, or null when stopped.
  int? get positionUs;
}

class EngineLessonPlayer implements LessonPlayer {
  EngineLessonPlayer(this._e);
  final EchoEngine _e;

  @override
  Future<void> load(String path) =>
      ReferenceSlot.load(path, loadFile: () => _e.loadFileAsync(Slot.reference, path), stop: _e.stop);

  @override
  void play(int startUs, int endUs) => _e.play(Slot.reference, startUs: startUs, endUs: endUs);
  @override
  void stop() => _e.stop();
  @override
  bool get isPlaying => _e.isPlaying;
  @override
  int? get positionUs => _e.isPlaying ? _e.positionUs : null;
}

final lessonPlayerProvider = Provider<LessonPlayer?>((ref) {
  if (ref.watch(engineErrorProvider) != null) return null;
  return EngineLessonPlayer(EchoEngine.instance);
});
