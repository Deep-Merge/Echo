// What the Studio marks on a sentence, all measured from the reference
// audio: the emphasized words, the rise or fall at each group's end, and the
// pauses. Shared by the script and the melody graph so both agree.

import 'dart:math' as math;

import '../../practice/compare.dart';
import '../../practice/prosody.dart';
import 'studio_data.dart';

/// A silence at least this long between words is marked as a pause.
const pauseMinUs = 150000;

class SentenceMarks {
  SentenceMarks._(this.emphasis, this.endings, this.pausesAfter);

  /// Word indexes that carry the emphasis of their group.
  final Set<int> emphasis;

  /// Group-final word index -> semitones moved at the end (rise > 0).
  final Map<int, double> endings;

  /// Word indexes followed by a pause.
  final Set<int> pausesAfter;

  /// Only rises and falls the comparison would call one.
  String? endingAt(int word) {
    final d = endings[word];
    if (d == null) return null;
    final name = movementName(d);
    return name == 'level' ? null : name;
  }

  static final _cache = Expando<Map<int, SentenceMarks>>();

  static SentenceMarks of(StudioLesson lesson, int sentence) =>
      (_cache[lesson] ??= {})[sentence] ??= _measure(lesson.sentences[sentence], lesson.track(lesson.sentences[sentence].speakerId));

  static SentenceMarks _measure(StudioSentence s, ProsodyTrack track) {
    final emphasis = <int>{};
    final endings = <int, double>{};
    for (final g in s.groups) {
      final words = s.words.sublist(g.first, g.end);
      final top = words.length >= 2 ? measuredEmphasis(track, words) : null;
      if (top != null) {
        emphasis.add(g.first + top);
      } else if (words.length >= 6) {
        // A long group has no single emphasized word: mark its clearest
        // pitch peaks instead, so the learner still sees where it lifts.
        emphasis.addAll(_peaks(track, words).map((i) => g.first + i));
      }
      final d = measuredEnding(track, s.words[g.end - 1]);
      if (d != null) endings[g.end - 1] = d;
    }
    final pauses = <int>{
      for (var i = 0; i + 1 < s.words.length; i++)
        if (s.words[i + 1].startUs - s.words[i].endUs >= pauseMinUs) i,
    };
    return SentenceMarks._(emphasis, endings, pauses);
  }

  /// Up to two words whose pitch peak stands 1 st above both neighbours.
  static List<int> _peaks(ProsodyTrack track, List<SpokenWord> words) {
    double peak(SpokenWord w) {
      final pts = track.reliablePoints(w.startUs, w.endUs);
      return pts.isEmpty ? double.negativeInfinity : pts.map((p) => p.$2).reduce(math.max);
    }

    final v = [for (final w in words) peak(w)];
    final out = <int>[];
    for (var i = 0; i < words.length; i++) {
      final l = i > 0 ? v[i - 1] : double.negativeInfinity;
      final r = i + 1 < words.length ? v[i + 1] : double.negativeInfinity;
      final letters = words[i].text.replaceAll(RegExp(r'[^A-Za-z]'), '').length;
      if (v[i].isFinite && v[i] > l + 1.0 && v[i] > r + 1.0 && letters > 2) out.add(i);
    }
    out.sort((a, b) => v[b].compareTo(v[a]));
    return out.take(2).toList();
  }
}
