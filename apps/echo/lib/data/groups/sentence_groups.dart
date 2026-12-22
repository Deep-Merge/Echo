import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../app_paths.dart';
import '../database_provider.dart';
import '../db/database.dart';

const _uuid = Uuid();

/// The practice lesson made from group [groupId]'s sentences.
String groupLessonId(String groupId) => 'group-$groupId';

/// Where a group lesson's audio lives, one folder per version.
Directory groupAudioDir(AppPaths paths, String revisionId) => Directory(p.join(paths.root.path, 'groups', revisionId));

/// A group of saved sentences, as the Review page lists it.
class GroupSummary {
  const GroupSummary({required this.id, required this.name, required this.count, this.practisedAt});
  final String id;
  final String name;
  final int count;

  /// When the learner last opened this group to practise it.
  final DateTime? practisedAt;
}

/// The learner's groups, in the order they were made.
final sentenceGroupsProvider = StreamProvider.autoDispose<List<GroupSummary>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT g.id, g.name, (SELECT COUNT(*) FROM saved_sentences s WHERE s.group_id = g.id) AS n, '
        "l.last_opened_at AS practised FROM sentence_groups g LEFT JOIN lessons l ON l.id = 'group-' || g.id "
        'ORDER BY g.ordinal, g.created_at',
        readsFrom: {db.sentenceGroups, db.savedSentences, db.lessons},
      )
      .watch()
      .map((rows) => [
            for (final r in rows)
              GroupSummary(
                id: r.read<String>('id'),
                name: r.read<String>('name'),
                count: r.read<int>('n'),
                practisedAt: r.readNullable<DateTime>('practised'),
              ),
          ]);
});

/// A sentence saved in a group, with the lesson it came from.
class SavedSentenceView {
  const SavedSentenceView({required this.id, required this.text, required this.lessonId, required this.lessonTitle});
  final String id;
  final String text;
  final String lessonId;
  final String lessonTitle;
}

/// Group [groupId]'s sentences, oldest first (the order they are practised in).
final groupSentencesProvider = StreamProvider.autoDispose.family<List<SavedSentenceView>, String>((ref, groupId) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT s.id, s.sentence_text, s.lesson_id, l.title FROM saved_sentences s JOIN lessons l ON l.id = s.lesson_id '
        'WHERE s.group_id = ? ORDER BY s.created_at, s.rowid',
        variables: [Variable.withString(groupId)],
        readsFrom: {db.savedSentences, db.lessons},
      )
      .watch()
      .map((rows) => [
            for (final r in rows)
              SavedSentenceView(
                id: r.read<String>('id'),
                text: r.read<String>('sentence_text'),
                lessonId: r.read<String>('lesson_id'),
                lessonTitle: r.read<String>('title'),
              ),
          ]);
});

/// What lesson [lessonId] has saved: each saved row's group, sentence id and
/// text, so the Studio can show which of its sentences are in which group.
final lessonSavesProvider = StreamProvider.autoDispose.family<List<SavedSentence>, String>((ref, lessonId) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.savedSentences)..where((s) => s.lessonId.equals(lessonId))).watch();
});

/// Groups holding sentence [segmentId] (or, after the lesson was edited and
/// its sentences got new ids, the same words) among [saves].
Set<String> groupsHolding(List<SavedSentence> saves, String segmentId, String text) {
  final key = sentenceKey(text);
  return {
    for (final s in saves)
      if (s.segmentId == segmentId || sentenceKey(s.sentenceText) == key) s.groupId,
  };
}

/// Words only, lower case: how a saved sentence is found again.
String sentenceKey(String text) => text.toLowerCase().replaceAll(RegExp(r"[^a-z0-9' ]+"), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

Future<String> createGroup(EchoDatabase db, String name, {DateTime? now}) async {
  final id = _uuid.v4();
  final last = await (db.selectOnly(db.sentenceGroups)..addColumns([db.sentenceGroups.ordinal.max()])).getSingle();
  await db.into(db.sentenceGroups).insert(SentenceGroupsCompanion.insert(
        id: id,
        name: name.trim(),
        ordinal: Value((last.read(db.sentenceGroups.ordinal.max()) ?? -1) + 1),
        createdAt: (now ?? DateTime.now()).toUtc(),
      ));
  return id;
}

Future<void> renameGroup(EchoDatabase db, String groupId, String name) async {
  await (db.update(db.sentenceGroups)..where((g) => g.id.equals(groupId))).write(SentenceGroupsCompanion(name: Value(name.trim())));
  await (db.update(db.lessons)..where((l) => l.id.equals(groupLessonId(groupId)))).write(LessonsCompanion(title: Value(name.trim())));
}

/// Deletes the group, its saved sentences (not the lessons they came from)
/// and the practice lesson made from them.
Future<void> deleteGroup(EchoDatabase db, AppPaths paths, String groupId) async {
  final lessonId = groupLessonId(groupId);
  final revisions = await (db.select(db.revisions)..where((r) => r.lessonId.equals(lessonId))).get();
  await db.transaction(() async {
    await (db.delete(db.lessons)..where((l) => l.id.equals(lessonId))).go();
    await (db.delete(db.sentenceGroups)..where((g) => g.id.equals(groupId))).go();
  });
  for (final r in revisions) {
    final dir = groupAudioDir(paths, r.id);
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}

/// Saves sentence [segmentId] of lesson [lessonId] into group [groupId];
/// nothing happens when it is already there.
Future<void> saveSentence(
  EchoDatabase db, {
  required String groupId,
  required String lessonId,
  required String segmentId,
  required String text,
  DateTime? now,
}) async {
  final saves = await (db.select(db.savedSentences)..where((s) => s.groupId.equals(groupId) & s.lessonId.equals(lessonId))).get();
  if (groupsHolding(saves, segmentId, text).isNotEmpty) return;
  await db.into(db.savedSentences).insert(SavedSentencesCompanion.insert(
        id: _uuid.v4(),
        groupId: groupId,
        lessonId: lessonId,
        segmentId: segmentId,
        sentenceText: text,
        createdAt: (now ?? DateTime.now()).toUtc(),
      ));
}

/// Takes sentence [segmentId] (or the same words) of lesson [lessonId] out of group [groupId].
Future<void> unsaveSentence(EchoDatabase db, {required String groupId, required String lessonId, required String segmentId, required String text}) async {
  final saves = await (db.select(db.savedSentences)..where((s) => s.groupId.equals(groupId) & s.lessonId.equals(lessonId))).get();
  final key = sentenceKey(text);
  final ids = [for (final s in saves) if (s.segmentId == segmentId || sentenceKey(s.sentenceText) == key) s.id];
  await (db.delete(db.savedSentences)..where((s) => s.id.isIn(ids))).go();
}

Future<void> removeSaved(EchoDatabase db, String savedId) => (db.delete(db.savedSentences)..where((s) => s.id.equals(savedId))).go();
