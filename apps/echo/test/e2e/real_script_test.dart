// End-to-end D5 check with the real speech worker, Kokoro and native
// analysis: an idiom set is voiced and becomes a lesson the Studio can open,
// one sentence per line, each knowing its idiom.
//
// Opt-in (needs the worker venv, its models and a Windows build):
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
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/features/studio/studio_data.dart';
import 'package:echo/platform/worker/worker_locator.dart';
import 'package:echo/platform/worker/worker_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final command = locateWorker();

  test(
    'an idiom set is voiced and becomes a lesson with one sentence per line',
    () async {
      final root = Directory.systemTemp.createTempSync('echo_e2e_script_');
      final db = EchoDatabase(NativeDatabase(File('${root.path}/echo.sqlite')));
      final paths = AppPaths(root);
      final app = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db), appPathsProvider.overrideWithValue(paths), workerCommandProvider.overrideWithValue(command)]);
      addTearDown(() async {
        app.dispose();
        await db.close();
        try {
          root.deleteSync(recursive: true);
        } catch (_) {}
      });

      const set = IdiomSet(
        title: 'Interview: teamwork',
        voice: 'am_michael',
        idioms: [
          Idiom(
            phrase: 'touch base',
            meaning: 'make brief contact',
            examples: ['I just wanted to touch base and see if you had a chance to review the latest version.', 'Let’s touch base next week.'],
          ),
          Idiom(phrase: 'on the same page', meaning: 'agreeing', examples: ['I want to make sure we’re on the same page.']),
        ],
      );
      final lessonId = await app.read(jobRunnerProvider.notifier).startScript(set);
      JobView? view;
      for (var i = 0; i < 1200; i++) {
        view = app.read(jobRunnerProvider)[app.read(jobRunnerProvider).keys.firstOrNull];
        if (view != null && (view.state == JobState.done || view.state == JobState.failed)) break;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      expect(view?.error, isNull);
      expect(view?.state, JobState.done);

      final lesson = await loadStudioLesson(db, paths, lessonId);
      expect(lesson.sentences.map((s) => s.text), [
        'touch base',
        'I just wanted to touch base and see if you had a chance to review the latest version.',
        'Let’s touch base next week.',
        'on the same page',
        'I want to make sure we’re on the same page.',
      ]);
      expect(lesson.sentences.map((s) => (s.note!.idiom, s.note!.isPhrase)), [(0, true), (0, false), (0, false), (1, true), (1, false)]);
      expect(lesson.speakerLabels.values, ['Michael (synthetic)']);
      expect(phraseSpan([for (final w in lesson.sentences[4].words) w.text], 'on the same page'), {6, 7, 8, 9});
      // The melody was measured: the voice has pitch in every line.
      for (final s in lesson.sentences) {
        final track = lesson.track(s.speakerId);
        final voiced = [for (var t = s.startUs; t < s.endUs; t += track.hopUs) track.hz[t ~/ track.hopUs]].where((h) => h > 0).length;
        expect(voiced, greaterThan(10), reason: s.text);
      }
    },
    skip: command == null ? 'speech worker not found' : null,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
