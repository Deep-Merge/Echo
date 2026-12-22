import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:echo/data/db/database.dart';
import 'package:echo/data/groups/group_lesson.dart';
import 'package:echo/data/groups/sentence_groups.dart';
import 'package:echo/features/library/library_data.dart';
import 'package:echo/features/studio/studio_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/golden_support.dart';
import '../support/studio_support.dart';

void main() {
  late TestData d;
  final analyzed = <String>[];
  Future<int> analyze(String input, String output) async {
    analyzed.add(input);
    File(output).writeAsBytesSync(studioFeatureBytes());
    return 450;
  }

  setUp(() async {
    d = TestData();
    analyzed.clear();
    await seedStudioLesson(d);
    await seedStudioLesson(d, id: 'L2', title: 'Idioms at work', idioms: true);
  });

  Future<StudioLesson> lesson(String id) => loadStudioLesson(d.db, d.paths, id);

  Future<void> save(String groupId, String lessonId, int sentence) async {
    final s = (await lesson(lessonId)).sentences[sentence];
    await saveSentence(d.db, groupId: groupId, lessonId: lessonId, segmentId: s.id, text: s.text);
  }

  test('saved sentences become one lesson to practise, cut from their lessons', () async {
    final g = await createGroup(d.db, ' Idioms ');
    await save(g, 'L1', 1); // "Shall we start?" 3.0–3.9 s
    await save(g, 'L2', 0);
    await save(g, 'L1', 1); // twice: kept once

    final made = await buildGroupLesson(d.db, d.paths, g, analyze: analyze, now: DateTime.utc(2026, 12, 21, 8));
    expect(made.missing, 0);
    final l = await lesson(made.lessonId);
    expect(l.title, 'Idioms');
    expect(l.group, isTrue);
    expect(l.isIdioms, isFalse, reason: 'not edited as an idiom set');
    expect(l.sentences.map((s) => s.text), ['Shall we start?', 'Good morning, everyone.']);

    // 0.3 s of quiet, then the sentence with 0.2 s before it.
    final first = l.sentences.first;
    expect(first.startUs, 500000);
    expect(first.endUs - first.startUs, 900000);
    expect(first.groups, isNotEmpty);
    expect(first.saved!.lessonTitle, 'Morning stand-up');
    expect(l.sentences[1].saved!.idioms.single.$1, 'good morning', reason: "the idiom lesson's note travels with it");
    expect(l.sentences[1].startUs, greaterThan(first.endUs + 700000));

    expect(analyzed.single, l.audioPath);
    final wav = File(l.audioPath).readAsBytesSync();
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(l.sentences.last.endUs, lessThan((wav.length - 44) ~/ 2 * 1000000 ~/ 16000));

    final groups = await d.db.select(d.db.sentenceGroups).get();
    expect(groups.single.name, 'Idioms');
    final summary = await lessonSummaries(d.db).get();
    expect(summary.map((s) => s.id), isNot(contains(made.lessonId)), reason: 'not listed in the Library');
  });

  test('a group is put together again only when its sentences change', () async {
    final g = await createGroup(d.db, 'Sentences');
    await save(g, 'L1', 0);
    final a = await buildGroupLesson(d.db, d.paths, g, analyze: analyze);
    final revA = (await lesson(a.lessonId)).revisionId;
    await buildGroupLesson(d.db, d.paths, g, analyze: analyze);
    expect(analyzed, hasLength(1), reason: 'unchanged: reused');
    expect((await lesson(a.lessonId)).revisionId, revA);

    await save(g, 'L1', 1);
    await buildGroupLesson(d.db, d.paths, g, analyze: analyze);
    final b = await lesson(a.lessonId);
    expect(b.revisionId, isNot(revA));
    expect(b.sentences, hasLength(2));
    expect(Directory(p.dirname(File(b.audioPath).path)).existsSync(), isTrue);
    expect(groupAudioDir(d.paths, revA).existsSync(), isFalse, reason: "the old version's audio is removed");
  });

  test('a sentence is found again by its words after its lesson was edited', () async {
    final g = await createGroup(d.db, 'Sentences');
    await saveSentence(d.db, groupId: g, lessonId: 'L1', segmentId: 'gone', text: 'shall we START');
    final made = await buildGroupLesson(d.db, d.paths, g, analyze: analyze);
    expect((await lesson(made.lessonId)).sentences.single.text, 'Shall we start?');

    final saves = await d.db.select(d.db.savedSentences).get();
    final s = (await lesson('L1')).sentences[1];
    expect(groupsHolding(saves, s.id, s.text), {g}, reason: 'the heart shows it saved');
    await unsaveSentence(d.db, groupId: g, lessonId: 'L1', segmentId: s.id, text: s.text);
    expect(await d.db.select(d.db.savedSentences).get(), isEmpty);
  });

  test('missing sentences are counted; none left is an error', () async {
    final g = await createGroup(d.db, 'Sentences');
    await expectLater(buildGroupLesson(d.db, d.paths, g, analyze: analyze), throwsA(isA<GroupLessonError>()));
    await save(g, 'L1', 0);
    await saveSentence(d.db, groupId: g, lessonId: 'L1', segmentId: 'x', text: 'Words that were never said.');
    expect((await buildGroupLesson(d.db, d.paths, g, analyze: analyze)).missing, 1);

    // A deleted lesson takes its saved sentences with it.
    await (d.db.delete(d.db.lessons)..where((l) => l.id.equals('L1'))).go();
    expect(await d.db.select(d.db.savedSentences).get(), isEmpty);
  });

  test('deleting a group removes its practice lesson, not the lessons it came from', () async {
    final g = await createGroup(d.db, 'Sentences');
    await save(g, 'L1', 0);
    final made = await buildGroupLesson(d.db, d.paths, g, analyze: analyze);
    final rev = (await lesson(made.lessonId)).revisionId;
    await renameGroup(d.db, g, 'Daily');
    expect((await (d.db.select(d.db.lessons)..where((l) => l.id.equals(made.lessonId))).getSingle()).title, 'Daily');

    await deleteGroup(d.db, d.paths, g);
    expect(await d.db.select(d.db.sentenceGroups).get(), isEmpty);
    expect(await d.db.select(d.db.savedSentences).get(), isEmpty);
    expect(await (d.db.select(d.db.lessons)..where((l) => l.id.equals(made.lessonId))).get(), isEmpty);
    expect(groupAudioDir(d.paths, rev).existsSync(), isFalse);
    expect((await lesson('L1')).sentences, hasLength(2));
  });

  test('groups list in the order they were made, with counts', () async {
    final a = await createGroup(d.db, 'Sentences');
    await createGroup(d.db, 'Idioms');
    await save(a, 'L1', 0);
    await d.db.into(d.db.lessons).insert(LessonsCompanion.insert(id: 'x', title: 'x', sourceType: 'audio', createdAt: DateTime.utc(2026), status: const Value('ready')));
    final rows = await d.db
        .customSelect('SELECT g.name, (SELECT COUNT(*) FROM saved_sentences s WHERE s.group_id = g.id) AS n FROM sentence_groups g ORDER BY g.ordinal')
        .get();
    expect(rows.map((r) => (r.read<String>('name'), r.read<int>('n'))), [('Sentences', 1), ('Idioms', 0)]);
  });
}
