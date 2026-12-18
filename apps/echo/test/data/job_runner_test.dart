import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:echo/data/app_paths.dart';
import 'package:echo/data/database_provider.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/jobs/job_runner.dart';
import 'package:echo/platform/worker/worker_client.dart';
import 'package:echo/platform/worker/worker_provider.dart';
import 'package:echo_native/echo_native.dart' show FeatureFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/fake_worker.dart';

void main() {
  late Directory root;
  late EchoDatabase db;
  late File source;

  setUp(() {
    root = Directory.systemTemp.createTempSync('echo_jobs_');
    db = EchoDatabase(NativeDatabase.memory());
    source = File(p.join(root.path, 'my_meeting-clip.m4a'))..writeAsBytesSync(List.generate(4096, (i) => i % 256));
    ScriptedWorker.calls.clear();
  });
  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  ProviderContainer app({String? hangOn, String? crashOn, int crashes = 1}) {
    var crashed = 0;
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      appPathsProvider.overrideWithValue(AppPaths(Directory(p.join(root.path, 'data')))),
      workerClientProvider.overrideWith((ref) {
        final client = WorkerClient(() async {
          final crash = crashOn != null && crashed < crashes;
          if (crash) crashed++;
          return ScriptedWorker(hangOn: hangOn, crashOn: crash ? crashOn : null);
        });
        ref.onDispose(client.dispose);
        return client;
      }),
      jobRunnerProvider.overrideWith(() => JobRunner(analyzeFeatures: (input, output) async {
            File(output).writeAsBytesSync(sampleFeatureBytes());
            return 450;
          })),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  Future<JobView> settle(ProviderContainer c, String lessonId) async {
    for (var i = 0; i < 400; i++) {
      final v = c.read(jobRunnerProvider).values.where((v) => v.lessonId == lessonId);
      if (v.isNotEmpty && (v.first.state == JobState.done || v.first.state == JobState.failed)) return v.first;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('job did not finish');
  }

  test('an import becomes a lesson with speakers, segments and features', () async {
    final c = app();
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(source.path);
    final view = await settle(c, lessonId);
    expect(view.state, JobState.done);
    expect(ScriptedWorker.calls, ['prepare', 'transcribe', 'align', 'speakers', 'segment']);

    final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle();
    expect(lesson.title, 'My meeting clip');
    expect(lesson.status, 'needs_review');
    expect(lesson.activeRevisionId, isNotNull);

    final speakers = await (db.select(db.speakers)..where((s) => s.lessonId.equals(lessonId))).get();
    expect(speakers.map((s) => s.label), ['Speaker 1', 'Speaker 2']);
    expect(speakers.map((s) => s.baselineHz), [200, 110], reason: 'per-speaker median from the feature track');

    final segs = await (db.select(db.segments)..where((s) => s.revisionId.equals(lesson.activeRevisionId!))).get();
    int count(String t) => segs.where((s) => s.type == t).length;
    expect([count('sentence'), count('group'), count('word'), count('syllable'), count('phone')], [2, 3, 6, 6, 12]);
    final start = segs.firstWhere((s) => s.type == 'word' && s.segmentText == 'start?');
    expect(start.uncertain, isTrue);
    expect(jsonDecode(start.detailJson!)['asr'], 0.42);
    expect(start.startUs, 3350000);
    final sentence2 = segs.firstWhere((s) => s.type == 'sentence' && s.ordinal == 1);
    expect(sentence2.speakerId, speakers[1].id);
    final group = segs.firstWhere((s) => s.type == 'group' && s.ordinal == 0);
    expect(segs.where((s) => s.parentId == group.id).map((s) => s.segmentText), ['Good', 'morning,']);

    final media = await db.select(db.mediaItems).getSingle();
    expect(media.durationUs, 4500000);
    expect(File(p.join(root.path, 'data', media.relativePath)).readAsBytesSync(), source.readAsBytesSync());
    final track = await db.select(db.featureTracks).getSingle();
    expect(track.hopUs, 10000);
    final parsed = FeatureFile.parse(File(p.join(root.path, 'data', track.cachePath)).readAsBytesSync());
    expect(parsed.length, 450);

    final job = await db.select(db.jobs).getSingle();
    expect(job.stage, 'needs_review');
    expect(job.inputHash, media.checksum);
  });

  test('killing the app mid-job resumes from the unfinished step', () async {
    final first = app(hangOn: 'align');
    final lessonId = await first.read(jobRunnerProvider.notifier).startImport(source.path);
    for (var i = 0; i < 200 && !ScriptedWorker.calls.contains('align'); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(ScriptedWorker.calls, ['prepare', 'transcribe', 'align']);
    final mid = await db.select(db.jobs).getSingle();
    expect(mid.stage, 'aligning');
    first.dispose(); // the app is gone

    ScriptedWorker.calls.clear();
    final second = app();
    await second.read(jobRunnerProvider.notifier).resumeAll();
    final view = await settle(second, lessonId);
    expect(view.state, JobState.done);
    expect(ScriptedWorker.calls, ['align', 'speakers', 'segment'], reason: 'finished steps are not redone');
    final segs = await db.select(db.segments).get();
    expect(segs.where((s) => s.type == 'word'), hasLength(6));
  });

  test('a worker crash is retried on a fresh worker', () async {
    final c = app(crashOn: 'transcribe');
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(source.path);
    final view = await settle(c, lessonId);
    expect(view.state, JobState.done);
    expect(ScriptedWorker.calls.where((s) => s == 'transcribe'), hasLength(2));
  });

  test('a failure is recorded with its hint, and retry finishes the job', () async {
    final c = app(crashOn: 'align', crashes: 3);
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(source.path);
    final view = await settle(c, lessonId);
    expect(view.state, JobState.failed);
    expect(view.error!.code, 'worker_crashed');
    final job = await db.select(db.jobs).getSingle();
    expect(job.stage, 'failed');
    expect(jsonDecode(job.error!)['hint'], isNotEmpty);
    expect((await db.select(db.lessons).getSingle()).status, 'failed');

    await c.read(jobRunnerProvider.notifier).retry(job.id);
    final again = await settle(c, lessonId);
    expect(again.state, JobState.done);
    expect((await db.select(db.jobs).getSingle()).retryCount, 1);
  });

  test('cancel removes the lesson and the job folder', () async {
    final c = app(hangOn: 'transcribe');
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(source.path);
    for (var i = 0; i < 200 && !ScriptedWorker.calls.contains('transcribe'); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final job = await db.select(db.jobs).getSingle();
    await c.read(jobRunnerProvider.notifier).cancel(job.id);
    for (var i = 0; i < 200 && (await db.select(db.lessons).get()).isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(await db.select(db.lessons).get(), isEmpty);
    expect((await db.select(db.jobs).getSingle()).stage, 'cancelled');
    expect(Directory(p.join(root.path, 'data', 'jobs', job.id)).existsSync(), isFalse);
    expect(c.read(jobRunnerProvider).containsKey(job.id), isFalse);
    expect(lessonId, isNotEmpty);
  });

  test('a missing source file fails with a helpful message', () async {
    final c = app();
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(p.join(root.path, 'gone.mp3'));
    final view = await settle(c, lessonId);
    expect(view.state, JobState.failed);
    expect(view.error!.message, contains('no longer at'));
  });
}
