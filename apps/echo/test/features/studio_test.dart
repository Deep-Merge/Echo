// Studio behaviour with a fake engine and worker, including spec §11
// regression items 6 (sync under seek, loop and speed) and 7 (graphs stay
// under their words at any width and text size).

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/data/db/database.dart' show LessonsCompanion;
import 'package:echo/features/library/lesson_card.dart';
import 'package:echo/features/library/library_data.dart';
import 'package:echo/design/components/components.dart';
import 'package:echo/features/studio/coach_panel.dart';
import 'package:echo/features/studio/melody_graph.dart';
import 'package:echo/features/studio/stage_layout.dart';
import 'package:echo/features/studio/sentences_column.dart';
import 'package:echo/features/studio/studio_controller.dart';
import 'package:echo/features/studio/studio_page.dart';
import 'package:echo/features/studio/studio_script.dart';
import 'package:echo/features/studio/take_overlay.dart';
import 'package:echo/features/studio/transport_bar.dart';
import 'package:echo/platform/device.dart';
import 'package:echo/platform/studio_audio.dart';
import 'package:echo/practice/score.dart';
import 'package:echo/practice/prosody.dart';
import 'package:echo/practice/take_analysis.dart';
import 'package:echo_native/echo_native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/golden_support.dart';
import '../support/studio_support.dart';

/// "Good morning, everyone." with "morning" falling where the original rises.
final fallingMorning = FakeTake(
  [('Good', 0.3, 0.6), ('morning,', 0.6, 1.1), ('everyone.', 1.2, 1.8)],
  (t) => t >= 0.3 && t < 0.6
      ? 120
      : t >= 0.6 && t < 1.1
          ? 140 - 30 * (t - 0.6) / 0.5
          : t >= 1.2 && t < 1.8
              ? 135 - 35 * (t - 1.2) / 0.6
              : 0,
);

Future<(TestData, FakeStudioAudio, List<(String, String)>)> pumpStudio(
  WidgetTester tester, {
  FakeTake? take,
  Size size = const Size(1440, 900),
  String theme = 'dark',
  Map<String, Object> prefs = const {},
  List<Override> extra = const [],
  bool idioms = false,
  bool conversation = false,
  bool longAnswer = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  await seedStudioLesson(data, idioms: idioms, conversation: conversation, longAnswer: longAnswer);
  final audio = FakeStudioAudio(take: take);
  final analyzed = <(String, String)>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...await appOverrides(data, theme: theme, prefs: prefs),
        studioAudioProvider.overrideWithValue(audio),
        takeAnalyzerProvider.overrideWithValue((path, text) async {
          analyzed.add((path, text));
          return audio.take!.content(text.split(' '));
        }),
        ...extra,
      ],
      child: EchoApp(initialLocation: studioPath('L1')),
    ),
  );
  await tester.pumpAndSettle();
  return (data, audio, analyzed);
}

/// A word label under the melody graph (the script shows the same words).
Finder onStage(String text) => find.descendant(of: find.byType(MelodyGraph), matching: find.text(text));

/// A word in the script above the graph.
Finder inScript(String text) => find.descendant(of: find.byType(StudioScript), matching: find.text(text));

