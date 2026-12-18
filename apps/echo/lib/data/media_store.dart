import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'app_paths.dart';

class StoredMedia {
  const StoredMedia(this.relativePath, this.sha256, this.bytes);

  /// Relative to [AppPaths.root], forward slashes.
  final String relativePath;
  final String sha256;
  final int bytes;
}

/// Copies imports into Echo's own storage, named by content hash, so lessons
/// keep working when the original file moves and identical files are stored once.
class MediaStore {
  MediaStore(this.paths);
  final AppPaths paths;

  Future<StoredMedia> import(
    File source, {
    void Function(double fraction)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final total = await source.length();
    await paths.media.create(recursive: true);
    final tmp = File(p.join(paths.media.path, '.import-${DateTime.now().microsecondsSinceEpoch}.part'));
    final sink = tmp.openWrite();
    final digestSink = _DigestSink();
    final hasher = sha256.startChunkedConversion(digestSink);
    var done = 0;
    try {
      await for (final chunk in source.openRead()) {
        if (isCancelled?.call() ?? false) throw const _Cancelled();
        hasher.add(chunk);
        sink.add(chunk);
        done += chunk.length;
        if (total > 0) onProgress?.call(done / total);
      }
      await sink.flush();
      await sink.close();
      hasher.close();
    } catch (_) {
      await sink.close().catchError((_) {});
      if (await tmp.exists()) await tmp.delete();
      rethrow;
    }
    final hex = digestSink.value.toString();
    final ext = p.extension(source.path).toLowerCase();
    final dir = Directory(p.join(paths.media.path, hex.substring(0, 2)));
    await dir.create(recursive: true);
    final target = File(p.join(dir.path, '$hex$ext'));
    if (await target.exists() && await target.length() == total) {
      await tmp.delete();
    } else {
      await tmp.rename(target.path);
    }
    return StoredMedia(paths.relative(target.path), hex, total);
  }

  File resolve(String relativePath) => File(paths.absolute(relativePath));
}

class _Cancelled implements Exception {
  const _Cancelled();
}

/// Thrown by [MediaStore.import] when cancelled.
bool isImportCancelled(Object e) => e is _Cancelled;

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
