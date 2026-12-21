// Coaching rule engine (plan §6.4): one teachable difference per take,
// chosen by goal weight × magnitude × confidence × recurrence, from
// observations that clear the confidence and coverage bars.

import 'coach_templates.dart';
import 'compare.dart';

const minCueConfidence = 0.55;
const minDimensionCoverage = 0.6;

enum ReplayAction {
  /// Play the reference span.
  original,

  /// Play the reference span, then the learner's.
  compare,

  /// Record just the indicated part.
  recordPart,

  /// Try the whole line again.
  retry,
}

/// What the learner works on; profiles.goal.
enum Goal { meetings, interviews, everyday, basics }

const _weights = <Goal, Map<Dimension, double>>{
  Goal.meetings: {
    Dimension.melody: 1.0, Dimension.emphasis: 1.0, Dimension.pauses: 1.0, Dimension.range: 0.8, //
    Dimension.rhythm: 0.8, Dimension.pace: 0.7, Dimension.content: 0.9, Dimension.evidence: 0.5,
  },
  Goal.interviews: {
    Dimension.emphasis: 1.0, Dimension.melody: 0.9, Dimension.pace: 0.9, Dimension.pauses: 0.9, //
    Dimension.range: 0.8, Dimension.rhythm: 0.8, Dimension.content: 0.9, Dimension.evidence: 0.5,
  },
  Goal.everyday: {
    Dimension.melody: 1.0, Dimension.rhythm: 1.0, Dimension.pauses: 0.9, Dimension.emphasis: 0.9, //
    Dimension.range: 0.8, Dimension.pace: 0.6, Dimension.content: 0.8, Dimension.evidence: 0.5,
  },
  Goal.basics: {
    Dimension.content: 1.0, Dimension.emphasis: 1.0, Dimension.melody: 0.8, Dimension.rhythm: 0.8, //
    Dimension.pauses: 0.7, Dimension.range: 0.6, Dimension.pace: 0.5, Dimension.evidence: 0.5,
  },
};

Goal goalFromName(String? name) => Goal.values.asNameMap()[name] ?? Goal.meetings;

/// Observation kind per template family ('melody.opposite' -> 'opposite'),
/// for counting recurring feedback from stored template ids.
final Map<String, String> templateFamilies = {
  for (final e in cueTemplates.entries)
    for (final t in e.value) templateFamily(t.id): e.key,
};

String templateFamily(String templateId) => templateId.substring(0, templateId.lastIndexOf('.'));

class Cue {
  const Cue({
    required this.templateId,
    required this.category,
    required this.words,
    required this.refStartUs,
    required this.refEndUs,
    this.takeStartUs,
    this.takeEndUs,
    required this.confidence,
    required this.observation,
    required this.exercise,
    required this.replay,
    this.positive = false,
    this.source,
  });

  final String templateId;
  final Dimension category;

  /// Reference words the cue is about, as spoken text.
  final List<String> words;
  final int refStartUs;
  final int refEndUs;
  final int? takeStartUs;
  final int? takeEndUs;
  final double confidence;
  final String observation;
  final String exercise;
  final ReplayAction replay;
  final bool positive;
  final Observation? source;

  String get message => '$observation $exercise';
}

class Coaching {
  const Coaching({required this.primary, this.more = const [], this.matched = const []});

  /// The one thing to work on next (or the praise, when nothing needs work).
  final Cue primary;

  /// Other differences that cleared the bars, best first.
  final List<Cue> more;

  /// What went well.
  final List<Cue> matched;
}

double priority(Observation o, Goal goal, {Set<String> recurring = const {}}) =>
    (_weights[goal]![o.dimension] ?? 0.5) * o.magnitude * o.confidence * (recurring.contains(o.kind) ? 1.25 : 1.0);

/// Picks the cue for a take. [words] are the reference words' texts;
/// [variant] rotates wording between attempts; [recurring] holds kinds seen
/// in at least two sessions; [approximate] means the take's words were not
/// recognised, so word-level advice is withheld.
Coaching coach(
  Comparison c, {
  required List<String> words,
  Goal goal = Goal.meetings,
  Set<String> recurring = const {},
  int variant = 0,
  bool approximate = false,
}) {
  Cue whole(String kind, {Map<String, Object?> values = const {}, ReplayAction replay = ReplayAction.retry}) =>
      _cue(kind, Dimension.evidence, const [], words: words, values: values, variant: variant, replay: replay, confidence: 1)!;

  switch (c.verdict) {
    case Verdict.insufficientEvidence:
      return Coaching(primary: whole(c.reason ?? 'no_voice'));
    case Verdict.differentWords:
      return Coaching(primary: whole('different_words', replay: ReplayAction.original));
    case Verdict.compared:
  }

  bool covered(Observation o) =>
      o.dimension == Dimension.content ||
      o.dimension == Dimension.evidence ||
      (c.dimensions[o.dimension]?.coverage ?? 0) >= minDimensionCoverage;

  // Without verified words, only whole-phrase observations are supported.
  bool supported(Observation o) =>
      !approximate || (o.dimension != Dimension.content && (o.words.length > 1 || o.dimension == Dimension.range || o.dimension == Dimension.pace));

  final candidates = [
    for (final o in c.observations)
      if (!o.positive && o.confidence >= minCueConfidence && covered(o) && supported(o)) o,
  ]..sort((a, b) => priority(b, goal, recurring: recurring).compareTo(priority(a, goal, recurring: recurring)));

  final cues = [for (final o in candidates) ?fromObservation(o, words: words, variant: variant)];
  final matched = approximate ? <Cue>[] : _matches(c, words, variant);

  if (cues.isNotEmpty) return Coaching(primary: cues.first, more: cues.skip(1).toList(), matched: matched);
  if (c.coverage < minDimensionCoverage) return Coaching(primary: whole('low_coverage'), matched: matched);
  if (matched.isNotEmpty) return Coaching(primary: matched.first, matched: matched.skip(1).toList());
  return Coaching(primary: whole('general_match'));
}

