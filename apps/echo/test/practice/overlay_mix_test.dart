import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:echo/practice/overlay_mix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Float32List tone(int n, double amp, {int rate = 48000, double hz = 200}) =>
    Float32List.fromList([for (var i = 0; i < n; i++) amp * math.sin(2 * math.pi * hz * i / rate)]);

double peak(Float32List x) => x.fold(0.0, (m, v) => math.max(m, v.abs()));

void main() {
  test('the original is brought to the take’s rate', () {
    final x = resample(Float32List.fromList([0, 1, 0, -1]), 16000, 48000);
    expect(x, hasLength(12));
    expect(x[3], closeTo(1, 1e-6));
    expect(x[1], closeTo(1 / 3, 1e-6));
  });

  test('two voices start where asked, evened out, never clipping', () {
    final original = tone(4800, 0.9);
    final mine = tone(4800, 0.3, hz: 300); // recorded quietly
    final mix = overlay(original, 0, mine, 2400);
    expect(mix, hasLength(7200));
    expect(peak(Float32List.sublistView(mix, 4800)), greaterThan(0.4), reason: 'the quiet take is raised to the original’s level');
    expect(peak(mix), lessThanOrEqualTo(0.98 + 1e-6));
  });

  test('turns follow one another with a pause, at the same loudness', () {
    final theirs = tone(4800, 0.8);
    final mine = tone(2400, 0.2, hz: 300); // a quieter microphone
    final joined = joinTurns([theirs, Float32List(0), mine], 1200);
    expect(joined, hasLength(4800 + 1200 + 2400), reason: 'an empty part adds no pause');
    expect(peak(Float32List.sublistView(joined, 4800, 6000)), 0, reason: 'silence between the turns');
    final a = peak(Float32List.sublistView(joined, 0, 4800)), b = peak(Float32List.sublistView(joined, 6000));
    expect(b / a, closeTo(1, 0.05), reason: 'my answer raised to their level');
    expect(math.max(a, b), lessThanOrEqualTo(0.98 + 1e-6));
    expect(joinTurns(const [], 100), isEmpty);
  });

  test('a WAV part is read back from where it starts', () async {
    final dir = Directory.systemTemp.createTempSync('echo_mix_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = p.join(dir.path, 'a.wav');
    final x = Float32List.fromList([for (var i = 0; i < 48000; i++) i / 48000]);
    File(path).writeAsBytesSync(wavF32(x, 48000));
    final part = await readWavPart(path, startUs: 500000, endUs: 600000);
    expect(part.rate, 48000);
    expect(part.samples, hasLength(4800));
    expect(part.samples.first, closeTo(0.5, 1e-4));
  });
}
