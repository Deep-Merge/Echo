import 'package:echo/practice/coach.dart';
import 'package:echo/practice/compare.dart';
import 'package:echo/practice/score.dart';
import 'package:flutter_test/flutter_test.dart';

import 'coach_test.dart' show obs, words;

Comparison measured(List<Observation> o, {bool emphasis = true, double speaking = 1.0, int takeMs = 300}) => Comparison(
      verdict: Verdict.compared,
      coverage: 0.9,
      observations: o,
      dimensions: {
        Dimension.content: const DimensionResult(coverage: 1, confidence: 0.9, metrics: {'matched': 3, 'expected': 3}),
        Dimension.melody: const DimensionResult(coverage: 0.9, confidence: 0.8, metrics: {'correlation': 0.9, 'wordsCompared': 3, 'wordsAgree': 3}),
        Dimension.range: const DimensionResult(coverage: 0.9, confidence: 0.8, metrics: {'refSt': 8.0, 'takeSt': 7.0}),
        if (emphasis) Dimension.emphasis: const DimensionResult(coverage: 0.9, confidence: 0.8, metrics: {'groups': 1, 'agree': 1}),
        Dimension.rhythm: const DimensionResult(coverage: 0.9, confidence: 0.8),
        Dimension.pauses: DimensionResult(coverage: 0.9, confidence: 0.8, metrics: {'boundaries': 1, 'refMs': 300, 'takeMs': takeMs}),
        Dimension.pace: DimensionResult(coverage: 0.9, confidence: 0.8, metrics: {'speaking': speaking, 'articulation': speaking}),
      },
    );

void main() {
  test('a close take scores high on every aspect', () {
    final c = measured([obs(Dimension.melody, 'shape_match', positive: true, magnitude: 0.2)]);
    final s = scoreTake(c, coach(c, words: words));
    expect(s.percent, greaterThanOrEqualTo(90));
    for (final a in s.aspects) {
      expect(a.percent, greaterThanOrEqualTo(85), reason: a.aspect.label);
      expect(a.issues, isEmpty);
    }
    expect(s.band, 'Very close to the speaker');
  });

  test('an aspect the coach flags is never a full match, and is named weakest', () {
    final c = measured([obs(Dimension.melody, 'opposite', magnitude: 0.8, values: {'word': 'here', 'ref': 'fall', 'take': 'rise'})]);
    final s = scoreTake(c, coach(c, words: words));
    expect(s[Aspect.intonation].issues, isNotEmpty);
    expect(s[Aspect.intonation].score!, lessThanOrEqualTo(0.85 - 0.25 * 0.8 + 1e-9));
    expect(s.extremes!.$2, Aspect.intonation);
    expect(s.percent, lessThan(95));
  });

  test('slower pace and longer pauses lower rhythm', () {
    final even = scoreTake(measured(const []), coach(measured(const []), words: words));
    final c = measured(const [], speaking: 1.5, takeMs: 900);
    final slow = scoreTake(c, coach(c, words: words));
    expect(slow[Aspect.rhythm].score!, lessThan(even[Aspect.rhythm].score! - 0.2));
  });

  test('without evidence an aspect has no score and stays out of the overall', () {
    final c = measured(const [], emphasis: false);
    final s = scoreTake(c, coach(c, words: words));
    expect(s[Aspect.stress].score, isNull);
    expect(s.overall, isNotNull);
    const silent = Comparison(verdict: Verdict.insufficientEvidence, reason: 'no_voice', coverage: 0);
    final none = scoreTake(silent, coach(silent, words: words));
    expect(none.overall, isNull);
    expect(none.band, 'Not compared');
  });
}
