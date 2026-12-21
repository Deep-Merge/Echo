// The comparison engine (plan §5.3, spec "Fair comparisons across voices").
//
// Gate -> anchors -> time map -> independent dimensions. Each dimension
// reports its own coverage and confidence; a metric that can't be measured
// is missing, never zero. Pitch is compared in semitones relative to each
// speaker's own baseline, so register never counts as a difference.

import 'dart:math' as math;

import 'prosody.dart';
import 'take_analysis.dart';
import 'time_map.dart';

const compareEngineVersion = 'compare-1';

enum Dimension { content, melody, range, emphasis, rhythm, pauses, pace, evidence }

enum Verdict {
  compared,

  /// Too little voiced speech to say anything (whisper, cough, very short take).
  insufficientEvidence,

  /// Fewer than half the words matched: probably a different sentence.
  differentWords,
}

/// The reference side: aligned words over the lesson's feature tracks.
class Utterance {
  const Utterance({required this.words, required this.track, this.groups = const []});
  final List<SpokenWord> words;
  final ProsodyTrack track;

  /// Thought groups as [start, end) word ranges; empty means one group.
  final List<(int, int)> groups;
}

/// One measured difference (or match), anchored to reference words.
class Observation {
  const Observation({
    required this.dimension,
    required this.kind,
    required this.words,
    required this.refStartUs,
    required this.refEndUs,
    this.takeStartUs,
    this.takeEndUs,
    required this.magnitude,
    required this.confidence,
    this.positive = false,
    this.values = const {},
  });

  final Dimension dimension;
  final String kind;

  /// Reference word indices this is about.
  final List<int> words;
  final int refStartUs;
  final int refEndUs;
  final int? takeStartUs;
  final int? takeEndUs;

  /// 0–1, normalised within the dimension.
  final double magnitude;

  /// 0–1: evidence amount × recognition certainty.
  final double confidence;

  /// A match worth praising rather than a difference to fix.
  final bool positive;
  final Map<String, Object?> values;

  Map<String, Object?> toJson() => {
        'dimension': dimension.name,
        'kind': kind,
        'words': words,
        'ref': [refStartUs, refEndUs],
        if (takeStartUs != null) 'take': [takeStartUs, takeEndUs],
        'magnitude': _r(magnitude),
        'confidence': _r(confidence),
        if (positive) 'positive': true,
        if (values.isNotEmpty) 'values': values,
      };
}

class DimensionResult {
  const DimensionResult({required this.coverage, required this.confidence, this.metrics = const {}});
  final double coverage;
  final double confidence;
  final Map<String, num> metrics;

  Map<String, Object?> toJson() => {'coverage': _r(coverage), 'confidence': _r(confidence), ...metrics.map((k, v) => MapEntry(k, v is double ? _r(v) : v))};
}

class Comparison {
  const Comparison({
    required this.verdict,
    this.reason,
    this.timeMap,
    required this.coverage,
    this.dimensions = const {},
    this.observations = const [],
  });

  final Verdict verdict;

  /// For [Verdict.insufficientEvidence]: no_speech, no_voice.
  final String? reason;
  final TimeMap? timeMap;

  /// Share of the reference's speaking time covered by matched words.
  final double coverage;
  final Map<Dimension, DimensionResult> dimensions;
  final List<Observation> observations;

  Iterable<Observation> of(Dimension d) => observations.where((o) => o.dimension == d);

  Map<String, Object?> metricsJson() => {
        'verdict': verdict.name,
        if (reason != null) 'reason': reason,
        'coverage': _r(coverage),
        for (final e in dimensions.entries) e.key.name: e.value.toJson(),
      };

  List<Map<String, Object?>> evidenceJson() => [for (final o in observations) o.toJson()];
}

double _r(double v) => (v * 1000).roundToDouble() / 1000;

// --- thresholds (versioned with compareEngineVersion) ----------------------

const _levelSt = 1.0; // |movement| below this is level
const _minWordFrames = 6; // reliable frames to call a word's direction
const _minTakeFrames = 20; // reliable voiced frames for any comparison
const _pauseUs = 150000; // silence shorter than this is a stop or a breath
const _silenceDb = 18.0; // below speech level by this much counts as silence

