import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:echo/data/app_paths.dart';
import 'package:echo/data/database_provider.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/jobs/job_runner.dart';
import 'package:echo/data/lessons/conversation.dart';
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/data/lessons/lesson_document.dart';
import 'package:echo/features/studio/studio_data.dart';
import 'package:echo/features/library/library_data.dart';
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
    ScriptedWorker.lastScript = null;
    ScriptedWorker.extractFails = false;
  });
  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  ProviderContainer app({String? hangOn, String? crashOn, int crashes = 1}) {
    var crashed = 0;
    final c = ProviderContainer(
      overrides: [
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
        jobRunnerProvider.overrideWith(
          () => JobRunner(
            analyzeFeatures: (input, output) async {
              File(output).writeAsBytesSync(sampleFeatureBytes());
              return 450;
            },
          ),
        ),
      ],
    );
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

  test('an idiom set is voiced, then becomes a lesson whose sentences know their idiom', () async {
    final c = app();
    const set = IdiomSet(
      title: ' Interview: greetings ',
      voice: 'am_michael',
      speed: 0.9,
      idioms: [
        Idiom(phrase: 'good morning', meaning: 'a greeting', examples: ['Good morning, everyone.', '']),
        Idiom(phrase: ''),
      ],
    );
    final lessonId = await c.read(jobRunnerProvider.notifier).startScript(set);
    final view = await settle(c, lessonId);
    expect(view.state, JobState.done);
    expect(ScriptedWorker.calls, ['synthesize', 'prepare', 'transcribe', 'align', 'speakers', 'segment']);
    expect(ScriptedWorker.lastScript, {
      'kind': 'idioms',
      'title': 'Interview: greetings',
      'voice': 'am_michael',
      'speed': 0.9,
      'idioms': [
        {
          'phrase': 'good morning',
          'meaning': 'a greeting',
          'examples': ['Good morning, everyone.'],
        },
      ],
    }, reason: 'tidied: no empty cards or blank lines');

    final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle();
    expect((lesson.title, lesson.sourceType, lesson.status, lesson.tagsJson), ('Interview: greetings', 'script', 'ready', '["Idioms"]'));
    final speaker = await db.select(db.speakers).getSingle();
    expect((speaker.label, speaker.isSynthetic, speaker.voiceId), ('Heart (synthetic)', true, 'af_heart'));
    final revision = await db.select(db.revisions).getSingle();
    expect(revision.voice, 'af_heart');
    expect(revision.originalText, 'good morning = a greeting\nGood morning, everyone.');
    final media = await db.select(db.mediaItems).getSingle();
    expect(media.origin, 'tts');
    final job = await db.select(db.jobs).getSingle();
    expect(File(p.join(root.path, 'data', 'jobs', job.id, 'synth.wav')).existsSync(), isFalse, reason: 'stored as media, then tidied away');

    final studio = await loadStudioLesson(db, AppPaths(Directory(p.join(root.path, 'data'))), lessonId);
    expect(studio.sentences.map((s) => (s.note?.idiom, s.note?.isPhrase, s.note?.meaning)), [(0, false, 'a greeting'), (1, false, 'suggests doing something together')]);

    // Imports of recordings still estimate from recordings only.
    expect(await c.read(importSpeedProvider.future), defaultImportSpeed);
  });

  test('an idiom lesson edited: voiced again in its own job, earlier practice kept', () async {
    final c = app();
    const first = IdiomSet(
      title: 'Greetings',
      idioms: [
        Idiom(phrase: 'good morning', meaning: 'a greeting', examples: ['Good morning, everyone.']),
      ],
    );
    final lessonId = await c.read(jobRunnerProvider.notifier).startScript(first);
    await settle(c, lessonId);
    final before = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle();
    final firstSentence = await (db.select(db.segments)..where((s) => s.revisionId.equals(before.activeRevisionId!))).get();
    await db
        .into(db.attempts)
        .insert(AttemptsCompanion.insert(id: 'take-1', segmentId: firstSentence.first.id, revisionId: before.activeRevisionId!, mode: 'echo', status: 'ok', createdAt: DateTime.utc(2026, 12, 20)));

    // What the editor opens with.
    final read = await idiomSetOf(db, lessonId);
    expect(read?.title, 'Greetings');
    expect(read?.idioms.single.phrase, 'good morning');

    ScriptedWorker.calls.clear();
    const second = IdiomSet(
      title: 'Greetings, again',
      voice: 'am_puck',
      idioms: [
        Idiom(phrase: 'good morning', meaning: 'a greeting', examples: ['Good morning, everyone.']),
        Idiom(phrase: 'shall we', meaning: 'let us start', examples: ['Shall we begin?']),
      ],
    );
    expect(await c.read(jobRunnerProvider.notifier).revoice(lessonId, second), lessonId);
    final view = await settle(c, lessonId);
    expect(view.state, JobState.done);
    expect(ScriptedWorker.calls, ['synthesize', 'prepare', 'transcribe', 'align', 'speakers', 'segment'], reason: 'every step again');
    expect(ScriptedWorker.lastScript?['voice'], 'am_puck');
    expect(await db.select(db.jobs).get(), hasLength(1), reason: 'the same job: the lesson has one');

    final after = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle();
    expect((after.title, after.status), ('Greetings, again', 'ready'));
    expect(after.activeRevisionId, isNot(before.activeRevisionId));
    expect((await db.select(db.revisions).get()).map((r) => r.id), unorderedEquals([before.activeRevisionId, after.activeRevisionId]));
    expect((await db.select(db.attempts).getSingle()).id, 'take-1', reason: 'practice on the first version stays');
    expect((await idiomSetOf(db, lessonId))?.idioms, hasLength(2));

    // The Studio shows only the voice of the current version.
    final studio = await loadStudioLesson(db, AppPaths(Directory(p.join(root.path, 'data'))), lessonId);
    expect(studio.revisionId, after.activeRevisionId);
    expect(studio.speakerLabels, hasLength(1));
    expect(studio.isIdioms, isTrue);
  });

  test('an idiom lesson saved in the Editor stays an idiom lesson', () async {
    final c = app();
    const set = IdiomSet(
      title: 'Greetings',
      idioms: [
        Idiom(phrase: 'good morning', meaning: 'a greeting', examples: ['Good morning, everyone.']),
        Idiom(phrase: 'shall we', meaning: 'suggests doing something together', examples: ['Shall we start?']),
      ],
    );
    final lessonId = await c.read(jobRunnerProvider.notifier).startScript(set);
    await settle(c, lessonId);
    final paths = AppPaths(Directory(p.join(root.path, 'data')));
    final revisionId = (await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle()).activeRevisionId!;

    // The first sentence deleted in the Editor.
    final doc = await loadLessonDocument(db, revisionId);
    await saveLessonDocument(db, lessonId: lessonId, baseRevisionId: revisionId, doc: doc.removeSentence(0));
    final studio = await loadStudioLesson(db, paths, lessonId);
    expect(studio.isIdioms, isTrue, reason: 'Edit idioms stays');
    expect(studio.sentences.map((s) => s.note?.phrase), ['shall we'], reason: 'the other sentence keeps its idiom');

    // Saved by an Echo that dropped the notes: each sentence found again in the set.
    await (db.update(db.segments)..where((s) => s.type.equals('sentence'))).write(const SegmentsCompanion(detailJson: Value(null)));
    final repaired = await loadStudioLesson(db, paths, lessonId);
    expect(repaired.isIdioms, isTrue);
    expect(repaired.sentences.map((s) => (s.note?.idiom, s.note?.role, s.note?.meaning)), [(1, NoteRole.example, 'suggests doing something together')]);
  });

  test('a conversation is voiced in two voices; the learner practises their lines after the other person', () async {
    final c = app();
    const talk = Conversation(
      title: 'First meeting',
      speakers: [
        ConversationSpeaker(name: 'Interviewer', voice: 'af_heart'),
        ConversationSpeaker(name: 'You', voice: 'am_michael', me: true),
      ],
      turns: [
        ConversationTurn(speaker: 0, text: 'Good morning, everyone.'),
        ConversationTurn(speaker: 1, text: 'Shall we start?'),
      ],
      idioms: [
        Idiom(phrase: 'shall we', meaning: 'let us begin'),
        Idiom(phrase: 'touch base', meaning: 'check in briefly'),
      ],
    );
    final lessonId = await c.read(jobRunnerProvider.notifier).startScript(talk);
    await settle(c, lessonId);
    expect(ScriptedWorker.lastScript?['kind'], 'conversation');
    expect(ScriptedWorker.lastScript?['voice'], 'am_michael', reason: 'the learner’s voice is the lesson’s');

    final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle();
    expect(lesson.tagsJson, '["Conversation"]');
    expect((await conversationOf(db, lessonId))?.turns, talk.turns, reason: 'the page edits what was voiced');
    expect(await idiomSetOf(db, lessonId), isNull);

    final studio = await loadStudioLesson(db, AppPaths(Directory(p.join(root.path, 'data'))), lessonId);
    expect((studio.isConversation, studio.isIdioms), (true, false));
    expect(studio.speakerLabels.values, ['Interviewer', 'You']);
    expect(studio.myLines, [1]);
    expect(studio.resumeSentence, 1, reason: 'opens on the learner’s line');
    expect(studio.cueOf(1), (0, 0), reason: 'the interviewer’s line comes before it');
    expect(studio.sentences[1].turn?.idioms.map((i) => i.phrase), ['shall we'], reason: 'only the idioms the line uses');
    expect(whereInLesson(studio, 1), [('Your line 1', false), (' of 1', true)]);
    expect(whereInLesson(studio, 0).single.$1, 'Interviewer’s line');

    // Saved in the Editor: still a conversation.
    final doc = await loadLessonDocument(db, lesson.activeRevisionId!);
    await saveLessonDocument(db, lessonId: lessonId, baseRevisionId: lesson.activeRevisionId!, doc: doc);
    final again = await loadStudioLesson(db, AppPaths(Directory(p.join(root.path, 'data'))), lessonId);
    expect(again.myLines, [1]);
  });

  test('the same file imported twice: two lessons, each listed once, deleted on its own', () async {
    final c = app();
    final a = await c.read(jobRunnerProvider.notifier).startImport(source.path);
    await settle(c, a);
    final b = await c.read(jobRunnerProvider.notifier).startImport(source.path);
    await settle(c, b);

    expect(await db.select(db.featureTracks).get(), hasLength(1), reason: 'one pitch track for the one stored file');
    expect((await lessonSummaries(db).get()).map((l) => l.id), unorderedEquals([a, b]), reason: 'each lesson once');
    expect((await lessonFromSource(db, source.path))?.id, b, reason: 'the newest lesson from that file');

    await c.read(jobRunnerProvider.notifier).deleteLesson(b);
    expect((await lessonSummaries(db).get()).map((l) => l.id), [a], reason: 'the other lesson stays');
    expect((await lessonFromSource(db, source.path))?.id, a);
  });

  test('from a video, only the audio track is stored', () async {
    final video = File(p.join(root.path, 'team call.mp4'))..writeAsBytesSync(List.generate(8192, (i) => i % 251));
    final c = app();
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(video.path, sourceType: 'video');
    expect((await settle(c, lessonId)).state, JobState.done);
    expect(ScriptedWorker.calls.first, 'extract_audio');
    expect(ScriptedWorker.calls.skip(1), ['prepare', 'transcribe', 'align', 'speakers', 'segment']);

    final media = await db.select(db.mediaItems).getSingle();
    expect(media.relativePath, endsWith('.mka'));
    final stored = File(p.join(root.path, 'data', media.relativePath));
    expect(stored.lengthSync(), 2048, reason: 'the audio track, not the 8 KB video');
    expect(
      Directory(p.join(root.path, 'data')).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('source-audio.mka')),
      isEmpty,
      reason: 'the extracted file is moved into storage, not left in the job folder',
    );
  });

  test('if the audio track cannot be copied out, the whole video is stored', () async {
    ScriptedWorker.extractFails = true;
    final video = File(p.join(root.path, 'odd.mkv'))..writeAsBytesSync(List.generate(8192, (i) => i % 251));
    final c = app();
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(video.path, sourceType: 'video');
    expect((await settle(c, lessonId)).state, JobState.done);
    final media = await db.select(db.mediaItems).getSingle();
    expect(File(p.join(root.path, 'data', media.relativePath)).readAsBytesSync(), video.readAsBytesSync());
  });

  test('audio files are stored whole, without asking the worker', () async {
    final c = app();
    final lessonId = await c.read(jobRunnerProvider.notifier).startImport(source.path);
    await settle(c, lessonId);
    expect(ScriptedWorker.calls, isNot(contains('extract_audio')));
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
