/// Maps time on the audio clock to horizontal position (spec §05).
///
/// For a row covering [startUs, endUs) drawn between [left] and
/// [left + width]: x = left + width * (t - a) / (b - a). The same mapping is
/// used for words, curves, loops, selections and the playback cursor so they
/// can never drift apart.
class TimeAxis {
  const TimeAxis({
    required this.startUs,
    required this.endUs,
    required this.left,
    required this.width,
  }) : assert(endUs > startUs, 'A row must span a positive interval.');

  final int startUs;
  final int endUs;
  final double left;
  final double width;

  int get spanUs => endUs - startUs;

  double xOf(int tUs) => left + width * (tUs - startUs) / spanUs;

  /// Inverse mapping, rounded to whole microseconds.
  int timeAt(double x) => startUs + ((x - left) / width * spanUs).round();

  /// True for start-inclusive, end-exclusive membership.
  bool contains(int tUs) => tUs >= startUs && tUs < endUs;
}