Future<void> key(WidgetTester tester, LogicalKeyboardKey k, {bool control = false}) async {
  if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(k);
  if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

/// Runs the fake clock through a whole Echo round.
Future<void> settleRound(WidgetTester tester) async {
  for (var i = 0; i < 200; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Studio in the sidebar resumes the last lesson, not an empty page', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = TestData();
    await seedStudioLesson(data);
    await seedStudioLesson(data, id: 'L2', title: 'Second lesson');
    final db = data.db;
    await (db.update(db.lessons)..where((l) => l.id.equals('L1'))).write(LessonsCompanion(lastOpenedAt: Value(DateTime.utc(2026, 12, 20))));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...await appOverrides(data),
          studioAudioProvider.overrideWithValue(FakeStudioAudio(take: fallingMorning)),
        ],
        child: EchoApp(initialLocation: Destination.studio.path),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No lesson to practice yet'), findsNothing);
    expect(find.text('Sentence 1 of 2'), findsOneWidget);
    expect(find.textContaining('MORNING STAND-UP'), findsOneWidget, reason: 'L1 was opened last, so it beats the newer-made L2');
    await unmountApp(tester);
  });

  testWidgets('a lesson reopens at the sentence where the learner stopped', (tester) async {
    final (data, audio, _) = await pumpStudio(tester, take: fallingMorning);
    expect(find.text('Sentence 1 of 2'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Sentence 2 of 2'), findsOneWidget);
    await unmountApp(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...await appOverrides(data),
          studioAudioProvider.overrideWithValue(FakeStudioAudio(take: fallingMorning)),
        ],
        child: EchoApp(initialLocation: studioPath('L1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sentence 2 of 2'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('the Library counts practised and matched sentences per lesson', (tester) async {
    final (data, _, _) = await pumpStudio(tester, take: fallingMorning);
    Future<LessonSummary> summary() async => (await lessonSummaries(data.db).get()).single;
    var l = await summary();
    expect((l.sentences, l.practised, l.matched), (2, 0, 0));
    expect(PracticeProgress.text(l), '2 sentences · not started');
    expect(l.lastPractisedAt, isNull);
    expect(l.lastOpenedAt, isNotNull, reason: 'the Studio marks it opened');

    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);
    l = await summary();
    expect((l.practised, l.matched), (1, 0), reason: 'the take missed the melody');
    expect(l.lastPractisedAt, isNotNull, reason: 'for "Not practised lately"');
    expect(PracticeProgress.text(l), '1 of 2 practised');

    await data.db.customStatement("UPDATE comparisons SET metrics_json = '{\"cue\":\"match.melody\"}'");
    l = await summary();
    expect(PracticeProgress.text(l), '1 of 2 practised · 1 matched');
    await unmountApp(tester);
  });

  testWidgets('the melody graph zooms out to show more at once, and remembers it', (tester) async {
    await pumpStudio(tester, take: fallingMorning);
    double graphHeight() => tester.getSize(find.byType(MelodyGraph)).height;
    double labelSize() => tester.widget<Text>(onStage('morning,')).style!.fontSize!;
    double scriptHeight() => tester.getSize(inScript('morning,')).height;
    final (h100, f100, s100) = (graphHeight(), labelSize(), scriptHeight());
    expect(find.text('100%'), findsOneWidget);

    await key(tester, LogicalKeyboardKey.minus, control: true);
    await key(tester, LogicalKeyboardKey.minus, control: true);
    await tester.pumpAndSettle();
    expect(find.text('75%'), findsOneWidget);
    expect(graphHeight(), lessThan(h100));
    expect(labelSize(), lessThan(f100));
    expect(scriptHeight(), lessThan(s100 * 0.8), reason: 'the sentence above the graph shrinks with it');

    await tester.tap(find.byTooltip('Zoom in (Ctrl +)'));
    await tester.pumpAndSettle();
    expect(find.text('90%'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('studio.graphZoom'), 0.9, reason: 'kept for next time');

    await key(tester, LogicalKeyboardKey.digit0, control: true);
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    expect(graphHeight(), h100);
    await unmountApp(tester);
  });

  testWidgets('hyphen halves from the transcript stay on one line', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = TestData();
    await seedStudioLesson(data);
    // As the recogniser sometimes splits "long-term": "long" + "-term".
    await data.db.customStatement("UPDATE segments SET text = '-morning,' WHERE type = 'word' AND text = 'morning,'");
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...await appOverrides(data),
          studioAudioProvider.overrideWithValue(FakeStudioAudio(take: fallingMorning)),
        ],
        child: EchoApp(initialLocation: studioPath('L1')),
      ),
    );
    await tester.pumpAndSettle();
    final a = tester.getRect(inScript('Good')), b = tester.getRect(inScript('-morning,'));
    expect(b.center.dy, a.center.dy);
    expect(b.left - a.right, lessThan(2), reason: 'no word gap between the halves');
    await unmountApp(tester);
  });

  testWidgets('two play buttons: the original, and my take (with a loop, the same words in it)', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, take: fallingMorning);
    Finder inPair(String t) => find.descendant(of: find.byType(PlayPair), matching: find.text(t));
    final mine = find.byTooltip('Record a take first');
    expect(mine, findsOneWidget, reason: 'nothing of mine to play yet');

    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);
    audio.plans.clear();
    await tester.tap(inPair('Mine'));
    await tester.pump();
    expect(audio.plans.single.$1.single.slot, Slot.take, reason: 'the whole take');
    expect(inPair('Stop'), findsOneWidget, reason: 'the playing button turns into Stop');
    await tester.tap(inPair('Stop'));
    await tester.pump();

    // Loop "morning," (0.6–1.1 s in the original): Mine plays just that part.
    final ctl = ProviderScope.containerOf(tester.element(find.byType(StudioScreen))).read(studioControllerProvider('L1').notifier);
    ctl.setLoop((600000, 1100000));
    await tester.pump();
    audio.plans.clear();
    await tester.tap(inPair('Mine'));
    await tester.pump();
    final part = audio.plans.single.$1.single;
    expect(part.slot, Slot.take);
    expect(part.endUs - part.startUs, inInclusiveRange(300000, 900000), reason: 'about one word, not the whole take');

    audio.plans.clear();
    await tester.tap(inPair('Original'));
    await tester.pump();
    final orig = audio.plans.single.$1.single;
    expect((orig.slot, orig.startUs, orig.endUs), (Slot.reference, 600000, 1100000));
    await unmountApp(tester);
  });

  testWidgets('Studio with no lessons points to the Library', (tester) async {
    final data = TestData();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...await appOverrides(data), studioAudioProvider.overrideWithValue(FakeStudioAudio())],
        child: EchoApp(initialLocation: Destination.studio.path),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No lesson to practice yet'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('an Echo round: listen twice, record, one cue anchored to the right word', (tester) async {
    final (data, audio, analyzed) = await pumpStudio(tester, take: fallingMorning);
    expect(find.text('Sentence 1 of 2'), findsOneWidget);
    expect(audio.reference, endsWith('audio.wav'));

    await key(tester, LogicalKeyboardKey.enter);
    expect(audio.plans.single.$2, 2, reason: 'the unit is heard twice first');
    final preview = audio.plans.single.$1.single;
    expect((preview.startUs, preview.endUs), (500000 - unitLeadUs, 2000000 + unitTailUs));
    await settleRound(tester);

    expect(audio.captures, 1);
    expect(audio.expectedSpeechUs, inInclusiveRange(500000, 800000), reason: 'about half the original speech (1.5 s of words): pauses before that are reading, not the end');
    expect(analyzed.single.$2, 'Good morning, everyone.');
    expect(find.text("On ‘morning’ the speaker's voice rose. Yours fell."), findsOneWidget);
    expect(find.text('Just ‘morning’'), findsOneWidget);
    expect(find.text('Whole line'), findsOneWidget);

    final attempts = await data.db.select(data.db.attempts).get();
    expect(attempts.single.mode, 'echo');
    expect(attempts.single.status, 'ok');
    final feedback = await data.db.select(data.db.feedbackItems).get();
    expect(feedback.first.templateId, startsWith('melody.opposite'));
    expect(jsonWords(feedback.first.wordsJson), ['morning']);
    expect(File(analyzed.single.$1).existsSync(), isTrue);

    // Just 'morning' › Mine plays the same words from the take, with context.
    await tester.ensureVisible(find.byTooltip('Hear ‘morning’ from your take'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hear ‘morning’ from your take'));
    await tester.pump();
    final mine = audio.lastPlan.single;
    expect((mine.slot, mine.startUs, mine.endUs), (Slot.take, 600000 - contextUs, 1100000 + contextUs));
    // Whole line › Mine plays the whole take; › Original the whole line.
    await tester.ensureVisible(find.byTooltip('Hear your whole take'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hear your whole take'));
    await tester.pump();
    expect(audio.lastPlan.single, isA<PlayItem>().having((i) => i.slot, 'slot', Slot.take).having((i) => i.endUs, 'end', 0));
    await tester.ensureVisible(find.byTooltip('Hear the whole line from the original'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hear the whole line from the original'));
    await tester.pump();
    final whole = audio.lastPlan.single;
    expect((whole.slot, whole.startUs, whole.endUs), (Slot.reference, 500000 - unitLeadUs, 2000000 + unitTailUs));
    await key(tester, LogicalKeyboardKey.space);

    // Ctrl+Z forgets the take everywhere.
    await key(tester, LogicalKeyboardKey.keyZ, control: true);
    await tester.pumpAndSettle();
    expect(await data.db.select(data.db.attempts).get(), isEmpty);
    expect(await data.db.select(data.db.feedbackItems).get(), isEmpty);
    expect(File(analyzed.single.$1).existsSync(), isFalse);
    await unmountApp(tester);
  });

  testWidgets('no speech in the take explains itself and is not compared', (tester) async {
    final (data, _, analyzed) = await pumpStudio(tester, take: FakeTake(const [], (_) => 0, flags: {QualityFlag.noSpeech}));
    await key(tester, LogicalKeyboardKey.keyR);
    await settleRound(tester);
    expect(find.text("I didn't hear any words in that take."), findsOneWidget);
    expect(analyzed, isEmpty, reason: 'the signal check stops before the worker');
    expect((await data.db.select(data.db.attempts).get()).single.status, 'no_speech');
    await unmountApp(tester);
  });

  testWidgets('Esc during recording discards the take', (tester) async {
    final (data, audio, _) = await pumpStudio(tester, take: fallingMorning);
    await key(tester, LogicalKeyboardKey.keyR);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(audio.isCapturing, isTrue);
    await key(tester, LogicalKeyboardKey.escape);
    await settleRound(tester);
    expect(audio.isCapturing, isFalse);
    expect(find.text('Recording discarded.'), findsOneWidget);
    expect(await data.db.select(data.db.attempts).get(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('keyboard map: sentences, groups, views, hints, repeats, speed', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, take: fallingMorning);
    await key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('Sentence 2 of 2'), findsOneWidget, reason: '← / → go sentence by sentence');
    await key(tester, LogicalKeyboardKey.arrowLeft);
    expect(find.text('Sentence 1 of 2'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.arrowDown); // first group
    await key(tester, LogicalKeyboardKey.space);
    final group = audio.lastPlan.single;
    expect((group.startUs, group.endUs), (500000 - unitLeadUs, 1300000 + unitTailUs));
    await key(tester, LogicalKeyboardKey.space); // stop
    await key(tester, LogicalKeyboardKey.digit3);
    await key(tester, LogicalKeyboardKey.bracketLeft);
    await key(tester, LogicalKeyboardKey.space);
    expect(audio.plans.last.$2, 3);
    expect(audio.speeds.last, 0.9);
    await key(tester, LogicalKeyboardKey.escape);
    await key(tester, LogicalKeyboardKey.keyH);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Show hints (H)'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('hints: each one switches off, H hides all, a take is still compared on the lines', (tester) async {
    final (_, _, _) = await pumpStudio(tester, take: fallingMorning);
    const hidden = 'Melody hidden. Record, then compare with the original.';
    expect(find.text(hidden), findsNothing);
    expect(find.byType(ScriptLegend), findsOneWidget);

    await tester.tap(find.text('Hints'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rise and fall'));
    await tester.pumpAndSettle();
    expect(find.text(hidden), findsOneWidget, reason: "the original's line is a hint before you speak");
    expect(find.text('voice rises'), findsNothing);
    expect(find.text('Hints 3/4'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('studio.hints'), unorderedEquals(['stress', 'syllables', 'pauses']), reason: 'remembered for next time');

    // H: just the text.
    await key(tester, LogicalKeyboardKey.keyH);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Show hints (H)'), findsOneWidget);
    expect(find.byType(ScriptLegend), findsNothing);
    expect(inScript('morning,'), findsOneWidget, reason: 'the words themselves always show');

    // A take is compared, lines and all, whatever the hints.
    await key(tester, LogicalKeyboardKey.keyR);
    await settleRound(tester);
    expect(find.text(hidden), findsNothing);
    expect(find.descendant(of: find.byType(MelodyLegend), matching: find.text('You')), findsOneWidget);
    expect(find.text("On ‘morning’ the speaker's voice rose. Yours fell."), findsOneWidget);

    // H again brings back the set from before.
    await key(tester, LogicalKeyboardKey.keyH);
    await tester.pumpAndSettle();
    expect(find.text('Hints 3/4'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('wide window: the assessment sits beside the graph, aspect by aspect', (tester) async {
    await pumpStudio(tester, take: fallingMorning);
    expect(find.byType(AssessmentPanel), findsOneWidget);
    expect(find.byType(CoachPanel), findsNothing);
    expect(find.text('AFTER YOUR TAKE'), findsOneWidget, reason: 'the aspects are listed before the first take');

    await key(tester, LogicalKeyboardKey.keyR);
    await settleRound(tester);
    final panel = tester.getRect(find.byType(AssessmentPanel));
    final graph = tester.getRect(find.byType(MelodyGraph));
    expect(panel.left, greaterThan(graph.right), reason: 'to the right of the graph');
    expect(panel.top, lessThan(graph.bottom), reason: 'level with it, not under it');
    expect(find.text("On ‘morning’ the speaker's voice rose. Yours fell."), findsOneWidget);
    expect(find.text('Work on ‘morning’'), findsOneWidget, reason: 'intonation: the word to work on');
    expect(find.text('MATCH WITH THE ORIGINAL'), findsOneWidget, reason: 'an overall match');
    expect(find.byType(ScoreBreakdown), findsOneWidget);
    expect(find.text('FIX FIRST'), findsOneWidget);
    for (final a in Aspect.values) {
      expect(find.text(a.label), findsWidgets, reason: a.label);
    }
    await unmountApp(tester);
  });

  testWidgets('a refused microphone says how to allow it, and records nothing', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, take: fallingMorning, extra: [micPermissionProvider.overrideWithValue(() async => false)]);
    await key(tester, LogicalKeyboardKey.keyR);
    await tester.pumpAndSettle();
    expect(audio.captures, 0);
    expect(find.textContaining('Echo needs the microphone'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('narrow window: the assessment goes under the graph', (tester) async {
    await pumpStudio(tester, take: fallingMorning, size: const Size(1000, 900));
    expect(find.byType(AssessmentPanel), findsNothing);
    expect(find.byType(CoachPanel), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a take that ends by itself is closed and compared; a failure never leaves it stuck on Comparing', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, take: fallingMorning);
    audio.analyzeError = StateError('engine hiccup');
    await key(tester, LogicalKeyboardKey.keyR);
    await settleRound(tester);
    expect(find.textContaining("This take couldn't be compared"), findsOneWidget);
    expect(find.text('Comparing'), findsNothing);

    // The next take works: the failed one was closed.
    await key(tester, LogicalKeyboardKey.keyR);
    await settleRound(tester);
    expect(audio.captures, 2);
    expect(find.text("On ‘morning’ the speaker's voice rose. Yours fell."), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('countdown: 1 s by default, can be switched off, remembered', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, take: fallingMorning);
    await key(tester, LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(find.text('2'), findsOneWidget, reason: 'two half-second beats');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(audio.captures, 1, reason: 'recording after 1 s');
    await settleRound(tester);

    expect(find.text('Timing · 1 s'), findsOneWidget);
    await tester.tap(find.text('Timing · 1 s'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Off: record at once'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('studio.countdownMs'), 0);
    expect(find.text('Timing · no count'), findsOneWidget);

    await key(tester, LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(audio.captures, 2, reason: 'no countdown: recording at once');
    await settleRound(tester);
    await unmountApp(tester);
  });

  testWidgets('the hint choice carries over to the next visit', (tester) async {
    await pumpStudio(
      tester,
      prefs: {
        'studio.hints': ['pauses'],
      },
    );
    expect(find.text('Hints 2/4'), findsOneWidget, reason: 'Word stress came after this choice was saved: it starts on');
    expect(find.descendant(of: find.byType(ScriptLegend), matching: find.text('pause')), findsOneWidget);
    expect(find.text('emphasis'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('a hint switched off stays off once it was offered', (tester) async {
    await pumpStudio(
      tester,
      prefs: {
        'studio.hints': ['pauses'],
        'studio.hintsOffered': ['stress', 'syllables', 'pauses', 'melody'],
      },
    );
    expect(find.text('Hints 1/4'), findsOneWidget);
    expect(find.text('stressed syllable'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('word stress: the stressed syllable of a key word is marked; the hint switches it off', (tester) async {
    await pumpStudio(tester);
    expect(find.bySemanticsLabel(RegExp(r'^morning,, .*stress on morn')), findsOneWidget, reason: 'MORN-ing');
    expect(find.bySemanticsLabel(RegExp(r'stress on')), findsOneWidget, reason: 'one-syllable words and "everyone" are not marked');
    expect(find.text('stressed syllable'), findsOneWidget);

    await tester.tap(find.text('Hints'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Word stress'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'stress on')), findsNothing);
    expect(find.text('stressed syllable'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('Repeat plays the sentence over and over; Previous and Next go sentence by sentence', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, take: fallingMorning);
    expect(tester.widget<EchoButton>(find.widgetWithText(EchoButton, 'Previous')).onPressed, isNull, reason: 'already on the first sentence');
    await tester.tap(find.widgetWithText(EchoButton, 'Repeat'));
    await tester.pump();
    expect(find.widgetWithText(EchoButton, 'Repeating'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.space);
    expect(audio.plans.last.$2, 0, reason: 'until stopped');
    final item = audio.lastPlan.single;
    expect((item.startUs, item.endUs), (500000 - unitLeadUs, 2000000 + unitTailUs), reason: 'the whole sentence');
    await tester.tap(find.widgetWithText(EchoButton, 'Repeating'));
    await tester.pump();
    expect(audio.plans.last.$2, 1, reason: 'switching off while playing carries on once');
    await key(tester, LogicalKeyboardKey.space);

    await tester.tap(find.widgetWithText(EchoButton, 'Next'));
    await tester.pumpAndSettle();
    expect(find.text('Sentence 2 of 2'), findsOneWidget);
    expect(tester.widget<EchoButton>(find.widgetWithText(EchoButton, 'Next')).onPressed, isNull, reason: 'the last sentence');
    await tester.tap(find.widgetWithText(EchoButton, 'Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Sentence 1 of 2'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('the Sentences panel lists whole sentences, not comma groups', (tester) async {
    await pumpStudio(tester, take: fallingMorning);
    await tester.tap(find.widgetWithText(EchoButton, 'Sentences'));
    await tester.pumpAndSettle();
    final panel = find.byType(SentencesColumn);
    expect(find.descendant(of: panel, matching: find.text('Good morning, everyone.')), findsOneWidget);
    expect(
      find.descendant(of: panel, matching: find.text('1.1')),
      findsNothing,
      reason: 'no group rows',
    );
    await tester.tap(find.descendant(of: panel, matching: find.text('2')));
    await tester.pumpAndSettle();
    expect(find.text('Sentence 2 of 2'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a click that wobbles is not a loop; Play says what it plays and ✕ goes back to the sentence', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, take: fallingMorning);
    expect(find.text('Whole sentence'), findsNothing, reason: 'said only when practice is narrowed');
    final at = tester.getCenter(onStage('morning,'));
    await tester.dragFrom(at, const Offset(10, 2));
    await tester.pumpAndSettle();
    expect(find.text('Clear loop'), findsNothing, reason: 'a 10 px wobble while clicking');

    // Double-clicking a word repeats its group, and Play now plays that group.
    await tester.tap(onStage('morning,'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(onStage('morning,'));
    await tester.pump(const Duration(milliseconds: 400));
    await key(tester, LogicalKeyboardKey.space);
    expect(find.text('Group 1 of 2'), findsOneWidget);
    await tester.tap(find.text('Group 1 of 2'));
    await tester.pumpAndSettle();
    await key(tester, LogicalKeyboardKey.space);
    final item = audio.lastPlan.single;
    expect((item.startUs, item.endUs), (500000 - unitLeadUs, 2000000 + unitTailUs), reason: 'the whole sentence again');
    await key(tester, LogicalKeyboardKey.space);
    await unmountApp(tester);
  });

  group('regression 6: seek, loop and speed stay in sync', () {
    testWidgets('dragging across words loops them with their first and last sounds', (tester) async {
      final (_, audio, _) = await pumpStudio(tester, take: fallingMorning);
      final from = tester.getCenter(onStage('Good'));
      final to = tester.getCenter(onStage('everyone.'));
      await tester.dragFrom(from, to - from);
      await tester.pumpAndSettle();
      expect(find.text('Clear loop'), findsOneWidget);
      expect(find.text('Loop: ‘Good morning, everyone.’'), findsOneWidget, reason: 'next to Play: what it will play');
      for (final speed in [LogicalKeyboardKey.bracketLeft, LogicalKeyboardKey.bracketLeft, LogicalKeyboardKey.bracketRight]) {
        await key(tester, LogicalKeyboardKey.space);
        final item = audio.lastPlan.single;
        expect((item.startUs, item.endUs), (500000 - unitLeadUs, 2000000 + unitTailUs), reason: 'the loop never changes with speed');
        await key(tester, LogicalKeyboardKey.space);
        await key(tester, speed);
      }
      expect(audio.speeds, [0.9, 0.85, 0.9]);
      // Clicking a word plays it with context, without touching the loop.
      await tester.tap(onStage('morning,'));
      await tester.pump(const Duration(milliseconds: 400));
      final word = audio.lastPlan.single;
      expect((word.startUs, word.endUs), (800000 - contextUs, 1300000 + contextUs));
      await unmountApp(tester);
    });

    test('the playhead follows media time, whatever the speed', () {
      // The engine reports media time (latency-compensated), so speed never
      // shifts the playhead; take time maps through the comparison.
      final words = const [SpokenWord('Good', 500000, 800000), SpokenWord('morning,', 800000, 1300000)];
      expect(playheadRefUs(position: const Slotted(1000000), take: null, unitWords: words), 1000000);
      expect(playheadRefUs(position: const Slotted(null), take: null, unitWords: words), isNull);
    });
  });

  group('regression 7: words stay over their graphs', () {
    final words = [
      for (final (t, s, e) in [
        ('I', 0.10, 0.18),
        ('have', 0.18, 0.36),
        ('been', 0.36, 0.48),
        ('looking', 0.55, 0.92),
        ('forward', 0.92, 1.30),
        ('to', 1.30, 1.38),
        ('this', 1.38, 1.60),
        ('conversation', 1.75, 2.60),
        ('with', 2.60, 2.75),
        ('everyone.', 2.80, 3.40),
      ])
        SpokenWord(t, (s * 1e6).round(), (e * 1e6).round()),
    ];
    const groups = [(0, 3), (3, 7), (7, 10)];

    for (final width in [520.0, 760.0, 1100.0]) {
      for (final scale in [1.0, 1.6, 2.4]) {
        test('width $width, text x$scale', () {
          final l = StageLayout.compute(words: words, groups: groups, width: width, labelWidth: (t) => t.length * 11.0 * scale);
          expect([for (final b in l.words) b.index], List.generate(words.length, (i) => i), reason: 'every word once, in order');
          for (var r = 0; r < l.rows.length; r++) {
            final boxes = l.words.where((b) => b.row == r).toList();
            for (final b in boxes) {
              expect(b.label.right, greaterThanOrEqualTo(b.x0 - 2), reason: '${words[b.index].text} label left of its word');
              expect(b.label.left, lessThanOrEqualTo(b.x1 + 2), reason: '${words[b.index].text} label right of its word');
              expect(b.label.left, greaterThanOrEqualTo(l.inset - 1));
              expect(b.x1, lessThanOrEqualTo(width - l.inset + 1), reason: 'the graph fits the row');
              expect(l.xOf(r, words[b.index].startUs), closeTo(b.x0, 0.01), reason: 'labels and graph share one axis');
            }
            for (var k = 1; k < boxes.length; k++) {
              expect(boxes[k].label.left, greaterThanOrEqualTo(boxes[k - 1].label.right), reason: 'labels never overlap');
            }
          }
          // Each word's whole interval is inside its row's time range, and no
          // stretch of time is drawn on two rows.
          for (final b in l.words) {
            final row = l.rows[b.row];
            expect(words[b.index].startUs >= row.t0 && words[b.index].endUs <= row.t1, isTrue, reason: '${words[b.index].text} outside its row');
          }
          for (var r = 1; r < l.rows.length; r++) {
            expect(l.rows[r].t0, greaterThanOrEqualTo(l.rows[r - 1].t1));
          }
          // Rows break between groups whenever a group fits a row.
          for (final row in l.rows.skip(1)) {
            expect(groups.any((g) => g.$1 == row.first) || l.rows.length > groups.length, isTrue);
          }
        });
      }
    }

    test('a group too long for one row splits evenly, never leaving one word alone', () {
      // Sentence 2 of the user's lesson, second group, in a narrow graph.
      final long = [
        for (final (t, st, e) in [
          ('and', 2.12, 2.30),
          ("I'm", 2.30, 2.42),
          ('pretty', 2.42, 2.80),
          ('sure', 2.80, 3.05),
          ('her', 3.05, 3.18),
          ('first', 3.18, 3.50),
          ('question', 3.50, 3.98),
          ('is', 3.98, 4.10),
          ('why', 4.10, 4.30),
          ('the', 4.30, 4.38),
          ('launch', 4.38, 4.70),
          ('moved', 4.70, 4.95),
          ('two', 4.95, 5.15),
          ('weeks.', 5.15, 5.60),
        ])
          SpokenWord(t, (st * 1e6).round(), (e * 1e6).round()),
      ];
      for (final width in [500.0, 640.0, 820.0]) {
        final l = StageLayout.compute(words: long, groups: [(0, long.length)], width: width, labelWidth: (t) => t.length * 9.0);
        if (l.rows.length < 2) continue;
        final durations = [for (final r in l.rows) long[r.end - 1].endUs - long[r.first].startUs];
        final shortest = durations.reduce((a, b) => a < b ? a : b), longest = durations.reduce((a, b) => a > b ? a : b);
        expect(shortest, greaterThan(longest * 0.4), reason: 'width $width: rows $durations are not even');
        for (final r in l.rows) {
          expect(r.end - r.first, greaterThan(1), reason: 'width $width: a word alone on a row');
        }
      }
    });

    testWidgets('enlarged text in a narrow window: no overflow, every word visible', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpStudio(tester, size: const Size(1100, 800));
      expect(tester.takeException(), isNull);
      for (final w in ['Good', 'morning,', 'everyone.']) {
        final label = tester.getRect(onStage(w));
        expect(label.width, greaterThan(0));
        expect(tester.getRect(inScript(w)).width, greaterThan(0), reason: 'the script shows every word too');
      }
      // Graph labels never overlap.
      final rects = [
        for (final w in ['Good', 'morning,', 'everyone.']) tester.getRect(onStage(w)),
      ];
      for (var k = 1; k < rects.length; k++) {
        expect(rects[k].left, greaterThanOrEqualTo(rects[k - 1].right - 0.5));
      }
      // Labels read in spoken order: rightwards on a line, then down.
      final at = [
        for (final w in ['Good', 'morning,', 'everyone.']) tester.getCenter(onStage(w)),
      ];
      for (var k = 1; k < at.length; k++) {
        final sameLine = (at[k].dy - at[k - 1].dy).abs() < 4;
        expect(sameLine ? at[k].dx > at[k - 1].dx : at[k].dy > at[k - 1].dy, isTrue);
      }
      await unmountApp(tester);
    });

    test('approximate takes still produce a whole-phrase comparison only', () {
      final a = TakeAnalysis.approximate(words, 200000, 3600000);
      expect(a.approximate, isTrue);
      expect(a.heard.first.word.startUs, 200000);
      expect(a.heard.last.word.endUs, closeTo(3600000, 1));
      expect(a.matches.length, words.length);
    });
  });
}

List<String> jsonWords(String json) => (jsonDecode(json) as List).cast<String>();
