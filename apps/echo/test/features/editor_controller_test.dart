import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:echo/data/app_paths.dart';
import 'package:echo/data/database_provider.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/lessons/lesson_document.dart';
import 'package:echo/features/editor/editor_controller.dart';
import 'package:echo/platform/worker/worker_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../data/lesson_document_test.dart' show seedLesson, shape;

void main() {
  late Directory root;
  late EchoDatabase db;
  late List<(int, int, String)> realigned;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('echo_editor_');
    db = EchoDatabase(NativeDatabase.memory());
    await seedLesson(db);
    await db.into(db.jobs).insert(JobsCompanion.insert(
          id: 'J1',
          operation: 'import',
          inputHash: 'abc',
          pipelineVersion: 'd3.1',
          stage: 'needs_review',
          lessonId: const Value('L1'),
          updatedAt: DateTime.utc(2026, 12, 17),
        ));
    Directory(p.join(root.path, 'jobs', 'J1')).createSync(recursive: true);
    realigned = [];
  });
  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  ProviderContainer app({bool failRealign = false}) {
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      appPathsProvider.overrideWithValue(AppPaths(root)),
      realignProvider.overrideWithValue((jobDir, startUs, endUs, text) async {
        if (failRealign) throw const WorkerException('model_missing', 'The aligner model isn\'t installed.');
        realigned.add((startUs, endUs, text));
        final words = text.split(' ');
        final step = (endUs - startUs) ~/ words.length;
        return [
          for (final (i, w) in words.indexed) EditWord(text: w, startUs: startUs + i * step, endUs: startUs + (i + 1) * step),
        ];
      }),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  test('undo and redo walk the edit history', () async {
    final c = app();
    final sub = c.listen(editorProvider('L1'), (_, _) {});
    addTearDown(sub.close);
    final ctl = c.read(editorProvider('L1').notifier);
    final st = await c.read(editorProvider('L1').future);
    expect(st.dirty, isFalse);
    expect(st.jobDir, p.join(root.path, 'jobs', 'J1'));

    ctl.apply((d) => d.splitGroup(1, 0, 2));
    ctl.apply((d) => d.mergeWithNext(0, 0));
    ctl.apply((d) => d.splitGroup(1, 0, 0)); // no-op: not recorded
    expect(c.read(editorProvider('L1')).value!.undo.length, 2);

    ctl.undo();
    expect(shape(c.read(editorProvider('L1')).value!.doc)[0], ['Good morning,', 'everyone.']);
    ctl.undo();
    expect(c.read(editorProvider('L1')).value!.dirty, isFalse, reason: 'back to what was loaded');
    ctl.redo();
    expect(shape(c.read(editorProvider('L1')).value!.doc)[1], ['Shall we', 'start?']);
    ctl.apply((d) => d.markAllChecked());
    expect(ctl.canRedo, isFalse, reason: 'a new edit clears redo');
  });

  test('saving re-times only the retyped sentence, padded but inside its neighbours', () async {
    final c = app();
    final sub = c.listen(editorProvider('L1'), (_, _) {});
    addTearDown(sub.close);
    final ctl = c.read(editorProvider('L1').notifier);
    final before = await c.read(editorProvider('L1').future);

    ctl.apply((d) => d.splitGroup(0, 0, 1));
    ctl.apply((d) => d.retype(1, 'Shall we begin?'));
    expect(await ctl.save(), isTrue);

    expect(realigned, [(2650000, 4250000, 'Shall we begin?')], reason: '350 ms either side of the sentence');
    final st = c.read(editorProvider('L1')).value!;
    expect(st.dirty, isFalse);
    expect(st.revisionId, isNot(before.revisionId));
    expect(st.doc.sentences[1].wordText, 'Shall we begin?');
    expect(shape(st.doc)[0], ['Good', 'morning,', 'everyone.']);

    final lesson = await (db.select(db.lessons)..where((l) => l.id.equals('L1'))).getSingle();
    expect(lesson.activeRevisionId, st.revisionId);
    expect(lesson.status, 'ready', reason: 'the flagged word was retyped and re-timed');
    expect((await listRevisions(db, 'L1')).length, 2);

    ctl.undo();
    expect(c.read(editorProvider('L1')).value!.dirty, isTrue, reason: 'history survives a save');
  });

  test('the re-time window stops at the neighbouring sentences', () async {
    final c = app();
    final sub = c.listen(editorProvider('L1'), (_, _) {});
    addTearDown(sub.close);
    final ctl = c.read(editorProvider('L1').notifier);
    await c.read(editorProvider('L1').future);
    ctl.apply((d) => d.trimEnd(0, 2900000)); // sentence 1 now ends 100 ms before sentence 2
    ctl.apply((d) => d.retype(1, 'Shall we go?'));
    await ctl.save();
    expect(realigned.single.$1, 2900000);
  });

  test('a failed re-time keeps the edits and reports the error', () async {
    final c = app(failRealign: true);
    final sub = c.listen(editorProvider('L1'), (_, _) {});
    addTearDown(sub.close);
    final ctl = c.read(editorProvider('L1').notifier);
    await c.read(editorProvider('L1').future);

    ctl.apply((d) => d.retype(0, 'Good evening, everyone.'));
    expect(await ctl.save(), isFalse);
    final st = c.read(editorProvider('L1')).value!;
    expect(st.saving, isFalse);
    expect(st.dirty, isTrue);
    expect((st.error as WorkerException).code, 'model_missing');
    expect(st.doc.sentences[0].pendingText, 'Good evening, everyone.');
    expect((await listRevisions(db, 'L1')).length, 1, reason: 'nothing written');
  });

  test('restoring an older revision reloads it', () async {
    final c = app();
    final sub = c.listen(editorProvider('L1'), (_, _) {});
    addTearDown(sub.close);
    final ctl = c.read(editorProvider('L1').notifier);
    final first = await c.read(editorProvider('L1').future);
    ctl.apply((d) => d.joinSentences(0));
    await ctl.save();
    expect(c.read(editorProvider('L1')).value!.doc.sentences.length, 1);

    await ctl.restore(first.revisionId);
    final st = c.read(editorProvider('L1')).value!;
    expect(st.revisionId, first.revisionId);
    expect(st.doc.sentences.length, 2);
    expect(st.undo, isEmpty);
  });
}
