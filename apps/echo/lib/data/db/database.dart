import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../lessons/sentence_key.dart';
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
  /// v5: each take knows its sentence and keeps its analysis, so it is
  /// there again when the lesson (or a group holding the sentence) reopens.
  @override
  int get schemaVersion => 5;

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
          if (from < 5) {
            await m.addColumn(attempts, attempts.sentenceKey);
            await m.addColumn(attempts, attempts.wordFirst);
            await m.addColumn(attempts, attempts.wordEnd);
            await m.addColumn(attempts, attempts.analysisJson);
            await customStatement(_takeIndex);
            await _keyOldTakes();
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
        },
      );

  static const _takeIndex = 'CREATE INDEX IF NOT EXISTS idx_attempts_sentence ON attempts (sentence_key, created_at)';
  static const _savedIndex = 'CREATE INDEX IF NOT EXISTS idx_saved_sentences ON saved_sentences (group_id, created_at)';
  static const _trackIndex = 'CREATE UNIQUE INDEX IF NOT EXISTS idx_feature_tracks_media ON feature_tracks (media_id, kind)';

  /// Gives takes made before v5 their sentence's key (see
  /// [Attempts.sentenceKey]), and a thought group's take its words.
  Future<void> _keyOldTakes() async {
    final rows = await customSelect(
      'SELECT a.id, s.id AS seg, s.type, s.parent_id AS parent, r.lesson_id AS lesson FROM attempts a '
      'JOIN segments s ON s.id = a.segment_id JOIN revisions r ON r.id = a.revision_id',
    ).get();
    final words = <String, List<String>>{}; // sentence id -> word texts by group
    final groups = <String, List<String>>{}; // sentence id -> group ids
    Future<void> read(String sentence) async {
      if (words.containsKey(sentence)) return;
      final ws = await customSelect(
        "SELECT g.id AS g, w.text AS t FROM segments g JOIN segments w ON w.parent_id = g.id AND w.type = 'word' "
        "WHERE g.parent_id = ? AND g.type = 'group' ORDER BY g.ordinal, w.ordinal",
        variables: [Variable.withString(sentence)],
      ).get();
      words[sentence] = [for (final w in ws) w.read<String>('t')];
      groups[sentence] = [for (final w in ws) w.read<String>('g')];
    }

    for (final r in rows) {
      final type = r.read<String>('type');
      final sentence = type == 'sentence' ? r.read<String>('seg') : r.readNullable<String>('parent');
      if (sentence == null || (type != 'sentence' && type != 'group')) continue;
      await read(sentence);
      final ws = words[sentence]!;
      if (ws.isEmpty) continue;
      var lesson = r.read<String>('lesson');
      final detail = await customSelect('SELECT detail_json AS d FROM segments WHERE id = ?', variables: [Variable.withString(sentence)]).getSingleOrNull();
      final saved = RegExp(r'"kind":"saved".*?"lesson":"([^"]+)"').firstMatch(detail?.readNullable<String>('d') ?? '');
      if (saved != null) lesson = saved.group(1)!;
      int? first, end;
      if (type == 'group') {
        final g = groups[sentence]!;
        first = g.indexOf(r.read<String>('seg'));
        end = g.lastIndexOf(r.read<String>('seg')) + 1;
      }
      await customStatement(
        'UPDATE attempts SET sentence_key = ?, word_first = ?, word_end = ? WHERE id = ?',
        [takeKey(lesson, ws.join(' ')), first, end, r.read<String>('id')],
      );
    }
  }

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
      _takeIndex,
    ]) {
      await customStatement(sql);
    }
  }
}
