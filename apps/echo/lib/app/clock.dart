import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wall clock for anything shown on screen that depends on the date (the
/// Today greeting, "Recent" lessons). Tests pin it so goldens don't drift.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
