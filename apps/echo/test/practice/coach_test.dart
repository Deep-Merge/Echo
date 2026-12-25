import 'package:echo/practice/coach.dart';
import 'package:echo/practice/coach_templates.dart';
import 'package:echo/practice/compare.dart';
import 'package:flutter_test/flutter_test.dart';

Observation obs(Dimension d, String kind, {double magnitude = 0.6, double confidence = 0.8, List<int> words = const [0], Map<String, Object?> values = const {}, bool positive = false}) => Observation(
  dimension: d,
  kind: kind,
  words: words,
  refStartUs: 100,
  refEndUs: 500,
  takeStartUs: 120,
  takeEndUs: 560,
  magnitude: magnitude,
  confidence: confidence,
  values: values,
  positive: positive,
);

Comparison comparison(List<Observation> o, {double coverage = 0.9, Map<Dimension, double> dimCoverage = const {}}) => Comparison(
  verdict: Verdict.compared,
  coverage: coverage,
  observations: o,
  dimensions: {for (final d in Dimension.values) d: DimensionResult(coverage: dimCoverage[d] ?? 0.9, confidence: 0.8)},
);

const words = ['really', 'nice', 'here'];

void main() {
  test('about forty templates, each placeholder-consistent', () {
    expect(cueTemplateCount, inInclusiveRange(38, 45));
    final ids = [
      for (final v in cueTemplates.values)
        for (final t in v) t.id,
    ];
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('one cue, chosen by goal weight x magnitude x confidence', () {
    final c = comparison([
      obs(Dimension.pace, 'slower', magnitude: 0.9, values: {'percent': 30, 'articulationPercent': 28, 'pausesDiffer': false}),
      obs(Dimension.melody, 'opposite', magnitude: 0.8, values: {'word': 'here', 'ref': 'fall', 'take': 'rise'}),
    ]);
    final r = coach(c, words: words);
    expect(r.primary.templateId, startsWith('melody.opposite'));
    expect(r.primary.observation, "On ‘here’ the speaker's voice fell. Yours rose.");
    expect(r.primary.replay, ReplayAction.original);
    expect((r.primary.refStartUs, r.primary.takeStartUs), (100, 120));
    expect(r.more.single.templateId, 'pace.slower.1');
    // Interviews weigh pace higher, and a recurring pace issue counts more.
    expect(coach(c, words: words, goal: Goal.interviews, recurring: {'slower'}).primary.category, Dimension.pace);
  });

  test('low confidence and low coverage are withheld, never scored', () {
    final c = comparison(
      [
        obs(Dimension.melody, 'opposite', confidence: 0.3, values: {'word': 'here', 'ref': 'fall', 'take': 'rise'}),
        obs(Dimension.emphasis, 'emphasis_moved', values: {'word': 'nice', 'instead': 'really'}),
      ],
      dimCoverage: {Dimension.emphasis: 0.4},
    );
    final r = coach(c, words: words);
    expect(r.more, isEmpty);
    expect(r.primary.templateId, 'match.general.1');
  });

  test('limited evidence and different words explain instead of judging', () {
    expect(
      coach(
        const Comparison(verdict: Verdict.insufficientEvidence, reason: 'no_voice', coverage: 0),
        words: words,
      ).primary.templateId,
      'evidence.no_voice.1',
    );
    expect(coach(const Comparison(verdict: Verdict.differentWords, coverage: 0.2), words: words).primary.replay, ReplayAction.original);
    final untracked = coach(
      comparison([
        obs(Dimension.evidence, 'ending_untracked', magnitude: 0.5, confidence: 0.9, values: {'word': 'today'}),
      ]),
      words: words,
    );
    expect(untracked.primary.message, "I couldn't track the end of ‘today’. Replay it or record just the last phrase.");
    expect(untracked.primary.replay, ReplayAction.recordPart);
  });

  test('a strong match praises what lifted and what settled', () {
    final c = comparison([
      obs(Dimension.melody, 'match', positive: true, words: [0], values: {'word': 'really', 'ref': 'rise', 'take': 'rise'}),
      obs(Dimension.melody, 'ending_match', positive: true, words: [2], values: {'word': 'here', 'ref': 'fall', 'take': 'fall'}),
      obs(Dimension.melody, 'shape_match', positive: true, words: [0, 1, 2]),
    ]);
    final r = coach(c, words: words);
    expect(r.primary.positive, isTrue);
    expect(r.primary.message, "Your voice lifted on ‘really’ and settled on ‘here’. Try the whole line without the guide.");
  });

  test('variants rotate and fall back when a value is missing', () {
    final o = obs(Dimension.pauses, 'extra_pause', values: {'before': 'looking', 'after': 'forward', 'takeMs': 420, 'refMs': 0});
    final a = fromObservation(o, words: words, variant: 0)!, b = fromObservation(o, words: words, variant: 1)!;
    expect(a.templateId, isNot(b.templateId));
    expect(b.observation, "There's a 420 ms break after ‘looking’ that the speaker doesn't make.");
    final sparse = obs(Dimension.pauses, 'extra_pause', values: {'before': 'looking', 'after': 'forward'});
    expect(fromObservation(sparse, words: words, variant: 1)!.templateId, 'pauses.extra.1');
  });

  test('pace blames the pauses when articulation matched', () {
    final o = obs(Dimension.pace, 'slower', values: {'percent': 25, 'articulationPercent': 3, 'pausesDiffer': true});
    expect(fromObservation(o, words: words)!.observation, 'You took 25 % longer, mostly in the pauses.');
  });
}