Comparison compare({required Utterance reference, required ProsodyTrack take, required TakeAnalysis content}) =>
    _Engine(reference, take, content).run();

class _Engine {
  _Engine(this.ref, this.track, this.content) : take = [for (final h in content.heard) h.word];

  final Utterance ref;
  final ProsodyTrack track;
  final TakeAnalysis content;
  final List<SpokenWord> take;
  final obs = <Observation>[];
  final dims = <Dimension, DimensionResult>{};
  late final List<(int, int)> pairs = content.matches;
  late final TimeMap map;

  SpokenWord r(int i) => ref.words[i];
  SpokenWord t(int j) => take[j];
  double wordConf(int j) => take[j].probability ?? 0.85;
  static double evidence(int frames, [int full = 20]) => math.min(1.0, frames / full);

  Comparison run() {
    if (take.isEmpty) return const Comparison(verdict: Verdict.insufficientEvidence, reason: 'no_speech', coverage: 0);
    var voiced = 0;
    for (final w in take) {
      for (final f in track.frames(w.startUs, w.endUs)) {
        if (track.reliable(f)) voiced++;
      }
    }
    if (voiced < _minTakeFrames) {
      return const Comparison(verdict: Verdict.insufficientEvidence, reason: 'no_voice', coverage: 0);
    }

    _content();
    final total = ref.words.fold(0, (n, w) => n + w.durationUs);
    final covered = pairs.fold(0, (n, p) => n + r(p.$1).durationUs);
    final coverage = total == 0 ? 0.0 : covered / total;
    dims[Dimension.content] = DimensionResult(
      coverage: 1,
      confidence: 1,
      metrics: {'matched': pairs.length, 'expected': ref.words.length},
    );
    if (pairs.length * 2 < ref.words.length) {
      return Comparison(verdict: Verdict.differentWords, coverage: coverage, dimensions: dims, observations: obs);
    }

    map = TimeMap.fromAnchors(
      [
        for (final (i, j) in pairs) ...[(r(i).startUs, t(j).startUs), (r(i).endUs, t(j).endUs)],
      ],
      unmapped: [
        for (var i = 0; i < ref.words.length; i++)
          if (content.expected[i].op != WordOp.match) (r(i).startUs, r(i).endUs),
      ],
    );
    _melody();
    _emphasis();
    final pauses = _pauses();
    _rhythm();
    _pace(pauses);
    return Comparison(verdict: Verdict.compared, timeMap: map, coverage: coverage, dimensions: dims, observations: obs);
  }

  // --- content ---------------------------------------------------------------

  void _content() {
    for (var i = 0; i < content.expected.length && i < ref.words.length; i++) {
      final e = content.expected[i];
      switch (e.op) {
        case WordOp.omit:
          obs.add(Observation(
            dimension: Dimension.content,
            kind: 'omitted',
            words: [i],
            refStartUs: r(i).startUs,
            refEndUs: r(i).endUs,
            magnitude: 0.6,
            confidence: 0.75,
            values: {'word': r(i).text},
          ));
        case WordOp.substitute:
          final j = e.heard!;
          obs.add(Observation(
            dimension: Dimension.content,
            kind: 'substituted',
            words: [i],
            refStartUs: r(i).startUs,
            refEndUs: r(i).endUs,
            takeStartUs: t(j).startUs,
            takeEndUs: t(j).endUs,
            magnitude: 0.6,
            // A recognition slip is not a mispronunciation: only a confident
            // hearing of a different word counts.
            confidence: wordConf(j) * 0.9,
            values: {'word': r(i).text, 'heard': t(j).text},
          ));
        default:
      }
    }
    for (var j = 0; j < content.heard.length; j++) {
      final h = content.heard[j];
      if (h.op != WordOp.repeat && h.op != WordOp.insert) continue;
      // Anchor to the nearest matched expected word, so advice names real words.
      final near = _nearestExpected(j);
      if (near == null) continue;
      obs.add(Observation(
        dimension: Dimension.content,
        kind: h.op == WordOp.repeat ? 'repeated' : 'inserted',
        words: [near],
        refStartUs: r(near).startUs,
        refEndUs: r(near).endUs,
        takeStartUs: t(j).startUs,
        takeEndUs: t(j).endUs,
        magnitude: h.op == WordOp.repeat ? 0.3 : 0.4,
        confidence: wordConf(j) * 0.8,
        values: {'word': r(near).text, 'heard': t(j).text},
      ));
    }
  }

