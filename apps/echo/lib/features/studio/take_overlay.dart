// The learner's take drawn on the original's time: its pitch runs mapped
// word by word through the comparison's time map, and the playhead while a
// take plays.

import '../../practice/prosody.dart';
import 'studio_controller.dart';

class TakeOverlay {
  const TakeOverlay({required this.runs});

  /// Voiced runs as (reference time, semitones relative to the learner).
  final List<List<(int, double)>> runs;

  /// Maps [take] into reference time through the time map, dropping what
  /// doesn't map; without a map, shifted to the unit's start.
  static TakeOverlay? of(TakeResult? take, List<SpokenWord> unitWords) {
    final track = take?.track, content = take?.content;
    if (take == null || track == null || content == null || content.heard.isEmpty) return null;
    final map = take.comparison.timeMap;
    final refStart = unitWords.first.startUs;
    final takeStart = content.heard.first.word.startUs;
    int? toRef(int t) {
      if (map == null || map.isEmpty) return refStart + (t - takeStart);
      final r = map.takeToRef(t);
      return map.isMappedRef(r) ? r : null;
    }

    final runs = <List<(int, double)>>[];
    for (final run in track.voicedRuns(0, track.timeOf(track.length))) {
      List<(int, double)>? open;
      for (final (t, st) in run) {
        final r = toRef(t);
        if (r == null) {
          open = null;
          continue;
        }
        if (open == null) runs.add(open = []);
        open.add((r, st));
      }
    }
    return TakeOverlay(runs: runs);
  }
}

/// Reference time of what is audible now, for the playhead.
int? playheadRefUs({required Slotted position, required TakeResult? take, required List<SpokenWord> unitWords}) {
  final us = position.positionUs;
  if (us == null) return null;
  if (!position.isTake) return us;
  final content = take?.content;
  if (take == null || content == null || content.heard.isEmpty) return null;
  final map = take.comparison.timeMap;
  if (map != null && !map.isEmpty) return map.takeToRef(us);
  return unitWords.first.startUs + us - content.heard.first.word.startUs;
}

/// An engine position reduced to what the graph needs.
class Slotted {
  const Slotted(this.positionUs, {this.isTake = false});
  final int? positionUs;
  final bool isTake;
}
