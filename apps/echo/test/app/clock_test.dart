import 'package:echo/app/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 21, 9, 30);

  test('a lesson’s date in a few characters', () {
    expect(shortDate(DateTime(2026, 12, 21, 0, 5), now), 'Today');
    expect(shortDate(DateTime(2026, 12, 20, 23, 59), now), 'Yesterday');
    expect(shortDate(DateTime(2026, 12, 17, 8), now), 'Dec 17');
    expect(shortDate(DateTime(2026, 1, 2), now), 'Jan 2');
    expect(shortDate(DateTime(2025, 12, 31), now), 'Dec 31, 2025');
  });

  test('in full, for the tooltip', () {
    expect(longDate(DateTime(2026, 12, 17, 9, 41)), 'Thursday, December 17, 2026, 9:41 AM');
    expect(longDate(DateTime(2026, 12, 21, 0, 5)), 'Monday, December 21, 2026, 12:05 AM');
    expect(longDate(DateTime(2026, 12, 21, 12, 0)), 'Monday, December 21, 2026, 12:00 PM');
    expect(longDate(DateTime(2026, 12, 21, 18, 7)), 'Monday, December 21, 2026, 6:07 PM');
  });
}
