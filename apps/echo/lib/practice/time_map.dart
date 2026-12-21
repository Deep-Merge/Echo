import 'dart:typed_data';

/// Monotonic piecewise-linear map between reference and take time, anchored
/// at matched word boundaries (plan §5.3 step 3; ADR-0006).
///
/// Knots sit only at matched words, so a pause between two matched words
/// maps onto the take's pause and nothing is warped across it. Reference
/// spans with no matched word (omitted or substituted words) are [unmapped]:
/// the Shape view and the engine leave them out rather than guess.
class TimeMap {
  TimeMap._(this._ref, this._take, this.unmapped);

  /// [anchors] are (refUs, takeUs) pairs in reference order; any knot that
  /// would break monotonicity in either axis is dropped.
  factory TimeMap.fromAnchors(List<(int, int)> anchors, {List<(int, int)> unmapped = const []}) {
    final ref = <int>[], take = <int>[];
    for (final (r, t) in anchors) {
      if (ref.isNotEmpty && (r <= ref.last || t <= take.last)) continue;
      ref.add(r);
      take.add(t);
    }
    return TimeMap._(ref, take, List.unmodifiable(unmapped));
  }

  final List<int> _ref;
  final List<int> _take;

  /// Reference intervals that have no counterpart in the take.
  final List<(int, int)> unmapped;

  bool get isEmpty => _ref.isEmpty;
  int get knots => _ref.length;

  int refToTake(int us) => _map(us, _ref, _take);
  int takeToRef(int us) => _map(us, _take, _ref);

  bool isMappedRef(int us) => !unmapped.any((u) => us >= u.$1 && us < u.$2);

  static int _map(int x, List<int> xs, List<int> ys) {
    if (xs.isEmpty) return x;
    if (xs.length == 1 || x <= xs.first) return ys.first + (x - xs.first);
    if (x >= xs.last) return ys.last + (x - xs.last);
    var lo = 0, hi = xs.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (xs[mid] <= x) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final f = (x - xs[lo]) / (xs[hi] - xs[lo]);
    return (ys[lo] + f * (ys[hi] - ys[lo])).round();
  }

  /// Knots as little-endian int64 pairs, for Comparisons.timeMap.
  Uint8List toBytes() {
    final out = Int64List(_ref.length * 2);
    for (var i = 0; i < _ref.length; i++) {
      out[2 * i] = _ref[i];
      out[2 * i + 1] = _take[i];
    }
    return out.buffer.asUint8List();
  }

  static TimeMap fromBytes(Uint8List bytes) {
    final v = Int64List.sublistView(Uint8List.fromList(bytes));
    return TimeMap.fromAnchors([for (var i = 0; i + 1 < v.length; i += 2) (v[i], v[i + 1])]);
  }
}
