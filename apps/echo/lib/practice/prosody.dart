// Prosody primitives the comparison engine and the Studio graph share.
// Pure Dart: no Flutter, no FFI, so the engine runs in tests and isolates.

import 'dart:math' as math;
import 'dart:typed_data';

/// Frames below this pitch confidence are treated as unvoiced.
const minPitchConfidence = 0.5;

class Syllable {
  const Syllable(this.startUs, this.endUs, {this.stress});
  final int startUs;
  final int endUs;

  /// Dictionary stress (1 primary, 2 secondary, 0 none); a hint, not a measurement.
  final int? stress;
}

class SpokenWord {
  const SpokenWord(this.text, this.startUs, this.endUs, {this.syllables = const [], this.probability});
  final String text;
  final int startUs;
  final int endUs;
  final List<Syllable> syllables;

  /// Recognition probability (takes only).
  final double? probability;

  int get durationUs => endUs - startUs;
  List<Syllable> get syllablesOrWhole => syllables.isEmpty ? [Syllable(startUs, endUs)] : syllables;
}

/// Frame tracks of one recording. Frame i is centred at [originUs] + i * [hopUs].
class ProsodyTrack {
  ProsodyTrack({
    required this.hopUs,
    required this.hz,
    required this.confidence,
    required this.intensityDb,
    required this.baselineHz,
    this.originUs = 0,
  }) : assert(hz.length == confidence.length && hz.length == intensityDb.length);

  final int hopUs;
  final Float32List hz;
  final Float32List confidence;
  final Float32List intensityDb;

  /// The speaker's robust median pitch; semitones are relative to it, so
  /// register never counts as a difference.
  final double baselineHz;
  final int originUs;

  int get length => hz.length;
  int timeOf(int i) => originUs + i * hopUs;
  int frameAt(int us) => ((us - originUs) / hopUs).round();

  bool voiced(int i) => i >= 0 && i < length && hz[i] > 0 && confidence[i] >= minPitchConfidence;

  /// Voiced and inside a voiced run (not its first or last frame): run edges
  /// carry octave slips and creak, so they are left out of measurements.
  bool reliable(int i) => voiced(i) && voiced(i - 1) && voiced(i + 1);

  double semitones(int i) => voiced(i) ? 12 * math.log(hz[i] / baselineHz) / math.ln2 : double.nan;

  /// Frame indices whose centres lie in [startUs, endUs).
  Iterable<int> frames(int startUs, int endUs) sync* {
    final a = math.max(0, ((startUs - originUs) / hopUs).ceil());
    final b = math.min(length, ((endUs - originUs) / hopUs).ceil());
    for (var i = a; i < b; i++) {
      yield i;
    }
  }

  /// Reliable (time, semitones) pairs in [startUs, endUs).
  List<(int, double)> reliablePoints(int startUs, int endUs) => [
        for (final i in frames(startUs, endUs))
          if (reliable(i)) (timeOf(i), semitones(i)),
      ];

  /// Voiced stretches as polylines of (time, semitones). Unvoiced frames end a
  /// run, so a drawn line never bridges a pause or a voiceless consonant.
  List<List<(int, double)>> voicedRuns(int startUs, int endUs) {
    final runs = <List<(int, double)>>[];
    List<(int, double)>? open;
    for (final i in frames(startUs, endUs)) {
      if (!voiced(i)) {
        open = null;
        continue;
      }
      if (open == null) runs.add(open = []);
      open.add((timeOf(i), semitones(i)));
    }
    return runs;
  }

  /// Robust median pitch of a stretch, for a speaker without a stored baseline.
  static double medianHz(Float32List hz, Float32List confidence) {
    final v = [for (var i = 0; i < hz.length; i++) if (hz[i] > 0 && confidence[i] >= minPitchConfidence) hz[i].toDouble()];
    return v.isEmpty ? double.nan : percentile(v, 50);
  }
}

/// Linear-interpolated percentile (p in 0–100) of [values]; NaN when empty.
double percentile(List<double> values, double p) {
  if (values.isEmpty) return double.nan;
  final s = [...values]..sort();
  final pos = (s.length - 1) * p / 100;
  final lo = pos.floor(), hi = pos.ceil();
  return s[lo] + (s[hi] - s[lo]) * (pos - lo);
}

double mean(Iterable<double> v) {
  var n = 0, sum = 0.0;
  for (final x in v) {
    n++;
    sum += x;
  }
  return n == 0 ? double.nan : sum / n;
}

/// Pearson correlation; NaN when either side has (almost) no spread.
double correlation(List<double> a, List<double> b) {
  final ma = mean(a), mb = mean(b);
  var sab = 0.0, saa = 0.0, sbb = 0.0;
  for (var i = 0; i < a.length; i++) {
    sab += (a[i] - ma) * (b[i] - mb);
    saa += (a[i] - ma) * (a[i] - ma);
    sbb += (b[i] - mb) * (b[i] - mb);
  }
  if (saa < 1e-6 || sbb < 1e-6) return double.nan;
  return sab / math.sqrt(saa * sbb);
}
