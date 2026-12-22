// Library with lessons, New lesson and Editor, in dark and light, plus the
// interactions they depend on. Update with: flutter test --update-goldens test/goldens
@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:echo/app/app.dart';
import 'package:echo/app/shell/app_shell.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/jobs/job_runner.dart';
import 'package:echo/data/lessons/lesson_document.dart';
import 'package:echo/data/lessons/lesson_import.dart';
import 'package:echo/features/editor/waveform.dart';
import 'package:echo/features/library/lesson_card.dart';
import 'package:echo/features/library/library_data.dart';
import 'package:echo/features/library/library_page.dart';
import 'package:echo/features/new_lesson/new_lesson_dialog.dart';
import 'package:echo/features/studio/studio_page.dart';
import 'package:echo/features/today/today_page.dart';
import 'package:echo/platform/worker/worker_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../support/fake_worker.dart';
import '../support/golden_support.dart';

/// Shows a fixed set of jobs instead of running any.
class _PresetRunner extends JobRunner {
  _PresetRunner(this.preset);
  final Map<String, JobView> preset;
  @override
  Map<String, JobView> build() => preset;

  /// Imports started from the dialog: recorded, not run.
  static final started = <String>[];
  @override
  Future<String> startImport(String source, {String? title, String sourceType = 'audio'}) async {
    started.add(source);
    return 'L-new';
  }
}

Future<void> _media(EchoDatabase db, String id, int durationUs) => db.into(db.mediaItems).insert(MediaItemsCompanion.insert(
      id: id,
      relativePath: 'media/$id.m4a',
      checksum: id,
      durationUs: durationUs,
      channels: 1,
      sampleRate: 16000,
      origin: 'import',
      createdAt: DateTime.utc(2026, 12, 1),
    ));

Future<void> _lesson(EchoDatabase db, String id, String title, {required String status, required int daysAgo, String source = 'audio', String tags = '[]'}) =>
    db.into(db.lessons).insert(LessonsCompanion.insert(
      id: id,
      title: title,
      sourceType: source,
      tagsJson: Value(tags),
      status: Value(status),
      createdAt: goldenNow.toUtc().subtract(Duration(days: daysAgo, minutes: int.parse(id.substring(1)))),
    ));

/// Four lessons, one in each state a card can show; with [scripts], an
/// idiom lesson and a conversation too.
Future<void> seedLibrary(EchoDatabase db, {bool scripts = false}) async {
  final now = DateTime.utc(2026, 12, 17);
  Future<void> imported(String id, String title, int seconds, {required bool review, required int daysAgo, String source = 'audio'}) async {
    await _lesson(db, id, title, status: 'preparing', daysAgo: daysAgo, source: source);
    await _media(db, 'M$id', seconds * 1000000);
    final lesson = sampleLesson()..['needs_review'] = review;
    await importLessonJson(db, lessonId: id, mediaId: 'M$id', lesson: lesson, now: now);
    await db.into(db.featureTracks).insert(FeatureTracksCompanion.insert(
          id: 'F$id',
          mediaId: 'M$id',
          kind: 'pitch',
          extractorVersion: 'echo-pitch-1',
          hopUs: 10000,
          cachePath: 'features/$id.ecft',
        ));
  }

  await imported('L1', 'Morning stand-up', 192, review: false, daysAgo: 0);
  await imported('L2', 'Interview — opening questions', 754, review: true, daysAgo: 1, source: 'video');
  await _lesson(db, 'L3', 'Podcast: small talk', status: 'preparing', daysAgo: 0);
  await db.into(db.jobs).insert(JobsCompanion.insert(
        id: 'J3',
        operation: 'import',
        inputHash: '',
        pipelineVersion: 'd3.1',
        stage: 'transcribing',
        progress: const Value(0.42),
        lessonId: const Value('L3'),
        updatedAt: now,
      ));
  await _lesson(db, 'L4', 'Voice memo 12', status: 'failed', daysAgo: 3);
  await db.into(db.jobs).insert(JobsCompanion.insert(
        id: 'J4',
        operation: 'import',
        inputHash: '',
        pipelineVersion: 'd3.1',
        stage: 'failed',
        error: Value(jsonEncode(const WorkerException('no_speech', 'Echo couldn\'t hear any speech in this file.', 'Check the file plays, then try again.').toJson())),
        lessonId: const Value('L4'),
        updatedAt: now,
      ));
  if (scripts) {
    await _lesson(db, 'L5', 'Idioms: touch base', status: 'ready', daysAgo: 2, source: 'script', tags: '["Idioms"]');
    await _lesson(db, 'L6', 'Interview: how I work', status: 'ready', daysAgo: 0, source: 'script', tags: '["Conversation"]');
  }
}