  int? _nearestExpected(int j) {
    for (var d = 1; d < content.heard.length; d++) {
      for (final k in [j - d, j + d]) {
        if (k >= 0 && k < content.heard.length && content.heard[k].op == WordOp.match) return content.heard[k].expected;
      }
    }
    return null;
  }

  // --- melody and range -------------------------------------------------------

  static (double, int)? direction(ProsodyTrack tr, int startUs, int endUs) {
    final pts = tr.reliablePoints(startUs, endUs);
    if (pts.length < _minWordFrames) return null;
    final k = math.max(2, pts.length ~/ 3);
    final first = percentile([for (final p in pts.take(k)) p.$2], 50);
    final last = percentile([for (final p in pts.skip(pts.length - k)) p.$2], 50);
    return (last - first, pts.length);
  }

  /// Movement of the last reliable voiced nucleus of [w] and what follows it.
  /// Unvoiced frames carry no pitch, so a final voiceless consonant can't
  /// read as a fall.
  static (double, int)? ending(ProsodyTrack tr, SpokenWord w) {
    for (final s in w.syllablesOrWhole.reversed) {
      final d = direction(tr, s.startUs, w.endUs);
      if (d != null) return d;
    }
    return direction(tr, w.startUs, w.endUs);
  }

  static String dirName(double d) => d >= _levelSt ? 'rise' : (d <= -_levelSt ? 'fall' : 'level');

