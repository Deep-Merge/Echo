import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:echo/data/db/database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late EchoDatabase db;
  final now = DateTime.utc(2026, 12, 17, 9);

  setUp(() => db = EchoDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> seedLesson() async {
    await db.into(db.lessons).insert(LessonsCompanion.insert(
          id: 'l1',
          title: 'Project update',
          sourceType: 'audio',
          createdAt: now,
        ));
    await db.into(db.revisions).insert(RevisionsCompanion.insert(
          id: 'r1',
          lessonId: 'l1',
          pipelineVersion: 'p1',
          createdAt: now,
        ));
    await db.into(db.segments).insert(SegmentsCompanion.insert(
          id: 's1',
          revisionId: 'r1',
          type: 'group',
          ordinal: 0,
          startUs: 0,
          endUs: 1800000,
          segmentText: const Value("I've got a quick update"),
        ));
  }

  test('schema v5 creates all tables and indexes', () async {
    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'")
        .map((r) => r.read<String>('name'))
        .get();
    expect(tables.toSet(), {
      'profiles', 'lessons', 'speakers', 'media_items', 'revisions', 'segments', 'feature_tracks',
      'attempts', 'comparisons', 'feedback_items', 'review_items', 'practice_sessions', 'jobs',
      'sentence_groups', 'saved_sentences',
    });
    final indexes = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%'")
        .get();
    expect(indexes, hasLength(9)); // v2 adds idx_segments_parent, v3 idx_feature_tracks_media, v4 idx_saved_sentences, v5 idx_attempts_sentence
  });

  test('round-trips a lesson with segments in microseconds', () async {
    await seedLesson();
    final seg = await (db.select(db.segments)..where((s) => s.id.equals('s1'))).getSingle();
    expect(seg.startUs, 0);
    expect(seg.endUs, 1800000);
    expect(seg.segmentText, "I've got a quick update");
  });

  test('foreign keys are enforced', () async {
    expect(
      () => db.into(db.revisions).insert(RevisionsCompanion.insert(
            id: 'orphan',
            lessonId: 'missing',
            pipelineVersion: 'p1',
            createdAt: now,
          )),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting a lesson cascades to revisions and segments', () async {
    await seedLesson();
    await (db.delete(db.lessons)..where((l) => l.id.equals('l1'))).go();
    expect(await db.select(db.revisions).get(), isEmpty);
    expect(await db.select(db.segments).get(), isEmpty);
  });

  test('segments reject empty or inverted intervals', () async {
    await seedLesson();
    expect(
      () => db.into(db.segments).insert(SegmentsCompanion.insert(
            id: 'bad',
            revisionId: 'r1',
            type: 'word',
            ordinal: 1,
            startUs: 500000,
            endUs: 500000,
          )),
      throwsA(isA<SqliteException>()),
    );
  });

  test('a retry never overwrites the best take', () async {
    await seedLesson();
    Future<void> attempt(String id, {bool best = false}) => db.into(db.attempts).insert(AttemptsCompanion.insert(
          id: id,
          segmentId: 's1',
          revisionId: 'r1',
          mode: 'echo',
          status: 'ok',
          createdAt: now,
          isBest: Value(best),
        ));
    await attempt('a1', best: true);
    await attempt('a2');
    final best = await (db.select(db.attempts)..where((a) => a.isBest.equals(true))).get();
    expect(best.map((a) => a.id), ['a1']);
  });
}
