// A take's match with the original, as percentages a learner can read:
// overall, and for four things a native listener hears.
//
//   Clarity     the words came through: recognised, and recognised surely
//   Intonation  the melody: each word's rise or fall, the shape, the range
//   Stress      the stressed word of each thought group
//   Rhythm      word lengths, pauses and pace
//
// Built only from the comparison and the coach's cues, so it never says
// more than they measured: an aspect without evidence has no score, and an
// aspect the coach flagged can't score as a match.

import 'dart:math' as math;

import 'coach.dart';
import 'compare.dart';
import 'take_analysis.dart';

const scoreVersion = 'score-1';

enum Aspect {
  clarity('Clarity', 'Your words came through clearly'),
  intonation('Intonation', 'The melody: rises, falls and range'),
  stress('Stress', 'The stressed word of each group'),
  rhythm('Rhythm', 'Word lengths, pauses and pace');

  const Aspect(this.label, this.about);
  final String label;
  final String about;

  Set<Dimension> get dimensions => switch (this) {
    Aspect.clarity => {Dimension.content},
    Aspect.intonation => {Dimension.melody, Dimension.range},
    Aspect.stress => {Dimension.emphasis},
    Aspect.rhythm => {Dimension.rhythm, Dimension.pauses, Dimension.pace},
  };

  /// Share of the overall match.
  double get weight => switch (this) {
    Aspect.clarity => 0.3,
    Aspect.intonation => 0.3,
    Aspect.stress => 0.2,
    Aspect.rhythm => 0.2,
  };

  static Aspect? of(Dimension d) => Aspect.values.where((a) => a.dimensions.contains(d)).firstOrNull;
}

class AspectScore {
  const AspectScore(this.aspect, this.score, {this.issues = const [], this.good = const []});
  final Aspect aspect;

  /// 0–1; null when this take gave too little to judge it.
  final double? score;

  /// The coach's cues about this aspect: to fix, and that went well.
  final List<Cue> issues;
  final List<Cue> good;

  int? get percent => score == null ? null : (score! * 100).round();
}

class TakeScore {
  const TakeScore({required this.overall, required this.aspects});

  /// 0–1; null when the take couldn't be compared.
  final double? overall;
  final List<AspectScore> aspects;

  int? get percent => overall == null ? null : (overall! * 100).round();

  AspectScore operator [](Aspect a) => aspects.firstWhere((s) => s.aspect == a);

  /// A word or two for the overall match.
  String get band => switch (percent) {
    null => 'Not compared',
    >= 90 => 'Very close to the speaker',
    >= 75 => 'Close: a detail or two',
    >= 60 => 'Getting there',
    _ => 'Keep at it',
  };

  /// The best and the weakest scored aspects (null when fewer than two).
  (Aspect, Aspect)? get extremes {
    final scored = [
      for (final a in aspects)
        if (a.score != null) a,
    ]..sort((x, y) => y.score!.compareTo(x.score!));
    if (scored.length < 2 || scored.first.score == scored.last.score) return null;
    return (scored.first.aspect, scored.last.aspect);
  }
}

TakeScore scoreTake(Comparison c, Coaching coaching, {TakeAnalysis? content}) {
  final cues = [coaching.primary, ...coaching.more];
  final aspects = [
    for (final a in Aspect.values)
      () {
        final issues = [
          for (final q in cues)
            if (!q.positive && a.dimensions.contains(q.category)) q,
        ];
        final good = [
          for (final q in [coaching.primary, ...coaching.matched])
            if (q.positive && a.dimensions.contains(q.category)) q,
        ];
        if (c.verdict == Verdict.insufficientEvidence) return AspectScore(a, null, issues: issues, good: good);
        var s = _raw(a, c, content);
        if (s != null && issues.isNotEmpty) {
          // Something here was worth fixing: never a full match.
          final worst = issues.map((q) => q.source?.magnitude ?? 0.5).reduce(math.max);
          s = math.min(s, 0.85 - 0.25 * worst);
        }
        return AspectScore(a, s?.clamp(0.0, 1.0), issues: issues, good: good);
      }(),
  ];
  if (c.verdict != Verdict.compared) {
    // Different words: only clarity means anything.
    return TakeScore(overall: c.verdict == Verdict.differentWords ? aspects.first.score : null, aspects: aspects);
  }
  var sum = 0.0, weights = 0.0;
  for (final s in aspects) {
    if (s.score == null) continue;
    sum += s.score! * s.aspect.weight;
    weights += s.aspect.weight;
  }
  return TakeScore(overall: weights == 0 ? null : sum / weights, aspects: aspects);
}

double? _raw(Aspect a, Comparison c, TakeAnalysis? content) {
  num? m(Dimension d, String k) => c.dimensions[d]?.metrics[k];
  double? avg(List<(double?, double)> parts) {
    var sum = 0.0, w = 0.0;
    for (final (v, weight) in parts) {
      if (v == null || v.isNaN) continue;
      sum += v * weight;
      w += weight;
    }
    return w == 0 ? null : sum / w;
  }

  switch (a) {
    case Aspect.clarity:
      final matched = m(Dimension.content, 'matched'), expected = m(Dimension.content, 'expected');
      if (matched == null || expected == null || expected == 0) return null;
      final heard = content?.heard ?? const [];
      final probs = [for (final h in heard) h.word.probability ?? 0.85];
      final sure = probs.isEmpty ? 0.85 : probs.reduce((x, y) => x + y) / probs.length;
      return matched / expected * (0.8 + 0.2 * sure);
    case Aspect.intonation:
      final compared = m(Dimension.melody, 'wordsCompared'), agree = m(Dimension.melody, 'wordsAgree');
      final corr = m(Dimension.melody, 'correlation');
      final refSt = m(Dimension.range, 'refSt'), takeSt = m(Dimension.range, 'takeSt');
      return avg([
        (compared == null || compared == 0 ? null : agree! / compared, 0.5),
        (corr == null ? null : math.max(0.0, corr.toDouble()), 0.3),
        (refSt == null || takeSt == null || refSt < 1 ? null : math.min(refSt, takeSt) / math.max(refSt, takeSt), 0.2),
      ]);
    case Aspect.stress:
      final groups = m(Dimension.emphasis, 'groups'), agree = m(Dimension.emphasis, 'agree');
      return groups == null || groups == 0 ? null : agree! / groups;
    case Aspect.rhythm:
      final speaking = m(Dimension.pace, 'speaking');
      final refMs = m(Dimension.pauses, 'refMs'), takeMs = m(Dimension.pauses, 'takeMs');
      final pauseMax = refMs == null ? 0 : math.max(refMs, takeMs!);
      return avg([
        (speaking == null || speaking <= 0 ? null : 1 - math.min(1.0, math.log(speaking).abs() / math.ln2), 1),
        (refMs == null ? null : (pauseMax < 100 ? 1.0 : 1 - (takeMs! - refMs).abs() / pauseMax), 1),
        (c.dimensions.containsKey(Dimension.rhythm) ? 0.95 : null, 1),
      ]);
  }
}
