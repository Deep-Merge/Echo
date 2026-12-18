import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  Profiles,
  Lessons,
  Speakers,
  MediaItems,
  Revisions,
  Segments,
  FeatureTracks,
  Attempts,
  Comparisons,
  FeedbackItems,
  ReviewItems,
  PracticeSessions,
  Jobs,
])
class EchoDatabase extends _$EchoDatabase {
  EchoDatabase(super.e);

  /// The app database in %APPDATA%\dev.echo\echo\echo.sqlite.
  factory EchoDatabase.open() => EchoDatabase(driftDatabase(
        name: 'echo',
        native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      ));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
        },
      );

  Future<void> _createIndexes() async {
    for (final sql in const [
      'CREATE INDEX idx_segments_revision ON segments (revision_id, type, ordinal)',
      'CREATE INDEX idx_attempts_segment ON attempts (segment_id, created_at)',
      'CREATE INDEX idx_review_due ON review_items (due_at)',
      'CREATE INDEX idx_lessons_opened ON lessons (last_opened_at)',
      'CREATE INDEX idx_jobs_stage ON jobs (stage)',
    ]) {
      await customStatement(sql);
    }
  }
}