Cue? fromObservation(Observation o, {required List<String> words, int variant = 0}) {
  final replay = switch (o.dimension) {
    Dimension.pauses || Dimension.pace || Dimension.range => ReplayAction.compare,
    Dimension.evidence => ReplayAction.recordPart,
    _ => ReplayAction.original,
  };
  final kind = o.kind == 'slower' && o.values['pausesDiffer'] == true ? 'slower_pauses' : o.kind;
  return _cue(kind, o.dimension, o.words,
      words: words, values: o.values, variant: variant, replay: replay, confidence: o.confidence, source: o);
}

List<Cue> _matches(Comparison c, List<String> words, int variant) {
  final out = <Cue>[];
  final positives = c.observations.where((o) => o.positive && o.confidence >= minCueConfidence).toList();
  // "Your voice lifted on X and settled on Y": a matched rise, then a matched fall at the end.
  final end = positives.where((o) => o.kind == 'ending_match' && o.values['ref'] == 'fall').firstOrNull;
  final lift = end == null
      ? null
      : positives.where((o) => o.kind == 'match' && o.values['ref'] == 'rise' && o.words.single < end.words.single).lastOrNull;
  if (end != null && lift != null) {
    final cue = _cue('lift_settle', Dimension.melody, [lift.words.single, end.words.single],
        words: words,
        values: {'lift': words[lift.words.single], 'settle': words[end.words.single]},
        variant: variant,
        replay: ReplayAction.retry,
        confidence: end.confidence,
        positive: true,
        refSpan: (lift.refStartUs, end.refEndUs));
    if (cue != null) out.add(cue);
  }
  for (final kind in ['ending_match', 'emphasis_match', 'shape_match']) {
    for (final o in positives.where((o) => o.kind == kind)) {
      final cue = _cue(kind, o.dimension, o.words,
          words: words, values: o.values, variant: variant, replay: ReplayAction.retry, confidence: o.confidence, positive: true, source: o);
      if (cue != null) out.add(cue);
    }
  }
  return out;
}

const _verbs = {'rise': 'rose', 'fall': 'fell', 'level': 'stayed level'};
const _nouns = {'rise': 'rise', 'fall': 'fall', 'level': 'level tone'};
const _adjs = {'rise': 'rising', 'fall': 'falling', 'level': 'level'};
const _infinitives = {'rise': 'rise', 'fall': 'fall', 'level': 'stay level'};

Cue? _cue(
  String kind,
  Dimension dimension,
  List<int> indices, {
  required List<String> words,
  required Map<String, Object?> values,
  required int variant,
  required ReplayAction replay,
  required double confidence,
  bool positive = false,
  Observation? source,
  (int, int)? refSpan,
}) {
  final variants = cueTemplates[kind];
  if (variants == null || variants.isEmpty) return null;
  final ref = values['ref'] as String?, take = values['take'] as String?;
  final fill = <String, String>{
    for (final e in values.entries)
      if (e.value != null)
        e.key: switch (e.value) {
          final double d => d.toStringAsFixed(1),
          final String w => bareWord(w),
          final v => '$v',
        },
    if (ref != null) ...{
      'refVerb': _verbs[ref]!,
      'refNoun': _nouns[ref]!,
      'refAdj': _adjs[ref]!,
      'refInfinitive': _infinitives[ref]!,
      // Same direction, smaller: name the reference's direction.
      'takeVerbSame': _verbs[ref]!,
    },
    if (take != null) 'takeVerb': _verbs[take]!,
  };
  for (var k = 0; k < variants.length; k++) {
    final t = variants[(variant + k) % variants.length];
    final observation = _fill(t.observation, fill), exercise = _fill(t.exercise, fill);
    if (observation == null || exercise == null) continue;
    return Cue(
      templateId: t.id,
      category: dimension,
      words: [for (final i in indices) if (i >= 0 && i < words.length) bareWord(words[i])],
      refStartUs: refSpan?.$1 ?? source?.refStartUs ?? 0,
      refEndUs: refSpan?.$2 ?? source?.refEndUs ?? 0,
      takeStartUs: source?.takeStartUs,
      takeEndUs: source?.takeEndUs,
      confidence: confidence,
      observation: observation,
      exercise: exercise,
      replay: replay,
      positive: positive,
      source: source,
    );
  }
  return null;
}

/// A word as quoted in a cue: "morning," -> "morning" (apostrophes kept).
String bareWord(String w) => w.replaceAll(_edges, '');
final _edges = RegExp(r"^[^\w']+|[^\w']+$");

final _placeholder = RegExp(r'\{(\w+)\}');

String? _fill(String template, Map<String, String> values) {
  var missing = false;
  final out = template.replaceAllMapped(_placeholder, (m) {
    final v = values[m[1]];
    if (v == null) missing = true;
    return v ?? '';
  });
  return missing ? null : out;
}
