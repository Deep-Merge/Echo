import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wall clock for anything shown on screen that depends on the date (the
/// Today greeting, "Recent" lessons). Tests pin it so goldens don't drift.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// A date in a few characters, relative to [now]: Today, Yesterday,
/// Dec 17, or Dec 17, 2025 in another year.
String shortDate(DateTime d, DateTime now) {
  final day = DateTime(d.year, d.month, d.day), today = DateTime(now.year, now.month, now.day);
  final ago = today.difference(day).inDays;
  if (ago == 0) return 'Today';
  if (ago == 1) return 'Yesterday';
  final md = '${_months[d.month - 1]} ${d.day}';
  return d.year == now.year ? md : '$md, ${d.year}';
}

/// The full date and time: Thursday, December 17, 2026, 9:41 AM.
String longDate(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${_days[d.weekday - 1]}, ${_monthNames[d.month - 1]} ${d.day}, ${d.year}, $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}
