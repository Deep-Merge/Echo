import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Min/max envelope of a lesson's working audio, one pair per [bucketUs].
@immutable
class Waveform {
  const Waveform({required this.min, required this.max, required this.bucketUs, required this.durationUs});
  final Float32List min;
  final Float32List max;
  final int bucketUs;
  final int durationUs;

  int get length => min.length;

  /// Peak magnitude over [aUs, bUs).
  double peak(int aUs, int bUs) {
    final i0 = (aUs ~/ bucketUs).clamp(0, length), i1 = ((bUs + bucketUs - 1) ~/ bucketUs).clamp(0, length);
    var m = 0.0;
    for (var i = i0; i < i1; i++) {
      m = math.max(m, math.max(max[i], -min[i]));
    }
    return m;
  }

  /// Parses a 16-bit PCM WAV (mono or the first channel) into an envelope.
  static Waveform fromWav(Uint8List bytes, {int bucketUs = 5000}) {
    final data = ByteData.sublistView(bytes);
    if (bytes.length < 12 || String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' || String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
      throw const FormatException('Not a WAV file');
    }
    var pos = 12, rate = 16000, channels = 1, bits = 16, dataAt = -1, dataLen = 0;
    while (pos + 8 <= bytes.length) {
      final id = String.fromCharCodes(bytes.sublist(pos, pos + 4));
      final len = data.getUint32(pos + 4, Endian.little);
      if (id == 'fmt ') {
        channels = data.getUint16(pos + 10, Endian.little);
        rate = data.getUint32(pos + 12, Endian.little);
        bits = data.getUint16(pos + 22, Endian.little);
      } else if (id == 'data') {
        dataAt = pos + 8;
        dataLen = math.min(len, bytes.length - dataAt);
        break;
      }
      pos += 8 + len + (len & 1);
    }
    if (dataAt < 0 || bits != 16) throw const FormatException('Expected 16-bit PCM');
    final frames = dataLen ~/ (2 * channels);
    final per = math.max(1, (rate * bucketUs / 1e6).round());
    final n = (frames + per - 1) ~/ per;
    final lo = Float32List(n), hi = Float32List(n);
    for (var b = 0; b < n; b++) {
      var mn = 0, mx = 0;
      final end = math.min(frames, (b + 1) * per);
      for (var f = b * per; f < end; f++) {
        final v = data.getInt16(dataAt + f * 2 * channels, Endian.little);
        if (v < mn) mn = v;
        if (v > mx) mx = v;
      }
      lo[b] = mn / 32768;
      hi[b] = mx / 32768;
    }
    return Waveform(min: lo, max: hi, bucketUs: (per * 1e6 / rate).round(), durationUs: (frames * 1e6 / rate).round());
  }
}

final waveformProvider = FutureProvider.family<Waveform?, String>((ref, path) async {
  final file = File(path);
  if (!await file.exists()) return null;
  final bytes = await file.readAsBytes();
  return compute(Waveform.fromWav, bytes);
});