/// A speech-like envelope over the sample lesson's 4.5 s.
Waveform sampleWaveform() {
  const bucketUs = 5000, n = 900;
  final lo = Float32List(n), hi = Float32List(n);
  final lesson = sampleLesson();
  final words = (lesson['words'] as List).cast<Map<String, dynamic>>();
  final rnd = math.Random(3);
  for (var i = 0; i < n; i++) {
    final t = i * bucketUs / 1e6;
    var a = 0.01 + rnd.nextDouble() * 0.01;
    for (final w in words) {
      final s = (w['start'] as num).toDouble(), e = (w['end'] as num).toDouble();
      if (t >= s && t < e) a = (0.25 + 0.5 * math.sin((t - s) / (e - s) * math.pi)) * (0.6 + rnd.nextDouble() * 0.4);
    }
    hi[i] = a;
    lo[i] = -a * (0.85 + rnd.nextDouble() * 0.15);
  }
  return Waveform(min: lo, max: hi, bucketUs: bucketUs, durationUs: n * bucketUs);
}

void main() {
  setUpAll(loadGoldenFonts);

  Future<TestData> pumpApp(
    WidgetTester tester,
    String location, {
    String theme = 'dark',
    Future<void> Function(TestData)? seed,
    Map<String, JobView> jobs = const {},
    FakeLessonPlayer? player,
  }) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = TestData();
    if (seed != null) await seed(data);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...await appOverrides(data, theme: theme, player: player),
        jobRunnerProvider.overrideWith(() => _PresetRunner(jobs)),
        coverContourProvider.overrideWith((ref, path) async => sampleContour(path.hashCode)),
        waveformProvider.overrideWith((ref, path) async => sampleWaveform()),
      ],
      child: EchoApp(initialLocation: location),
    ));
    await tester.pumpAndSettle();
    return data;
  }

  final preparing = {
    'J3': const JobView(jobId: 'J3', lessonId: 'L3', step: ImportStep.transcribe, progress: 0.42),
  };

  for (final theme in ['dark', 'light']) {
    testWidgets('library with lessons · $theme', (tester) async {
      await pumpApp(tester, '/library', theme: theme, seed: (d) => seedLibrary(d.db, scripts: true), jobs: preparing);
      expect(find.text('Morning stand-up'), findsOneWidget);
      expect(find.text('Transcribing'), findsOneWidget, reason: 'live step from the job runner');
      expect(find.text('Echo couldn\'t hear any speech in this file.'), findsOneWidget);
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/library_lessons_$theme.png'));
      await unmountApp(tester);
    });

    testWidgets('editor · $theme', (tester) async {
      await pumpApp(tester, editorPath('L1'), theme: theme, seed: (d) async {
        await seedLibrary(d.db);
        d.paths.jobDir('J1').createSync(recursive: true);
        await d.db.into(d.db.jobs).insert(JobsCompanion.insert(
              id: 'J1',
              operation: 'import',
              inputHash: 'abc',
              pipelineVersion: 'd3.1',
              stage: 'ready',
              lessonId: const Value('L1'),
              updatedAt: DateTime.utc(2026, 12, 17),
            ));
      });
      // Select the flagged word so its reasons show in the toolbar.
      await tester.tap(find.text('start?'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/editor_$theme.png'));
      await unmountApp(tester);
    });
  }

  testWidgets('library filters and search', (tester) async {
    await pumpApp(tester, '/library', seed: (d) => seedLibrary(d.db), jobs: preparing);
    await tester.tap(find.text('Failed'));
    await tester.pumpAndSettle();
    expect(find.text('Voice memo 12'), findsOneWidget);
    expect(find.text('Morning stand-up'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.enterText(find.byType(TextField).first, 'start');
    await tester.pumpAndSettle();
    expect(find.text('Morning stand-up'), findsOneWidget, reason: 'transcript words are searched');
    expect(find.text('Voice memo 12'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('rename and delete from the card menu', (tester) async {
    final data = await pumpApp(tester, '/library', seed: (d) => seedLibrary(d.db), jobs: preparing);
    final card = find.ancestor(of: find.text('Morning stand-up'), matching: find.byType(LessonCard));
    await tester.tap(find.descendant(of: card, matching: find.byTooltip('More')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Daily stand-up');
    await tester.tap(find.text('Rename').last);
    await tester.pumpAndSettle();
    expect(find.text('Daily stand-up'), findsOneWidget);

    final card2 = find.ancestor(of: find.text('Daily stand-up'), matching: find.byType(LessonCard));
    await tester.tap(find.descendant(of: card2, matching: find.byTooltip('More')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Daily stand-up"?'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('Daily stand-up'), findsNothing);
    expect(await (data.db.select(data.db.lessons)..where((l) => l.id.equals('L1'))).get(), isEmpty);
    await tester.pump(const Duration(seconds: 5)); // toast
    await unmountApp(tester);
  });

  testWidgets('new lesson · probed file', (tester) async {
    await pumpApp(tester, '/library');
    final dir = Directory.systemTemp.createTempSync('echo_drop_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'team_meeting-2026.m4a'))..writeAsBytesSync(Uint8List(3 * 1024 * 1024));

    final context = tester.element(find.byType(LibraryPage));
    await tester.runAsync(() async {
      showNewLessonDialog(context, file: file.path);
      // The dialog reads the file size and asks the worker; both are real async.
      for (var i = 0; i < 50 && find.text('Storage needed').evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Team meeting 2026'), findsOneWidget, reason: 'title from the file name');
    expect(find.text('12 min 34 s'), findsOneWidget);
    expect(find.textContaining('on this PC'), findsOneWidget);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/new_lesson_dark.png'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await unmountApp(tester);
  });

  Future<void> openDialog(WidgetTester tester, Type page, String file) async {
    final context = tester.element(find.byType(page));
    await tester.runAsync(() async {
      showNewLessonDialog(context, file: file);
      for (var i = 0; i < 50 && find.text('Storage needed').evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
  }

  String location(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(AppShell))).routerDelegate.currentConfiguration.uri.path;

  testWidgets('new lesson · started from another page, it goes to the Library to show the progress', (tester) async {
    await pumpApp(tester, '/today');
    final dir = Directory.systemTemp.createTempSync('echo_lab_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'standup.mp4'))..writeAsBytesSync(Uint8List(1024));
    _PresetRunner.started.clear();
    await openDialog(tester, TodayPage, file.path);
    await tester.tap(find.text('Prepare lesson'));
    await tester.pumpAndSettle();
    expect(_PresetRunner.started, [file.path]);
    expect(location(tester), '/library');
    expect(find.byType(LibraryPage), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('new lesson · a file already imported offers to open that lesson', (tester) async {
    final dir = Directory.systemTemp.createTempSync('echo_again_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'Morning.m4a'))..writeAsBytesSync(Uint8List(1024));
    await pumpApp(tester, '/library', seed: (d) async {
      await seedLibrary(d.db);
      await d.db.into(d.db.jobs).insert(JobsCompanion.insert(
            id: 'J1',
            operation: 'import',
            inputHash: '',
            pipelineVersion: 'd3.1',
            stage: 'ready',
            lessonId: const Value('L1'),
            // Another spelling of the same Windows path.
            checkpointJson: Value(jsonEncode({'source': file.path.toUpperCase()})),
            updatedAt: DateTime.utc(2026, 12, 17),
          ));
    });
    await openDialog(tester, LibraryPage, file.path);
    expect(find.text('This file is already in your Library as “Morning stand-up”.'), findsOneWidget);
    expect(find.text('Import again'), findsOneWidget);
    await tester.tap(find.text('Open it'));
    await tester.pumpAndSettle();
    expect(location(tester), studioPath('L1'));
    await unmountApp(tester);
  });

  testWidgets('new lesson · unsupported file explains itself', (tester) async {
    await pumpApp(tester, '/library');
    final context = tester.element(find.byType(LibraryPage));
    await tester.runAsync(() async {
      showNewLessonDialog(context, file: r'C:\notes\agenda.docx');
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Echo can\'t open .docx files.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await unmountApp(tester);
  });

  testWidgets('editor keyboard: split, merge, undo, preview, save', (tester) async {
    final player = FakeLessonPlayer();
    final data = await pumpApp(tester, editorPath('L1'), player: player, seed: (d) async {
      await seedLibrary(d.db);
      d.paths.jobDir('J1').createSync(recursive: true);
      await d.db.into(d.db.jobs).insert(JobsCompanion.insert(
            id: 'J1',
            operation: 'import',
            inputHash: 'abc',
            pipelineVersion: 'd3.1',
            stage: 'ready',
            lessonId: const Value('L1'),
            updatedAt: DateTime.utc(2026, 12, 17),
          ));
    });

    // Second sentence, third word ("start?"), then split before it.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pumpAndSettle();
    expect(player.played.last, (3350000 - 1200000, 3350000 + 1200000), reason: 'preview around the new cut');
    expect(player.loaded, p.join(data.paths.jobDir('J1').path, 'audio.wav'));

    await tester.sendKeyEvent(LogicalKeyboardKey.keyC); // the flagged word is right
    await tester.pumpAndSettle();
    expect(find.text('1 to check'), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('1 to check'), findsOneWidget, reason: 'undo restores the flag');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('Saved as a new version'), findsOneWidget);

    final lesson = await (data.db.select(data.db.lessons)..where((l) => l.id.equals('L1'))).getSingle();
    final doc = await loadLessonDocument(data.db, lesson.activeRevisionId!);
    expect(doc.sentences[1].groups.map((g) => g.map((w) => w.text).join(' ')), ['Shall we', 'start?']);
    await tester.pump(const Duration(seconds: 5)); // toast
    await unmountApp(tester);
  });

  testWidgets('leaving the editor with unsaved edits asks first', (tester) async {
    await pumpApp(tester, editorPath('L1'), seed: (d) async {
      await seedLibrary(d.db);
      d.paths.jobDir('J1').createSync(recursive: true);
      await d.db.into(d.db.jobs).insert(JobsCompanion.insert(
            id: 'J1',
            operation: 'import',
            inputHash: 'abc',
            pipelineVersion: 'd3.1',
            stage: 'ready',
            lessonId: const Value('L1'),
            updatedAt: DateTime.utc(2026, 12, 17),
          ));
    });
    await tester.tap(find.text('All look right'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back to Library'));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('EDITOR'), findsOneWidget, reason: 'stayed');

    await tester.tap(find.text('Library').last); // the nav rail
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('Morning stand-up'), findsOneWidget, reason: 'back in the Library');
    await unmountApp(tester);
  });

  testWidgets('Practice from the editor saves first, then opens the Studio', (tester) async {
    final data = await pumpApp(tester, editorPath('L1'), seed: (d) async {
      await seedLibrary(d.db);
      d.paths.jobDir('J1').createSync(recursive: true);
      await d.db.into(d.db.jobs).insert(JobsCompanion.insert(
            id: 'J1',
            operation: 'import',
            inputHash: 'abc',
            pipelineVersion: 'd3.1',
            stage: 'ready',
            lessonId: const Value('L1'),
            updatedAt: DateTime.utc(2026, 12, 17),
          ));
    });
    await tester.tap(find.text('All look right'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsNothing, reason: 'saved, so nothing to lose');
    expect(find.byType(StudioPage), findsOneWidget);
    expect(find.text('EDITOR'), findsNothing);
    final lesson = await (data.db.select(data.db.lessons)..where((l) => l.id.equals('L1'))).getSingle();
    expect(lesson.status, 'ready', reason: 'the checked words were saved');
    await tester.pump(const Duration(seconds: 5)); // toast
    await unmountApp(tester);
  });

  testWidgets('card menu: Practice and Open editor go where they say', (tester) async {
    await pumpApp(tester, '/library', seed: (d) => seedLibrary(d.db), jobs: preparing);
    Future<void> menu(String title, String item) async {
      final card = find.ancestor(of: find.text(title), matching: find.byType(LessonCard));
      await tester.tap(find.descendant(of: card, matching: find.byTooltip('More')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    // L1 has no words to check: its default is practice, but the menu can still edit it.
    await menu('Morning stand-up', 'Open editor');
    expect(find.text('EDITOR'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to Library'));
    await tester.pumpAndSettle();

    // L2 has words to check: its default is the editor, but the menu can practice it.
    await menu('Interview — opening questions', 'Practice');
    expect(find.byType(StudioPage), findsOneWidget);
    await unmountApp(tester);
  });
}
