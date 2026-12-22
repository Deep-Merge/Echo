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
  SentenceGroups,
  SavedSentences,
])
class EchoDatabase extends _$EchoDatabase {
  EchoDatabase(super.e);

  /// The app database in %APPDATA%\dev.echo\echo\echo.sqlite.
  factory EchoDatabase.open() => EchoDatabase(driftDatabase(
        name: 'echo',
        native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      ));

  /// v2 (D3): segments.uncertain, segments.detail_json.
  /// v3: one feature track per media and kind (re-importing a file used to
  /// add another, and the Library then listed its lesson once per track).
  /// v4: sentence groups and the sentences saved into them.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(segments, segments.uncertain);
            await m.addColumn(segments, segments.detailJson);
            await customStatement('CREATE INDEX IF NOT EXISTS idx_segments_parent ON segments (parent_id)');
          }
          if (from < 3) {
            await customStatement(
              'DELETE FROM feature_tracks WHERE rowid NOT IN (SELECT MAX(rowid) FROM feature_tracks GROUP BY media_id, kind)',
            );
            await customStatement(_trackIndex);
          }
          if (from < 4) {
            await m.createTable(sentenceGroups);
            await m.createTable(savedSentences);
            await customStatement(_savedIndex);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
        },
      );

  static const _savedIndex = 'CREATE INDEX IF NOT EXISTS idx_saved_sentences ON saved_sentences (group_id, created_at)';
  static const _trackIndex = 'CREATE UNIQUE INDEX IF NOT EXISTS idx_feature_tracks_media ON feature_tracks (media_id, kind)';

  Future<void> _createIndexes() async {
    for (final sql in const [
      'CREATE INDEX idx_segments_revision ON segments (revision_id, type, ordinal)',
      'CREATE INDEX idx_attempts_segment ON attempts (segment_id, created_at)',
      'CREATE INDEX idx_review_due ON review_items (due_at)',
      'CREATE INDEX idx_lessons_opened ON lessons (last_opened_at)',
      'CREATE INDEX idx_jobs_stage ON jobs (stage)',
      'CREATE INDEX idx_segments_parent ON segments (parent_id)',
      _trackIndex,
      _savedIndex,
    ]) {
      await customStatement(sql);
    }
  }
}
