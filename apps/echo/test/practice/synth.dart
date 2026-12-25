// Synthetic voices for comparison tests: words with pitch glides, silence
// between them, and frame tracks at a 10 ms hop.

import 'dart:typed_data';

import 'package:echo/practice/compare.dart';
import 'package:echo/practice/prosody.dart';
import 'package:echo/practice/take_analysis.dart';

/// A word from [startMs] to [endMs]; [contour] maps 0–1 through the word to
/// Hz, 0 meaning voiceless.
class W {
  const W(this.text, this.startMs, this.endMs, this.contour);
  final String text;
  final int startMs;
  final int endMs;
  final double Function(double t) contour;

  SpokenWord spoken({double? probability}) => SpokenWord(text, startMs * 1000, endMs * 1000, probability: probability);
}

ProsodyTrack synth(List<W> words, double baselineHz, {int? totalMs}) {
  final end = totalMs ?? (words.isEmpty ? 0 : words.last.endMs + 300);
  final n = end ~/ 10;
  final hz = Float32List(n), conf = Float32List(n), db = Float32List(n);
  for (var i = 0; i < n; i++) {
    final ms = i * 10;
    db[i] = -70;
    for (final w in words) {
      if (ms >= w.startMs && ms < w.endMs) {
        final f = w.contour((ms - w.startMs) / (w.endMs - w.startMs));
        hz[i] = f;
        conf[i] = f > 0 ? 0.9 : 0.1;
        db[i] = f > 0 ? -20 : -34; // voiceless consonants: noise, not silence
      }
    }
  }
  return ProsodyTrack(hopUs: 10000, hz: hz, confidence: conf, intensityDb: db, baselineHz: baselineHz);
}

Utterance utterance(List<W> words, {required double baseline}) =>
    Utterance(words: [for (final w in words) w.spoken()], track: synth(words, baseline));

/// Every heard word matches the expected word at the same position (or the
/// given [expected] list, when shorter takes are tested).
TakeAnalysis sameWords(List<W> take, {List<String>? expected}) {
  final exp = expected ?? [for (final w in take) w.text];
  return analysis(
    take,
    heard: [for (var j = 0; j < take.length; j++) (WordOp.match, exp.indexOf(take[j].text))],
    expected: exp,
  );
}

TakeAnalysis analysis(
  List<W> take, {
  required List<(WordOp, int?)> heard,
  required List<String> expected,
  double probability = 0.9,
}) {
  final hw = [
    for (var j = 0; j < take.length; j++) HeardWord(take[j].spoken(probability: probability), heard[j].$1, heard[j].$2),
  ];
  return TakeAnalysis(
    durationUs: (take.isEmpty ? 0 : take.last.endMs) * 1000,
    text: take.map((w) => w.text).join(' '),
    heard: hw,
    expected: [
      for (var e = 0; e < expected.length; e++)
        () {
          final j = hw.indexWhere((h) => h.expected == e && (h.op == WordOp.match || h.op == WordOp.substitute));
          return ExpectedWord(expected[e], j < 0 ? WordOp.omit : hw[j].op, j < 0 ? null : j);
        }(),
    ],
  );
}
