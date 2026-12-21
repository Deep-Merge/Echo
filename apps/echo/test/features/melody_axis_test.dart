// The melody graph's word-fitted axis: every word gets room for its label,
// the pitch line follows the same mapping, and long sentences page by group.
import 'package:echo/features/studio/melody_axis.dart';
import 'package:echo/practice/prosody.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Sentence 2 of the user's lesson, shape only: tiny function words between
  // long content words.
  final words = [
    for (final (t, s, e) in [
      ('and', 12.268, 12.513), ("I'm", 12.590, 12.682), ('pretty', 12.683, 13.132), ('sure', 13.133, 13.402),
      ('her', 13.402, 13.532), ('first', 13.533, 13.902), ('question', 13.902, 14.362), ('is', 14.363, 14.592),
      ('why', 14.593, 14.912), ('the', 14.913, 15.012), ('launch', 15.013, 15.322), ('moved', 15.323, 15.552),
      ('two', 15.553, 15.782), ('weeks.', 15.783, 16.293),
    ])
      SpokenWord(t, (s * 1e6).round(), (e * 1e6).round()),
  ];
  double label(int i) => words[i].text.length * 9.0;

  for (final width in [600.0, 900.0, 1300.0]) {
    test('width $width: labels fit their words, in order, never overlapping', () {
      final axis = MelodyAxis.fit(words: words, width: width, labelWidth: label);
      var right = 0.0;
      for (var i = 0; i < words.length; i++) {
        final (l, r) = axis.wordSpan(i);
        expect(l, greaterThanOrEqualTo(right - 1e-6), reason: '${words[i].text} overlaps the previous word');
        expect(r - l, greaterThanOrEqualTo(label(i) * axis.labelScale - 1e-6), reason: '${words[i].text} has no room for its label');
        expect(axis.xOf(words[i].startUs), closeTo(l, 1e-6), reason: 'pitch and labels share one axis');
        right = r;
      }
      expect(axis.xOf(axis.endUs), closeTo(width, 1e-6));
      if (width >= 900) expect(axis.labelScale, 1, reason: 'room for every label at full size');
    });
  }

  test('time and x map back and forth', () {
    final axis = MelodyAxis.fit(words: words, width: 1000, labelWidth: label);
    for (var t = axis.startUs; t <= axis.endUs; t += 37000) {
      expect(axis.timeAt(axis.xOf(t)), closeTo(t, 2000));
    }
    var last = -1.0;
    for (var t = axis.startUs; t <= axis.endUs; t += 10000) {
      expect(axis.xOf(t), greaterThanOrEqualTo(last));
      last = axis.xOf(t);
    }
  });

  test('pages: whole groups that fit; a group too long gets its own page', () {
    double w(int i) => 60;
    const groups = [(0, 6), (6, 20)];
    expect(melodyPages(groups: groups, first: 0, end: 20, width: 2000, labelWidth: w), [(0, 20)], reason: 'all fits: one page');
    expect(melodyPages(groups: groups, first: 0, end: 20, width: 900, labelWidth: w), [(0, 6), (6, 20)]);
    expect(melodyPages(groups: groups, first: 6, end: 20, width: 900, labelWidth: w), [(6, 20)], reason: 'only the practiced unit');
  });
}
