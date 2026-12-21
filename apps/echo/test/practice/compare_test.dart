// Spec §11 minimum regression suite, items 1–5, on synthetic voices.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:echo/practice/compare.dart';
import 'package:echo/practice/take_analysis.dart';
import 'package:echo/practice/time_map.dart';
import 'package:flutter_test/flutter_test.dart';

import 'synth.dart';

void main() {
  // "really nice here": rise, fall, fall. 200/240/180-style movement.
  List<W> line({double scale = 1, int shiftMs = 0, double base = 200, double Function(double)? warp}) {
    double hz(double h) => warp == null ? h * scale : base * math.pow(2, warp(12 * math.log(h / 200) / math.ln2) / 12);
    return [
      W('really', 0 + shiftMs, 400 + shiftMs, (t) => hz(200 + 40 * t)),
      W('nice', 500 + shiftMs, 900 + shiftMs, (t) => hz(240 - 40 * t)),
      W('here', 1000 + shiftMs, 1500 + shiftMs, (t) => hz(200 - 40 * t)),
    ];
  }

  final ref = utterance(line(), baseline: 200);

  Comparison against(List<W> take, {double baseline = 200}) =>
      compare(reference: ref, take: synth(take, baseline), content: sameWords(take));

  Iterable<Observation> problems(Comparison c) => c.observations.where((o) => !o.positive);

  group('1. relative shape', () {
    test('the same contour an octave lower, 300 ms later, matches', () {
      final c = against(line(scale: 0.5, shiftMs: 300), baseline: 100);
      expect(c.verdict, Verdict.compared);
      expect(c.of(Dimension.melody).map((o) => o.kind), contains('shape_match'));
      expect(problems(c).where((o) => o.dimension == Dimension.melody || o.dimension == Dimension.range), isEmpty);
      expect(c.dimensions[Dimension.melody]!.coverage, greaterThan(0.8));
    });

    test('inverted and flat contours give different observations', () {
      final inverted = against(line(base: 100, warp: (st) => -st), baseline: 100);
      final flat = against([for (final w in line()) W(w.text, w.startMs, w.endMs, (_) => 100)], baseline: 100);
      final invertedKinds = inverted.of(Dimension.melody).map((o) => o.kind).toSet();
      final flatKinds = flat.of(Dimension.melody).map((o) => o.kind).toSet();
      expect(invertedKinds, containsAll(['inverted', 'opposite']));
      expect(flatKinds, containsAll(['monotone', 'flatter']));
      expect(flatKinds.intersection(invertedKinds), isEmpty);
    });
  });

  group('2. range, not register', () {
    test('smaller excursions keep the direction and report a narrower range', () {
      final c = against(line(base: 90, warp: (st) => 0.4 * st), baseline: 90);
      final kinds = c.observations.map((o) => o.kind).toSet();
      expect(kinds, containsAll(['shape_match', 'narrower_range']));
      expect(kinds.intersection({'opposite', 'ending_opposite', 'inverted', 'monotone', 'flatter'}), isEmpty);
      final range = c.of(Dimension.range).single;
      expect(range.values['takeRange'] as double, lessThan(range.values['refRange'] as double));
    });

    test('a low voice with the same movement gets no correction', () {
      final c = against(line(scale: 0.45), baseline: 90);
      expect(problems(c), isEmpty);
    });
  });

  group('3. pauses', () {
    final ref2 = utterance([
      W('looking', 0, 500, (t) => 200 + 30 * t),
      W('forward', 520, 1000, (t) => 230 - 50 * t),
    ], baseline: 200);
    final take = [
      W('looking', 0, 500, (t) => 200 + 30 * t),
      W('forward', 900, 1400, (t) => 230 - 50 * t),
    ];

    test('an inserted 400 ms silence is located between the right words', () {
      final c = compare(reference: ref2, take: synth(take, 200), content: sameWords(take));
      final pause = c.of(Dimension.pauses).single;
      expect(pause.kind, 'extra_pause');
      expect(pause.words, [0, 1]);
      expect(pause.takeStartUs, closeTo(500000, 20000));
      expect(pause.takeEndUs, closeTo(900000, 20000));
      expect(pause.values['takeMs'], closeTo(400, 20));
      // After shape alignment the silence collapses onto the word boundary.
      expect(c.timeMap!.refToTake(520000), 900000);
      expect(c.timeMap!.takeToRef(700000), inInclusiveRange(500000, 520000));
      // Pace sees the pause, not slower articulation.
      expect(c.of(Dimension.pace).single.values['pausesDiffer'], isTrue);
    });

    test('no pitch line crosses the silence', () {
      final runs = synth(take, 200).voicedRuns(0, 1500000);
      for (final run in runs) {
        final inside = run.where((p) => p.$1 > 500000 && p.$1 < 900000);
        expect(inside, isEmpty);
      }
      expect(runs, hasLength(2));
    });
  });

  group('4. endings and thin evidence', () {
    // "chips": voiced rise, then a voiceless [ps].
    List<W> chips(double Function(double) contour) => [
          W('fish', 0, 400, (t) => 210 - 20 * t),
          W('and', 450, 650, (t) => 190),
          W('chips', 700, 1300, (t) => t < 0.6 ? contour(t / 0.6) : 0),
        ];

    test('a final voiceless consonant is not a fall', () {
      final refChips = utterance(chips((t) => 190 + 40 * t), baseline: 200);
      final take = chips((t) => 190 + 40 * t);
      final c = compare(reference: refChips, take: synth(take, 200), content: sameWords(take));
      final ending = c.observations.where((o) => o.kind.startsWith('ending_'));
      expect(ending.map((o) => o.kind), ['ending_match']);
      expect(ending.single.values['take'], 'rise');
      // The drawn line stops where voicing stops; it never drops to zero.
      final runs = synth(take, 200).voicedRuns(0, 1300000);
      expect(runs.last.last.$1, lessThan(1060000 + 10000));
      expect(runs.expand((r) => r).every((p) => p.$2.isFinite), isTrue);
    });

    test('a falling take is still told apart from the rising reference', () {
      final refChips = utterance(chips((t) => 190 + 40 * t), baseline: 200);
      final take = chips((t) => 230 - 40 * t);
      final c = compare(reference: refChips, take: synth(take, 200), content: sameWords(take));
      expect(c.observations.map((o) => o.kind), contains('ending_opposite'));
    });

    test('a whispered take is insufficient evidence', () {
      final take = [for (final w in line()) W(w.text, w.startMs, w.endMs, (_) => 0)];
      final c = against(take);
      expect(c.verdict, Verdict.insufficientEvidence);
      expect(c.reason, 'no_voice');
      expect(c.observations, isEmpty);
    });

    test('a very short take is insufficient evidence', () {
      final take = [W('really', 0, 120, (t) => 200)];
      final c = compare(reference: ref, take: synth(take, 200), content: sameWords(take, expected: ['really', 'nice', 'here']));
      expect(c.verdict, Verdict.insufficientEvidence);
    });

    test('nothing heard is insufficient evidence, not a score', () {
      final c = compare(
        reference: ref,
        take: synth(const [], 200, totalMs: 1500),
        content: const TakeAnalysis(durationUs: 1500000, text: '', heard: [], expected: []),
      );
      expect(c.verdict, Verdict.insufficientEvidence);
      expect(c.reason, 'no_speech');
    });
  });

  group('5. repeated, omitted and substituted words', () {
    // "I think we should go", ending on a clear fall.
    final words = [
      W('I', 0, 200, (t) => 200),
      W('think', 250, 550, (t) => 200 + 30 * t),
      W('we', 600, 750, (t) => 220),
      W('should', 800, 1050, (t) => 215 - 10 * t),
      W('go', 1100, 1500, (t) => 230 - 60 * t),
    ];
    final refGo = utterance(words, baseline: 200);

    test('advice stays anchored to the right words around a repeat and an omission', () {
      // "I I think should go" with a rising "go".
      final take = [
        W('I', 0, 200, (t) => 200),
        W('I', 250, 400, (t) => 200),
        W('think', 450, 750, (t) => 200 + 30 * t),
        W('should', 800, 1050, (t) => 215 - 10 * t),
        W('go', 1100, 1500, (t) => 180 + 60 * t),
      ];
      final content = analysis(
        take,
        heard: [(WordOp.match, 0), (WordOp.repeat, null), (WordOp.match, 1), (WordOp.match, 3), (WordOp.match, 4)],
        expected: ['I', 'think', 'we', 'should', 'go'],
      );
      final c = compare(reference: refGo, take: synth(take, 200), content: content);
      expect(c.verdict, Verdict.compared);

      final repeated = c.of(Dimension.content).firstWhere((o) => o.kind == 'repeated');
      expect(repeated.words, [0]);
      expect(repeated.takeStartUs, 250000);
      final omitted = c.of(Dimension.content).firstWhere((o) => o.kind == 'omitted');
      expect(omitted.words, [2]);
      expect(omitted.takeStartUs, isNull);

      final ending = c.observations.firstWhere((o) => o.kind == 'ending_opposite');
      expect(ending.words, [4]);
      expect((ending.takeStartUs, ending.takeEndUs), (1100000, 1500000));
      // Nothing is said about the omitted word's melody or timing.
      expect(c.observations.where((o) => o.dimension != Dimension.content && o.words.contains(2) && o.words.length == 1), isEmpty);
      expect(c.timeMap!.isMappedRef(650000), isFalse);
      expect(c.timeMap!.isMappedRef(300000), isTrue);
    });

    test('a substituted word is indicated and gets no melody advice', () {
      final take = [
        for (final w in words.take(4)) w,
        W('run', 1100, 1500, (t) => 180 + 60 * t),
      ];
      final content = analysis(
        take,
        heard: [(WordOp.match, 0), (WordOp.match, 1), (WordOp.match, 2), (WordOp.match, 3), (WordOp.substitute, 4)],
        expected: ['I', 'think', 'we', 'should', 'go'],
        probability: 0.95,
      );
      final c = compare(reference: refGo, take: synth(take, 200), content: content);
      final sub = c.of(Dimension.content).single;
      expect(sub.kind, 'substituted');
      expect(sub.words, [4]);
      expect(sub.values['heard'], 'run');
      expect(sub.confidence, greaterThan(0.8));
      expect(c.observations.where((o) => o.dimension == Dimension.melody && o.words.length == 1 && o.words.single == 4), isEmpty);
    });

    test('mostly different words stop the comparison', () {
      final take = [W('hello', 0, 400, (t) => 200), W('there', 450, 900, (t) => 190), W('go', 1000, 1400, (t) => 200)];
      final content = analysis(
        take,
        heard: [(WordOp.insert, null), (WordOp.insert, null), (WordOp.match, 4)],
        expected: ['I', 'think', 'we', 'should', 'go'],
      );
      final c = compare(reference: refGo, take: synth(take, 200), content: content);
      expect(c.verdict, Verdict.differentWords);
      expect(c.of(Dimension.melody), isEmpty);
    });
  });

  group('time map', () {
    test('is monotonic, extrapolates at slope 1 and round-trips through bytes', () {
      final m = TimeMap.fromAnchors([(0, 100), (500, 900), (400, 950), (1000, 1400)]);
      expect(m.knots, 3, reason: 'the out-of-order knot is dropped');
      expect(m.refToTake(250), 500);
      expect(m.refToTake(1200), 1600);
      expect(m.takeToRef(-100), -200);
      final back = TimeMap.fromBytes(m.toBytes());
      expect([for (final x in [0, 250, 750, 1000]) back.refToTake(x)], [100, 500, 1150, 1400]);
    });
  });

  test('results serialize without NaN', () {
    final c = against(line(scale: 0.5), baseline: 100);
    final text = '${c.metricsJson()} ${c.evidenceJson()}';
    expect(text, isNot(contains('NaN')));
    expect(Float32List(0), isEmpty);
  });
}
