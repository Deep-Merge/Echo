import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'engine_provider.dart';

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
  String? _path;
  Future<void>? _loading;

  @override
  Future<void> load(String path) {
    if (_path == path && _loading != null) return _loading!;
    _e.stop();
    _path = path;
    return _loading = _e.loadFileAsync(Slot.reference, path).catchError((Object e) {
      _path = null;
      _loading = null;
      throw e;
    });
  }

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
