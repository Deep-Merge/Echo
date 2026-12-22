import 'dart:io';

/// What the engine's reference slot holds. The Studio, the Editor and the
/// audio lab all load into that one slot, so they share this record rather
/// than each remembering its own (and trusting a copy another replaced).
/// A file is known by its path, size and time: a lesson voiced again keeps
/// its path but not its audio.
class ReferenceSlot {
  ReferenceSlot._();

  static String? _key;
  static Future<void>? _load;

  /// Loads [path] with [loadFile] unless that very file is already there;
  /// [stop] runs first when it isn't.
  static Future<void> load(String path, {required Future<void> Function() loadFile, required void Function() stop}) {
    final key = _keyOf(path);
    if (_key == key && _load != null) return _load!;
    stop();
    _key = key;
    late final Future<void> load;
    load = loadFile().catchError((Object e) {
      if (identical(_load, load)) forget();
      throw e;
    });
    return _load = load;
  }

  /// Something else was loaded into the slot.
  static void forget() {
    _key = null;
    _load = null;
  }

  static String _keyOf(String path) {
    try {
      final s = File(path).statSync();
      return '$path|${s.size}|${s.modified.microsecondsSinceEpoch}';
    } on Object {
      return path;
    }
  }
}