  void _melody() {
    // The phrase ending: the last reference word with a measurable melody.
    int? endWord;
    for (var i = ref.words.length - 1; i >= 0; i--) {
      if (ending(ref.track, r(i)) != null) {
        endWord = i;
        break;
      }
    }

    var compared = 0, agree = 0, refVoicedWords = 0;
    final confs = <double>[];
    for (final (i, j) in pairs) {
      final isEnd = i == endWord;
      final rd = isEnd ? ending(ref.track, r(i)) : direction(ref.track, r(i).startUs, r(i).endUs);
      if (rd == null) continue;
      refVoicedWords++;
      final td = isEnd ? ending(track, t(j)) : direction(track, t(j).startUs, t(j).endUs);
      if (td == null) {
        if (isEnd) {
          obs.add(Observation(
            dimension: Dimension.evidence,
            kind: 'ending_untracked',
            words: [i],
            refStartUs: r(i).startUs,
            refEndUs: r(i).endUs,
            takeStartUs: t(j).startUs,
            takeEndUs: t(j).endUs,
            magnitude: 0.5,
            confidence: 0.9,
            values: {'word': r(i).text},
          ));
        }
        continue;
      }
      compared++;
      final (a, na) = rd;
      final (b, nb) = td;
      final conf = math.min(evidence(na, 12), evidence(nb, 12)) * wordConf(j);
      confs.add(conf);
      Observation diff(String kind, double magnitude, {bool positive = false}) => Observation(
            dimension: Dimension.melody,
            kind: isEnd ? 'ending_$kind' : kind,
            words: [i],
            refStartUs: r(i).startUs,
            refEndUs: r(i).endUs,
            takeStartUs: t(j).startUs,
            takeEndUs: t(j).endUs,
            magnitude: math.min(1.0, isEnd ? magnitude * 1.25 : magnitude),
            confidence: conf,
            positive: positive,
            values: {'word': r(i).text, 'ref': dirName(a), 'take': dirName(b), 'refSt': _r(a), 'takeSt': _r(b)},
          );
      // A small movement the right way is the right direction with less range
      // (spec §11 item 2); only near-stillness reads as flat.
      if (a.abs() >= 1.5 && b.abs() >= _levelSt && a.sign != b.sign) {
        obs.add(diff('opposite', (a.abs() + b.abs()) / 8));
      } else if (a.abs() >= 2 && (b.abs() < 0.5 || a.sign != b.sign)) {
        obs.add(diff('flatter', (a.abs() - b.abs()) / 6));
      } else if (a.abs() >= 2 && b.abs() < 0.5 * a.abs()) {
        agree++;
        obs.add(diff('smaller_move', (a.abs() - b.abs()) / 8));
      } else {
        agree++;
        if (a.abs() >= 1.5) obs.add(diff('match', isEnd ? 0.5 : 0.3, positive: true));
      }
    }

    // Whole-phrase shape over jointly reliable frames, through the time map.
    final rs = <double>[], ts = <double>[], refAll = <double>[], takeAll = <double>[];
    var refReliable = 0;
    for (final (i, j) in pairs) {
      for (final f in ref.track.frames(r(i).startUs, r(i).endUs)) {
        if (!ref.track.reliable(f)) continue;
        refReliable++;
        final st = ref.track.semitones(f);
        refAll.add(st);
        final g = track.frameAt(map.refToTake(ref.track.timeOf(f)));
        if (track.reliable(g)) {
          rs.add(st);
          ts.add(track.semitones(g));
        }
      }
      for (final p in track.reliablePoints(t(j).startUs, t(j).endUs)) {
        takeAll.add(p.$2);
      }
    }
    if (refReliable == 0 || rs.length < _minTakeFrames) return;
    final coverage = rs.length / refReliable;
    final corr = correlation(rs, ts);
    final refRange = percentile(refAll, 90) - percentile(refAll, 10);
    final takeRange = percentile(takeAll, 90) - percentile(takeAll, 10);
    final conf = evidence(rs.length, 60) * mean(confs.isEmpty ? [0.8] : confs);
    final (s0, s1) = (r(pairs.first.$1).startUs, r(pairs.last.$1).endUs);
    final (k0, k1) = (t(pairs.first.$2).startUs, t(pairs.last.$2).endUs);
    Observation phrase(Dimension d, String kind, double magnitude, {bool positive = false}) => Observation(
          dimension: d,
          kind: kind,
          words: [for (final p in pairs) p.$1],
          refStartUs: s0,
          refEndUs: s1,
          takeStartUs: k0,
          takeEndUs: k1,
          magnitude: math.min(1.0, magnitude),
          confidence: conf,
          positive: positive,
          values: {'refRange': _r(refRange), 'takeRange': _r(takeRange), if (!corr.isNaN) 'correlation': _r(corr)},
        );

    final monotone = takeRange < 1.5 && refRange >= 3.5;
    if (monotone) {
      obs.add(phrase(Dimension.melody, 'monotone', (refRange - takeRange) / 6));
    } else if (!corr.isNaN && corr <= -0.3) {
      obs.add(phrase(Dimension.melody, 'inverted', (1 - corr) / 2));
    } else if (!corr.isNaN && corr >= 0.6) {
      obs.add(phrase(Dimension.melody, 'shape_match', corr, positive: true));
    }
    if (!monotone && refRange >= 3 && takeRange < 0.7 * refRange && refRange - takeRange >= 2) {
      obs.add(phrase(Dimension.range, 'narrower_range', (refRange - takeRange) / 6));
    } else if (takeRange > 1.4 * refRange && takeRange - refRange >= 2.5) {
      obs.add(phrase(Dimension.range, 'wider_range', (takeRange - refRange) / 6));
    }

    dims[Dimension.melody] = DimensionResult(
      coverage: coverage,
      confidence: conf,
      metrics: {
        if (!corr.isNaN) 'correlation': corr,
        'wordsCompared': compared,
        'wordsAgree': agree,
        'refVoicedWords': refVoicedWords,
      },
    );
    dims[Dimension.range] = DimensionResult(
      coverage: coverage,
      confidence: conf,
      metrics: {'refSt': refRange, 'takeSt': takeRange},
    );
  }

  // --- emphasis ---------------------------------------------------------------

