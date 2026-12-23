import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Mono audio as float samples.
class Pcm {
  const Pcm(this.rate, this.samples);
  final int rate;
  final Float32List samples;

  int get durationUs => samples.length * 1000000 ~/ rate;
}

/// Where a WAV file's samples are, and how they are stored.
class _WavLayout {
  const _WavLayout(this.rate, this.channels, this.bits, this.isFloat, this.dataAt, this.dataLen);
  final int rate;
  final int channels;
  final int bits;
  final bool isFloat;
  final int dataAt;
  final int dataLen;

  int get frameBytes => channels * (bits ~/ 8);
}

_WavLayout _layout(Uint8List head, int fileLength) {
  final d = ByteData.sublistView(head);
  if (head.length < 12 || String.fromCharCodes(head.sublist(0, 4)) != 'RIFF' || String.fromCharCodes(head.sublist(8, 12)) != 'WAVE') {
    throw const FormatException('Not a WAV file.');
  }
  var at = 12, rate = 16000, channels = 1, bits = 16, isFloat = false;
  while (at + 8 <= head.length) {
    final id = String.fromCharCodes(head.sublist(at, at + 4));
    final len = d.getUint32(at + 4, Endian.little);
    if (id == 'fmt ' && at + 24 <= head.length) {
      var format = d.getUint16(at + 8, Endian.little);
      channels = d.getUint16(at + 10, Endian.little);
      rate = d.getUint32(at + 12, Endian.little);
      bits = d.getUint16(at + 22, Endian.little);
      // WAVE_FORMAT_EXTENSIBLE: the real format is the sub-format's first two bytes.
      if (format == 0xFFFE && at + 34 <= head.length) format = d.getUint16(at + 32, Endian.little);
      isFloat = format == 3;
    } else if (id == 'data') {
      final dataAt = at + 8;
      return _WavLayout(rate, channels, bits, isFloat, dataAt, math.min(len, fileLength - dataAt));
    }
    at += 8 + len + (len & 1);
  }
  throw const FormatException('A WAV file without samples.');
}

Float32List _samples(Uint8List bytes, _WavLayout w) {
  final d = ByteData.sublistView(bytes);
  final n = bytes.length ~/ w.frameBytes;
  final out = Float32List(n);
  for (var i = 0; i < n; i++) {
    final at = i * w.frameBytes;
    out[i] = switch ((w.bits, w.isFloat)) {
      (32, true) => d.getFloat32(at, Endian.little),
      (16, _) => d.getInt16(at, Endian.little) / 32768,
      (24, _) => ((d.getUint8(at) | d.getUint8(at + 1) << 8 | d.getInt8(at + 2) << 16)) / 8388608,
      (32, false) => d.getInt32(at, Endian.little) / 2147483648,
      _ => throw FormatException('${w.bits}-bit audio is not supported.'),
    };
  }
  return out;
}

/// The first channel of [path] from [startUs] to [endUs] (to the end when
/// null), reading only that part of the file.
Future<Pcm> readWavPart(String path, {int startUs = 0, int? endUs}) async {
  final file = await File(path).open();
  try {
    final length = await file.length();
    final head = await file.read(math.min(length, 64 * 1024));
    final w = _layout(head, length);
    final frames = w.dataLen ~/ w.frameBytes;
    final first = (startUs * w.rate ~/ 1000000).clamp(0, frames);
    final end = endUs == null ? frames : ((endUs * w.rate + 999999) ~/ 1000000).clamp(first, frames);
    await file.setPosition(w.dataAt + first * w.frameBytes);
    final bytes = await file.read((end - first) * w.frameBytes);
    return Pcm(w.rate, _samples(bytes, w));
  } finally {
    await file.close();
  }
}

/// [x] at [to] Hz (linear interpolation; enough for listening).
Float32List resample(Float32List x, int from, int to) {
  if (from == to || x.isEmpty) return x;
  final n = (x.length * to / from).round();
  final out = Float32List(n);
  final step = from / to;
  for (var i = 0; i < n; i++) {
    final t = i * step;
    final k = t.floor();
    final f = t - k;
    final a = x[math.min(k, x.length - 1)], b = x[math.min(k + 1, x.length - 1)];
    out[i] = a + (b - a) * f;
  }
  return out;
}

