// The melody graph's time axis. Real speech gives a short word a sliver of
// time, too narrow for its name, so the axis is fitted to the words: every
// word gets at least its label's width, and the rest of the space follows
// duration. Pitch is drawn through the same mapping, so the melody stretches
// to the words instead of the words being squeezed under it.

import 'dart:math' as math;

import '../../practice/prosody.dart';

class MelodyAxis {
  MelodyAxis._(this._segs, this._xs, this._widths, this.labelScale);

  /// Lays out [words] across [width]. [labelWidth] gives each word's label
  /// width; [pad] is the minimum space between labels.
  factory MelodyAxis.fit({
    required List<SpokenWord> words,
    required double width,
    required double Function(int i) labelWidth,
    double pad = 18,
    int leadUs = 160000,
    int tailUs = 240000,
  }) {
    final t0 = math.max(0, words.first.startUs - leadUs), t1 = words.last.endUs + tailUs;
    final segs = <(int, int, double)>[(t0, words.first.startUs, 8)];
    for (var i = 0; i < words.length; i++) {
      segs.add((words[i].startUs, words[i].endUs, labelWidth(i) + pad));
      if (i + 1 < words.length) segs.add((words[i].endUs, math.max(words[i].endUs, words[i + 1].startUs), 0));
    }
    segs.add((words.last.endUs, t1, 12));
    final minSum = segs.fold(0.0, (a, s) => a + s.$3);
    // Too many words for the width: shrink everything evenly (labels too).
    final scale = minSum > width ? width / minSum : 1.0;
    final spare = math.max(0.0, width - minSum * scale);
    final dur = math.max(1, segs.fold(0, (a, s) => a + (s.$2 - s.$1)));
    final widths = [for (final s in segs) s.$3 * scale + spare * (s.$2 - s.$1) / dur];
    final xs = <double>[0];
    for (final w in widths) {
      xs.add(xs.last + w);
    }
    return MelodyAxis._(segs, xs, widths, scale);
  }

  final List<(int, int, double)> _segs;
  final List<double> _xs;
  final List<double> _widths;

  /// 1 when every label fits at full size; below 1 they must shrink.
  final double labelScale;

  int get startUs => _segs.first.$1;
  int get endUs => _segs.last.$2;

  double xOf(int us) {
    if (us <= _segs.first.$1) return 0;
    for (var k = 0; k < _segs.length; k++) {
      final (a, b, _) = _segs[k];
      if (us <= b) return _xs[k] + (b == a ? 0.0 : (us - a) / (b - a)) * _widths[k];
    }
    return _xs.last;
  }

  int timeAt(double x) {
    if (x <= 0) return _segs.first.$1;
    for (var k = 0; k < _segs.length; k++) {
      if (x <= _xs[k + 1]) {
        final (a, b, _) = _segs[k];
        final w = _widths[k];
        return a + (w <= 0 ? 0 : ((x - _xs[k]) / w * (b - a)).round());
      }
    }
    return _segs.last.$2;
  }

  /// Left and right of word [i] (segment 2i + 1).
  (double, double) wordSpan(int i) => (_xs[2 * i + 1], _xs[2 * i + 2]);
}

/// Splits words [first, end) into pages of whole groups that fit [width]
/// without shrinking labels; a group too long for one page gets its own.
List<(int, int)> melodyPages({
  required List<(int, int)> groups,
  required int first,
  required int end,
  required double width,
  required double Function(int word) labelWidth,
  double pad = 18,
}) {
  double need(int a, int b) {
    var w = 20.0;
    for (var i = a; i < b; i++) {
      w += labelWidth(i) + pad;
    }
    return w;
  }

  final inUnit = [
    for (final (a, b) in groups)
      if (b > first && a < end) (math.max(a, first), math.min(b, end)),
  ];
  final pages = <(int, int)>[];
  for (final (a, b) in inUnit) {
    if (pages.isNotEmpty && need(pages.last.$1, b) <= width) {
      pages[pages.length - 1] = (pages.last.$1, b);
    } else {
      pages.add((a, b));
    }
  }
  return pages.isEmpty ? [(first, end)] : pages;
}