  /// Most prominent word per side of a group: pitch peak, syllable length and
  /// energy, z-scored within the group. Energy only counts alongside pitch or
  /// length: loudness alone can't establish stress.
  static (int, double)? topWord(ProsodyTrack tr, List<(int, SpokenWord)> words) {
    final feats = <(int, double, double, double)>[]; // word, pitch, dur, energy
    for (final (k, w) in words) {
      for (final s in w.syllablesOrWhole) {
        final pts = tr.reliablePoints(s.startUs, s.endUs);
        final pitch = pts.isEmpty ? double.nan : pts.map((p) => p.$2).reduce(math.max);
        final energy = mean([for (final f in tr.frames(s.startUs, s.endUs)) tr.intensityDb[f].toDouble()]);
        feats.add((k, pitch, (s.endUs - s.startUs) / 1000.0, energy));
      }
    }
    if (feats.length < 3) return null;
    List<double> z(Iterable<double> v) {
      final list = v.toList();
      final ok = list.where((x) => !x.isNaN).toList();
      final m = mean(ok);
      final sd = ok.length < 2 ? 0.0 : math.sqrt(mean(ok.map((x) => (x - m) * (x - m))));
      return [for (final x in list) x.isNaN || sd < 1e-6 ? 0.0 : (x - m) / sd];
    }

    final zp = z(feats.map((f) => f.$2)), zd = z(feats.map((f) => f.$3)), ze = z(feats.map((f) => f.$4));
    final best = <int, double>{};
    for (var n = 0; n < feats.length; n++) {
      final carried = zp[n] > 0.3 || zd[n] > 0.3;
      final score = math.max(0.0, zp[n]) + math.max(0.0, zd[n]) + (carried ? 0.5 * math.max(0.0, ze[n]) : 0.0);
      best[feats[n].$1] = math.max(best[feats[n].$1] ?? 0, score);
    }
    final ranked = best.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (ranked.length < 2) return null;
    return (ranked[0].key, ranked[0].value - ranked[1].value);
  }

  void _emphasis() {
    final groups = ref.groups.isEmpty ? [(0, ref.words.length)] : ref.groups;
    var judged = 0, agree = 0, eligible = 0;
    final confs = <double>[];
    for (final (a, b) in groups) {
      final inGroup = [for (final p in pairs) if (p.$1 >= a && p.$1 < b) p];
      if (b - a >= 2) eligible++;
      if (inGroup.length < 2) continue;
      final rt = topWord(ref.track, [for (final (i, _) in inGroup) (i, r(i))]);
      final tt = topWord(track, [for (final (i, j) in inGroup) (i, t(j))]);
      if (rt == null || tt == null || rt.$2 < 0.6) continue; // no clear reference emphasis to follow
      judged++;
      final (ri, rm) = rt;
      final (ti, tm) = tt;
      final j = inGroup.firstWhere((p) => p.$1 == ti).$2;
      final conf = math.min(1.0, rm / 1.5) * math.min(1.0, 0.4 + tm) * wordConf(j);
      confs.add(conf);
      if (ti == ri) {
        agree++;
        obs.add(Observation(
          dimension: Dimension.emphasis,
          kind: 'emphasis_match',
          words: [ri],
          refStartUs: r(ri).startUs,
          refEndUs: r(ri).endUs,
          takeStartUs: t(j).startUs,
          takeEndUs: t(j).endUs,
          magnitude: 0.5,
          confidence: conf,
          positive: true,
          values: {'word': r(ri).text},
        ));
      } else if (tm >= 0.6) {
        final rj = inGroup.firstWhere((p) => p.$1 == ri).$2;
        obs.add(Observation(
          dimension: Dimension.emphasis,
          kind: 'emphasis_moved',
          words: [ri, ti],
          refStartUs: math.min(r(ri).startUs, r(ti).startUs),
          refEndUs: math.max(r(ri).endUs, r(ti).endUs),
          takeStartUs: math.min(t(rj).startUs, t(j).startUs),
          takeEndUs: math.max(t(rj).endUs, t(j).endUs),
          magnitude: math.min(1.0, (rm + tm) / 3),
          confidence: conf,
          values: {'word': r(ri).text, 'instead': r(ti).text},
        ));
      } else {
        final rj = inGroup.firstWhere((p) => p.$1 == ri).$2;
        obs.add(Observation(
          dimension: Dimension.emphasis,
          kind: 'emphasis_weak',
          words: [ri],
          refStartUs: r(ri).startUs,
          refEndUs: r(ri).endUs,
          takeStartUs: t(rj).startUs,
          takeEndUs: t(rj).endUs,
          magnitude: math.min(1.0, rm / 2),
          confidence: conf * 0.8,
          values: {'word': r(ri).text},
        ));
      }
    }
    if (judged > 0) {
      dims[Dimension.emphasis] = DimensionResult(
        coverage: eligible == 0 ? 0 : judged / eligible,
        confidence: mean(confs),
        metrics: {'groups': judged, 'agree': agree},
      );
    }
  }

