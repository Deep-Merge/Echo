import 'package:drift/native.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/lessons/lesson_document.dart';
import 'package:echo/data/lessons/lesson_import.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_worker.dart';

/// Inserts the sample import as lesson 'L1' and returns its revision id.
Future<String> seedLesson(EchoDatabase db) async {
  final now = DateTime.utc(2026, 12, 17, 9);
  await db.into(db.lessons).insert(LessonsCompanion.insert(id: 'L1', title: 'Morning', sourceType: 'audio', createdAt: now));
  await db.into(db.mediaItems).insert(MediaItemsCompanion.insert(
        id: 'M1',
        relativePath: 'media/ab/abc.m4a',
        checksum: 'abc',
        durationUs: 4500000,
        channels: 1,
        sampleRate: 16000,
        origin: 'import',
        createdAt: now,
      ));
  return importLessonJson(db, lessonId: 'L1', mediaId: 'M1', lesson: sampleLesson(), now: now);
}

List<List<String>> shape(LessonDocument d) => [
      for (final s in d.sentences) [for (final g in s.groups) g.map((w) => w.text).join(' ')],
    ].expand((x) => [x]).toList();

void main() {
  late EchoDatabase db;
  late LessonDocument doc;
  late String revisionId;

  setUp(() async {
    db = EchoDatabase(NativeDatabase.memory());
    revisionId = await seedLesson(db);
    doc = await loadLessonDocument(db, revisionId);
  });
  tearDown(() => db.close());

  test('loads the segment tree back as sentences, groups and words', () {
    expect(shape(doc), [
      ['Good morning,', 'everyone.'],
      ['Shall we start?'],
    ]);
    final good = doc.sentences[0].groups[0][0];
    expect(good.startUs, 500000);
    expect(good.phones.map((p) => p.text), ['HH', 'AY1']);
    expect(good.syllables.single.stress, 1);
    expect(doc.speakerLabels.values, ['Speaker 1', 'Speaker 2']);
    expect(doc.uncertainCount, 1);
    expect(doc.sentences[1].groups[0][2].detail['asr'], 0.42);
  });

  group('edits', () {
    test('split, move and merge thought groups', () {
      final split = doc.splitGroup(1, 0, 2);
      expect(shape(split)[1], ['Shall we', 'start?']);
      expect(identical(doc.splitGroup(1, 0, 0), doc), isTrue, reason: 'nothing to split');

      final moved = split.moveBoundary(1, 0, 1);
      expect(shape(moved)[1], ['Shall', 'we start?']);
      expect(identical(moved.moveBoundary(1, 0, 3), moved), isTrue, reason: 'would empty a group');

      expect(shape(moved.mergeWithNext(1, 0))[1], ['Shall we start?']);
    });

    test('merging the last group joins the next sentence; sentences split and join', () {
      final merged = doc.mergeWithNext(0, 1);
      expect(shape(merged), [
        ['Good morning,', 'everyone. Shall we start?'],
      ]);
      expect(merged.sentences.single.speakerId, doc.sentences[0].speakerId);

      final split = doc.splitSentence(0, 1);
      expect(shape(split), [
        ['Good morning,'],
        ['everyone.'],
        ['Shall we start?'],
      ]);
      expect(shape(split.joinSentences(0)), shape(doc));
    });

    test('trimming drops words outside the new edge and never crosses a neighbour', () {
      final trimmed = doc.trimStart(0, 900000);
      expect(trimmed.sentences[0].words.first.text, 'morning,');
      expect(trimmed.sentences[0].startUs, 900000);
      expect(trimmed.sentences[0].words.first.phones.first.startUs, 900000, reason: 'phones are clipped too');

      final ended = doc.trimEnd(0, 1700000);
      expect(ended.sentences[0].endUs, 1700000);
      final crossing = doc.trimEnd(0, 3500000);
      expect(crossing.sentences[0].endUs, 3000000, reason: 'stops at the next sentence');
      final early = doc.trimStart(1, 1000000);
      expect(early.sentences[1].startUs, 2000000, reason: 'stops at the previous sentence');
    });

    test('remove word, retype, speakers and checks', () {
      expect(shape(doc.removeWord(1, 0, 0))[1], ['we start?']);

      final retyped = doc.retype(1, '  Shall we   begin? ');
      expect(retyped.sentences[1].pendingText, 'Shall we begin?');
      expect(retyped.sentences[1].text, 'Shall we begin?');
      expect(retyped.hasPendingText, isTrue);
      expect(retyped.uncertainCount, 0, reason: 'retyped words are re-checked on save');
      expect(retyped.retype(1, 'Shall we start?').sentences[1].pendingText, isNull, reason: 'back to the original');

      final s2 = doc.sentences[1].speakerId!;
      expect(doc.setSpeaker(0, s2).sentences[0].speakerId, s2);
      expect(doc.renameSpeaker(s2, 'Maya').speakerLabels[s2], 'Maya');

      expect(doc.markChecked(1, 0, 2).uncertainCount, 0);
      expect(doc.markAllChecked().uncertainCount, 0);
    });

    test('re-aligned words keep the old group boundaries', () {
      final split = doc.splitGroup(1, 0, 2); // Shall we | start?
      final words = [
        EditWord(text: 'Shall', startUs: 3000000, endUs: 3200000),
        EditWord(text: 'we', startUs: 3200000, endUs: 3340000),
        EditWord(text: 'begin?', startUs: 3360000, endUs: 3950000),
      ];
      final realigned = split.retype(1, 'Shall we begin?').withRealigned(1, words);
      expect(shape(realigned)[1], ['Shall we', 'begin?']);
      expect(realigned.sentences[1].pendingText, isNull);
    });
  });

  test('saving makes a new active revision; history keeps and restores the old one', () async {
    final s2 = doc.sentences[1].speakerId!;
    final edited = doc.splitGroup(1, 0, 2).renameSpeaker(s2, 'Maya').markAllChecked();
    final newId = await saveLessonDocument(db, lessonId: 'L1', baseRevisionId: revisionId, doc: edited, now: DateTime.utc(2026, 12, 17, 10));

    final lesson = await (db.select(db.lessons)..where((l) => l.id.equals('L1'))).getSingle();
    expect(lesson.activeRevisionId, newId);
    expect(lesson.status, 'ready', reason: 'nothing left to check');

    final reloaded = await loadLessonDocument(db, newId);
    expect(shape(reloaded), shape(edited));
    expect(reloaded.speakerLabels[s2], 'Maya');
    expect(reloaded.sentences[0].groups[0][0].phones.length, 2);
    expect(reloaded.uncertainCount, 0);

    final history = await listRevisions(db, 'L1');
    expect(history.map((r) => (r.edited, r.active)), [(true, true), (false, false)]);
    expect(history.first.sentences, 2);

    await restoreRevision(db, 'L1', revisionId);
    final back = await (db.select(db.lessons)..where((l) => l.id.equals('L1'))).getSingle();
    expect(back.activeRevisionId, revisionId);
    expect(back.status, 'needs_review');
    expect(shape(await loadLessonDocument(db, revisionId)), shape(doc), reason: 'old revisions are never changed');
  });

  test('saving refuses retyped sentences that were not re-timed', () async {
    expect(
      () => saveLessonDocument(db, lessonId: 'L1', baseRevisionId: revisionId, doc: doc.retype(0, 'Hello there.')),
      throwsStateError,
    );
  });
}
