import 'dart:math' as math;
import 'dart:ui';

import '../../practice/prosody.dart';

/// One wrapped line of the stage: words [first, end) on a shared time scale.
class StageRow {
  const StageRow(this.first, this.end, this.t0, this.t1);
  final int first;
  final int end;

  /// The reference time this row shows: from just before its first word to
  /// just after its last, split at mid-pause with the neighbouring rows, so
  /// no stretch of audio is drawn on two rows.
  final int t0;
  final int t1;
}

/// Where a word sits: its spoken interval on the axis, and its label.
class WordBox {
  const WordBox(this.index, this.row, this.x0, this.x1, this.label);
  final int index;
  final int row;
  final double x0;
  final double x1;

  /// Label rectangle within the row's word lane (top = 0).
  final Rect label;
}

/// Words laid out at their spoken intervals, wrapped into rows at group
/// boundaries. Labels sit centred over their words; when enlarged text
/// would push a label off its word, the time scale widens (and the stage
/// wraps more) rather than letting a label drift over a neighbour's curve.
class StageLayout {
  StageLayout._(this.rows, this.words, this.width, this.pxPerSec, this.inset);

  final List<StageRow> rows;
  final List<WordBox> words;
  final double width;
  final double pxPerSec;
  final double inset;

  static const leadUs = 90000;
  static const labelGap = 8.0;

  double xOf(int row, int us) => inset + (us - rows[row].t0) * pxPerSec / 1e6;
  int timeAt(int row, double x) => rows[row].t0 + ((x - inset) / pxPerSec * 1e6).round();

  /// The row showing reference time [us], or null when it falls outside.
  int? rowOf(int us) {
    for (var r = 0; r < rows.length; r++) {
      if (us >= rows[r].t0 && us < rows[r].t1) return r;
    }
    return null;
  }

  static StageLayout compute({
    required List<SpokenWord> words,
    required List<(int, int)> groups,
    required double width,
    required double Function(String text) labelWidth,
    double labelHeight = 24,
    double zoom = 1,
    double? basePxPerSec,
    double inset = 16,
  }) {
    final usable = math.max(120.0, width - 2 * inset);
    final widths = [for (final w in words) labelWidth(w.text)];
    // By default a sentence fills the width, within a readable range.
    final totalSec = words.isEmpty ? 1.0 : (words.last.endUs - words.first.startUs + 2 * leadUs) / 1e6;
    var pps = (basePxPerSec ?? (usable / totalSec).clamp(200.0, 520.0)) * zoom;
    // Labels need at least their own width over a typical word.
    final needs = [
      for (var i = 0; i < words.length; i++) (widths[i] + labelGap) / math.max(0.08, words[i].durationUs / 1e6),
    ]..sort();
    if (needs.isNotEmpty) pps = math.max(pps, needs[needs.length ~/ 2]);
    // Never so wide that the longest word, with its lead-in, outgrows a row.
    final longest = words.fold(0, (m, w) => math.max(m, w.durationUs));
    final maxPps = usable / ((longest + 2 * leadUs) / 1e6);
    pps = math.min(pps, maxPps);

    for (var attempt = 0; attempt < 16; attempt++) {
      final layout = _place(words, groups, widths, usable, pps, inset, labelHeight);
      if (layout != null) return StageLayout._(layout.$1, layout.$2, width, pps, inset);
      if (pps >= maxPps) break;
      pps = math.min(pps * 1.15, maxPps);
    }
    final layout = _place(words, groups, widths, usable, pps, inset, labelHeight, force: true)!;
    return StageLayout._(layout.$1, layout.$2, width, pps, inset);
  }