  // --- pauses, rhythm, pace ---------------------------------------------------

  static double speechLevel(ProsodyTrack tr, Iterable<SpokenWord> words) => percentile([
        for (final w in words)
          for (final f in tr.frames(w.startUs, w.endUs)) tr.intensityDb[f].toDouble(),
      ], 90);

  /// Longest silent stretch in [s, e] (widened slightly: word edges from
  /// alignment can sit inside the silence).
  static (int, int)? silence(ProsodyTrack tr, int s, int e, double level) {
    int? runStart, bestStart, bestEnd;
    var best = 0;
    for (final f in tr.frames(s - 40000, e + 40000)) {
      if (tr.intensityDb[f] < level - _silenceDb && !tr.voiced(f)) {
        runStart ??= tr.timeOf(f);
        final len = tr.timeOf(f) + tr.hopUs - runStart;
        if (len > best) (best, bestStart, bestEnd) = (len, runStart, tr.timeOf(f) + tr.hopUs);
      } else {
        runStart = null;
      }
    }
    return bestStart == null ? null : (bestStart, bestEnd!);
  }

  /// Returns the summed pause lengths (reference, take) at compared boundaries.
  (int, int) _pauses() {
    final refLevel = speechLevel(ref.track, ref.words), takeLevel = speechLevel(track, take);
    var evaluated = 0, refSum = 0, takeSum = 0;
    int len((int, int)? s) => s == null ? 0 : s.$2 - s.$1;
    for (var i = 0; i + 1 < ref.words.length; i++) {
      final e0 = content.expected[i], e1 = content.expected[i + 1];
      if (e0.op != WordOp.match || e1.op != WordOp.match || e1.heard != e0.heard! + 1) continue;
      final j = e0.heard!;
      evaluated++;
      final rs = silence(ref.track, r(i).endUs, r(i + 1).startUs, refLevel);
      final ts = silence(track, t(j).endUs, t(j + 1).startUs, takeLevel);
      final rp = len(rs) >= _pauseUs ? len(rs) : 0;
      final tp = len(ts) >= _pauseUs ? len(ts) : 0;
      refSum += rp;
      takeSum += tp;
      Observation at(String kind, double magnitude) => Observation(
            dimension: Dimension.pauses,
            kind: kind,
            words: [i, i + 1],
            refStartUs: rs?.$1 ?? r(i).endUs,
            refEndUs: rs?.$2 ?? r(i + 1).startUs,
            takeStartUs: ts?.$1 ?? t(j).endUs,
            takeEndUs: ts?.$2 ?? t(j + 1).startUs,
            magnitude: math.min(1.0, magnitude),
            confidence: math.min(wordConf(j), wordConf(j + 1)),
            values: {'before': r(i).text, 'after': r(i + 1).text, 'refMs': rp ~/ 1000, 'takeMs': tp ~/ 1000},
          );
      if (tp >= 200000 && rp == 0) {
        obs.add(at('extra_pause', tp / 600000));
      } else if (rp >= 250000 && tp == 0) {
        obs.add(at('missing_pause', rp / 600000));
      } else if (rp > 0 && tp > 0 && (tp - rp).abs() >= 300000 && math.max(tp, rp) >= 2 * math.min(tp, rp)) {
        obs.add(at(tp > rp ? 'longer_pause' : 'shorter_pause', (tp - rp).abs() / 800000));
      }
    }
    if (ref.words.length > 1) {
      dims[Dimension.pauses] = DimensionResult(
        coverage: evaluated / (ref.words.length - 1),
        confidence: evaluated == 0 ? 0 : 0.85,
        metrics: {'boundaries': evaluated, 'refMs': refSum ~/ 1000, 'takeMs': takeSum ~/ 1000},
      );
    }
    return (refSum, takeSum);
  }

