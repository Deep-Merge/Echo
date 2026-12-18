import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Non-null when the native audio engine failed to start. Overridden in main().
final engineErrorProvider = Provider<String?>((ref) => null);
