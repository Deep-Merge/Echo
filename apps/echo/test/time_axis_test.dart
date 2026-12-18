import 'package:echo/timeline/time_axis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TimeAxis (spec §05 graph-coordinate mapping)', () {
    const axis = TimeAxis(startUs: 1000000, endUs: 3000000, left: 40, width: 800);

    test('row start and end map to the row edges', () {
      expect(axis.xOf(1000000), 40);
      expect(axis.xOf(3000000), 840);
    });

    test('x = left + width * (t - a) / (b - a)', () {
      expect(axis.xOf(1500000), closeTo(40 + 800 * 0.25, 1e-9));
      expect(axis.xOf(2000000), closeTo(440, 1e-9));
    });

    test('timeAt inverts xOf to the microsecond', () {
      for (final t in [1000000, 1234567, 2000000, 2999999]) {
        expect(axis.timeAt(axis.xOf(t)), t);
      }
    });

    test('intervals are start-inclusive and end-exclusive', () {
      expect(axis.contains(1000000), isTrue);
      expect(axis.contains(2999999), isTrue);
      expect(axis.contains(3000000), isFalse);
      expect(axis.contains(999999), isFalse);
    });

    test('a word and the cursor at the same time share one x position', () {
      const wordStartUs = 1730000;
      const cursorUs = 1730000;
      expect(axis.xOf(wordStartUs), axis.xOf(cursorUs));
    });

    test('a 10 ms pitch frame is 4 px wide on an 800 px, 2 s row', () {
      expect(axis.xOf(1010000) - axis.xOf(1000000), closeTo(4, 1e-9));
    });
  });
}
