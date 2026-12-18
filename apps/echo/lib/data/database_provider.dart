import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';

/// The app database; opened in main() and overridden there (tests use memory).
final databaseProvider = Provider<EchoDatabase>((ref) => throw UnimplementedError('databaseProvider must be overridden in main()'));