  void _rhythm() {
    final usable = [
      for (final (i, j) in pairs)
        if (r(i).durationUs >= 120000 && t(j).durationUs >= 60000) (i, j),
    ];
    if (usable.length < 3) return;
    final g = usable.fold(0, (n, p) => n + t(p.$2).durationUs) / usable.fold(0, (n, p) => n + r(p.$1).durationUs);
    (int, int, double)? worst;
    for (final (i, j) in usable) {
      final ratio = t(j).durationUs / r(i).durationUs / g;
      if (worst == null || math.log(ratio).abs() > math.log(worst.$3).abs()) worst = (i, j, ratio);
    }
    final (i, j, ratio) = worst!;
    if (math.log(ratio).abs() >= math.log(1.6)) {
      obs.add(Observation(
        dimension: Dimension.rhythm,
        kind: ratio > 1 ? 'stretched' : 'compressed',
        words: [i],
        refStartUs: r(i).startUs,
        refEndUs: r(i).endUs,
        takeStartUs: t(j).startUs,
        takeEndUs: t(j).endUs,
        magnitude: math.min(1.0, math.log(ratio).abs() / math.log(3)),
        confidence: wordConf(j) * 0.85,
        values: {'word': r(i).text, 'ratio': _r(ratio)},
      ));
    }
    dims[Dimension.rhythm] = DimensionResult(
      coverage: usable.length / ref.words.length,
      confidence: 0.8,
      metrics: {'tempo': g, 'words': usable.length},
    );
  }

  void _pace((int, int) pauses) {
    if (pairs.length < 2) return;
    final refSpan = r(pairs.last.$1).endUs - r(pairs.first.$1).startUs;
    final takeSpan = t(pairs.last.$2).endUs - t(pairs.first.$2).startUs;
    if (refSpan < 400000 || takeSpan <= 0) return;
    final speaking = takeSpan / refSpan;
    final articulation = (takeSpan - pauses.$2) / math.max(1, refSpan - pauses.$1);
    dims[Dimension.pace] = DimensionResult(
      coverage: pairs.length / ref.words.length,
      confidence: 0.9,
      metrics: {'speaking': speaking, 'articulation': articulation},
    );
    if (speaking >= 1.15 || speaking <= 0.87) {
      obs.add(Observation(
        dimension: Dimension.pace,
        kind: speaking > 1 ? 'slower' : 'faster',
        words: [for (final p in pairs) p.$1],
        refStartUs: r(pairs.first.$1).startUs,
        refEndUs: r(pairs.last.$1).endUs,
        takeStartUs: t(pairs.first.$2).startUs,
        takeEndUs: t(pairs.last.$2).endUs,
        magnitude: math.min(1.0, math.log(speaking).abs() / math.log(1.6)),
        confidence: 0.9,
        values: {
          'percent': ((speaking - 1).abs() * 100).round(),
          'articulationPercent': ((articulation - 1).abs() * 100).round(),
          'pausesDiffer': (articulation - 1).abs() < 0.1,
        },
      ));
    }
  }
}

// --- measures the Studio draws ------------------------------------------------

/// Pitch movement over [startUs, endUs) in semitones (late third minus early
/// third of reliable voiced frames); null without enough voicing.
double? measuredMovement(ProsodyTrack track, int startUs, int endUs) => _Engine.direction(track, startUs, endUs)?.$1;

/// The movement at the end of [word], from its last voiced syllable on.
double? measuredEnding(ProsodyTrack track, SpokenWord word) => _Engine.ending(track, word)?.$1;

/// 'rise', 'fall' or 'level'.
String movementName(double semitones) => _Engine.dirName(semitones);

/// Index into [words] of the clearly most prominent word, or null when no
/// word stands out (or there is too little to judge).
int? measuredEmphasis(ProsodyTrack track, List<SpokenWord> words) {
  final top = _Engine.topWord(track, [for (var i = 0; i < words.length; i++) (i, words[i])]);
  return top == null || top.$2 < 0.6 ? null : top.$1;
}