  static (List<StageRow>, List<WordBox>)? _place(
    List<SpokenWord> words,
    List<(int, int)> groups,
    List<double> widths,
    double usable,
    double pps,
    double inset,
    double labelHeight, {
    bool force = false,
  }) {
    final spanUs = (usable / pps * 1e6).floor();
    // Break units: groups; a group too long for a row is split into even
    // parts (not filled greedily, which can leave one word on its own row).
    final units = <(int, int)>[];
    int spanOf(int a, int b) => words[b - 1].endUs - words[a].startUs + leadUs * 2;
    for (final (a, b) in groups.isEmpty ? [(0, words.length)] : groups) {
      if (spanOf(a, b) <= spanUs) {
        units.add((a, b));
        continue;
      }
      List<(int, int)>? parts;
      for (var k = (spanOf(a, b) / spanUs).ceil(); k <= b - a && parts == null; k++) {
        final target = (words[b - 1].endUs - words[a].startUs) / k;
        final cut = <(int, int)>[];
        var s = a;
        for (var i = a + 1; i < b && cut.length < k - 1; i++) {
          // Break before the word whose middle passes the next even mark.
          if ((words[i].startUs + words[i].endUs) / 2 - words[a].startUs >= target * (cut.length + 1)) {
            cut.add((s, i));
            s = i;
          }
        }
        cut.add((s, b));
        if (cut.every((u) => spanOf(u.$1, u.$2) <= spanUs)) parts = cut;
      }
      if (parts == null) {
        // A single word longer than a row: greedy, as a last resort.
        parts = [];
        var s = a;
        for (var i = a + 1; i < b; i++) {
          if (spanOf(s, i + 1) > spanUs) {
            parts.add((s, i));
            s = i;
          }
        }
        parts.add((s, b));
      }
      units.addAll(parts);
    }
    final spans = <(int, int)>[];
    var first = units.first.$1, end = units.first.$2;
    void close() => spans.add((first, end));

    for (final (a, b) in units.skip(1)) {
      if (words[b - 1].endUs - words[first].startUs + leadUs * 2 > spanUs) {
        close();
        first = a;
      }
      end = b;
    }
    close();
    final rows = <StageRow>[];
    for (var k = 0; k < spans.length; k++) {
      final (a, b) = spans[k];
      var t0 = words[a].startUs - leadUs, t1 = math.min(words[b - 1].endUs + leadUs, t0 + spanUs);
      if (k > 0) t0 = math.max(t0, (words[a - 1].endUs + words[a].startUs) ~/ 2);
      if (k + 1 < spans.length) t1 = math.min(t1, (words[b - 1].endUs + words[b].startUs) ~/ 2);
      rows.add(StageRow(a, b, t0, t1));
    }

    final boxes = <WordBox>[];
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      double x(int us) => inset + (us - row.t0) * pps / 1e6;
      final n = row.end - row.first;
      final left = List<double>.filled(n, 0);
      for (var k = 0; k < n; k++) {
        final w = words[row.first + k];
        left[k] = (x(w.startUs) + x(w.endUs)) / 2 - widths[row.first + k] / 2;
      }
      // Sweep right then left so labels don't overlap, staying in the row.
      if (n > 0) left[0] = math.max(left[0], inset);
      for (var k = 1; k < n; k++) {
        left[k] = math.max(left[k], left[k - 1] + widths[row.first + k - 1] + labelGap);
      }
      final maxRight = inset + usable;
      for (var k = n - 1; k >= 0; k--) {
        final limit = k == n - 1 ? maxRight - widths[row.first + k] : left[k + 1] - widths[row.first + k] - labelGap;
        left[k] = math.min(left[k], limit);
      }
      for (var k = 0; k < n; k++) {
        final i = row.first + k;
        final w = words[i];
        final x0 = x(w.startUs), x1 = x(w.endUs);
        final label = Rect.fromLTWH(left[k], 0, widths[i], labelHeight);
        // Each label must still overlap its own word's interval.
        if (!force && (label.right < x0 - 2 || label.left > x1 + 2 || label.left < inset - 1)) return null;
        boxes.add(WordBox(i, r, x0, x1, label));
      }
    }
    return (rows, boxes);
  }
}
