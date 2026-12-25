// End-to-end D3 check with the real speech worker and native analysis:
// a multi-speaker file is imported, the app is "killed" mid-transcription,
// the job resumes, and the lesson is edited and saved with real re-timing.
//
// Opt-in (needs the worker venv, its models and a Windows build):
//   $env:ECHO_E2E_MEDIA = "C:\path\to\three_speakers.m4a"
//   $env:PATH = "$PWD\build\windows\x64\runner\Debug;$env:PATH"   # echo_native.dll
//   flutter test test/e2e --tags e2e
@Tags(['e2e'])
library;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:echo/data/app_paths.dart';
import 'package:echo/data/database_provider.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/jobs/job_runner.dart';
import 'package:echo/data/lessons/lesson_document.dart';
import 'package:echo/features/editor/editor_controller.dart';
import 'package:echo/platform/worker/worker_locator.dart';
import 'package:echo/platform/worker/worker_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final media = Platform.environment['ECHO_E2E_MEDIA'];
  final command = locateWorker();
  final skip = media == null || !File(media).existsSync()
      ? 'set ECHO_E2E_MEDIA to a multi-speaker recording'
      : command == null
      ? 'speech worker not found'
      : null;

  test(
    'a multi-speaker file becomes an editable lesson, surviving a kill mid-job',
    () async {
      final root = Directory.systemTemp.createTempSync('echo_e2e_');
      final dbFile = File('${root.path}/echo.sqlite');
      addTearDown(() {
        try {
          root.deleteSync(recursive: true);
        } catch (_) {}
      });

      // One "app run": its own database connection, worker process and runner.
      (ProviderContainer, EchoDatabase) launch() {
        final db = EchoDatabase(NativeDatabase(dbFile));
        final c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db), appPathsProvider.overrideWithValue(AppPaths(root)), workerCommandProvider.overrideWithValue(command)]);
        return (c, db);
      }

      Future<Job> jobOf(EchoDatabase db, String lessonId) => (db.select(db.jobs)..where((j) => j.lessonId.equals(lessonId))).getSingle();

      // Run 1: start, then die while transcribing.
      var (app, db) = launch();
      final lessonId = await app.read(jobRunnerProvider.notifier).startImport(media!, title: 'Three speakers');
      final sw = Stopwatch()..start();
      while ((app.read(jobRunnerProvider).values.firstOrNull?.step) != ImportStep.transcribe) {
        expect(sw.elapsed, lessThan(const Duration(minutes: 2)), reason: 'reach transcription');
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      await Future<void>.delayed(const Duration(seconds: 4)); // some segments get saved
      app.dispose(); // the app is gone; the worker is asked to stop
      await db.close();
      expect((await _peek(dbFile, lessonId)).stage, 'transcribing', reason: 'left mid-job, resumable');

      // Run 2: resume on start-up.
      (app, db) = launch();
      addTearDown(() async {
        app.dispose();
        await db.close();
      });
      await app.read(jobRunnerProvider.notifier).resumeAll();
      sw.reset();
      while (true) {
        final job = await jobOf(db, lessonId);
        if (job.stage == 'ready' || job.stage == 'needs_review') break;
        expect(job.stage, isNot('failed'), reason: job.error);
        expect(sw.elapsed, lessThan(const Duration(minutes: 8)));
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }

      final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle();
      final doc = await loadLessonDocument(db, lesson.activeRevisionId!);
      final speakers = doc.sentences.map((s) => s.speakerId).toSet();
      // ignore: avoid_print
      print(
        '${doc.sentences.length} sentences, ${speakers.length} speakers, ${doc.uncertainCount} words to check:\n'
        '${doc.sentences.map((s) => '  [${doc.speakerLabels[s.speakerId]}] ${s.groups.map((g) => g.map((w) => w.text).join(' ')).join(' | ')}').join('\n')}',
      );
      expect(speakers.length, greaterThanOrEqualTo(2), reason: 'a multi-speaker file');
      expect(doc.sentences.every((s) => s.words.every((w) => w.endUs > w.startUs)), isTrue);

      // Edit: retype the first sentence (drop its last word) and save; the real
      // aligner re-times just that sentence.
      final sub = app.listen(editorProvider(lessonId), (_, _) {});
      addTearDown(sub.close);
      final editor = app.read(editorProvider(lessonId).notifier);
      final st = await app.read(editorProvider(lessonId).future);
      expect(st.audioPath, isNotNull);
      final first = st.doc.sentences.first;
      final words = first.wordText.split(' ');
      final edited = words.length > 2 ? words.sublist(0, words.length - 1).join(' ') : '${first.wordText} again';
      editor.apply((d) => d.retype(0, edited).splitGroup(1, 0, 1));
      expect(await editor.save(), isTrue, reason: '${app.read(editorProvider(lessonId)).value?.error}');

      final saved = app.read(editorProvider(lessonId)).value!;
      expect(saved.doc.sentences.first.wordText, edited);
      final w0 = saved.doc.sentences.first.words;
      expect(w0.first.startUs, greaterThanOrEqualTo(first.startUs - realignPadUs));
      expect(w0.last.endUs, lessThanOrEqualTo(doc.sentences[1].startUs));
      expect(w0.every((w) => w.phones.isNotEmpty), isTrue, reason: 'phones and syllables come back from the aligner');
      expect((await listRevisions(db, lessonId)).length, 2);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 12)),
  );
}

/// Reads a lesson's job from a closed database file.
Future<Job> _peek(File dbFile, String lessonId) async {
  final db = EchoDatabase(NativeDatabase(dbFile));
  try {
    return await (db.select(db.jobs)..where((j) => j.lessonId.equals(lessonId))).getSingle();
  } finally {
    await db.close();
  }
}