/// Loudness of the audible part of [x] (RMS of samples above a floor).
double _level(Float32List x) {
  var sum = 0.0, n = 0;
  for (final v in x) {
    if (v.abs() > 0.01) {
      sum += v * v;
      n++;
    }
  }
  return n == 0 ? 0 : math.sqrt(sum / n);
}

/// The original and the learner's take as one sound: [original] starting
/// at sample [originalAt], [mine] at [mineAt], their loudness evened out so
/// neither covers the other, and kept from clipping.
Float32List overlay(Float32List original, int originalAt, Float32List mine, int mineAt) {
  final n = math.max(originalAt + original.length, mineAt + mine.length);
  final out = Float32List(n);
  final a = _level(original), b = _level(mine);
  final gain = a == 0 || b == 0 ? 1.0 : (a / b).clamp(0.25, 4.0);
  for (var i = 0; i < original.length; i++) {
    out[originalAt + i] += original[i] * 0.7;
  }
  for (var i = 0; i < mine.length; i++) {
    out[mineAt + i] += mine[i] * gain * 0.7;
  }
  var peak = 0.0;
  for (final v in out) {
    peak = math.max(peak, v.abs());
  }
  if (peak > 0.98) {
    final k = 0.98 / peak;
    for (var i = 0; i < n; i++) {
      out[i] *= k;
    }
  }
  return out;
}

/// [parts] one after the other with [gap] samples of silence between
/// them, each brought to the same loudness (the loudest part's level,
/// within 0.25–4×), so a synthetic voice and a microphone sound alike; kept
/// from clipping.
Float32List joinTurns(List<Float32List> parts, int gap) {
  final heard = [
    for (final x in parts)
      if (x.isNotEmpty) x,
  ];
  if (heard.isEmpty) return Float32List(0);
  final levels = [for (final x in heard) _level(x)];
  final target = levels.reduce(math.max) * 0.8;
  final out = Float32List(heard.fold<int>(0, (n, x) => n + x.length) + gap * (heard.length - 1));
  var at = 0;
  for (final (k, x) in heard.indexed) {
    final gain = levels[k] == 0 ? 1.0 : (target / levels[k]).clamp(0.25, 4.0);
    for (var i = 0; i < x.length; i++) {
      out[at + i] = x[i] * gain;
    }
    at += x.length + gap;
  }
  var peak = 0.0;
  for (final v in out) {
    peak = math.max(peak, v.abs());
  }
  if (peak > 0.98) {
    final k = 0.98 / peak;
    for (var i = 0; i < out.length; i++) {
      out[i] *= k;
    }
  }
  return out;
}

/// 32-bit float mono WAV.
Uint8List wavF32(Float32List x, int rate) {
  final head = ByteData(44);
  void tag(int at, String v) {
    for (var i = 0; i < 4; i++) {
      head.setUint8(at + i, v.codeUnitAt(i));
    }
  }

  final bytes = x.length * 4;
  tag(0, 'RIFF');
  head.setUint32(4, 36 + bytes, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  head.setUint32(16, 16, Endian.little);
  head.setUint16(20, 3, Endian.little); // IEEE float
  head.setUint16(22, 1, Endian.little);
  head.setUint32(24, rate, Endian.little);
  head.setUint32(28, rate * 4, Endian.little);
  head.setUint16(32, 4, Endian.little);
  head.setUint16(34, 32, Endian.little);
  tag(36, 'data');
  head.setUint32(40, bytes, Endian.little);
  final data = ByteData(bytes);
  for (var i = 0; i < x.length; i++) {
    data.setFloat32(i * 4, x[i], Endian.little);
  }
  return (BytesBuilder(copy: false)
        ..add(head.buffer.asUint8List())
        ..add(data.buffer.asUint8List()))
      .takeBytes();
}
