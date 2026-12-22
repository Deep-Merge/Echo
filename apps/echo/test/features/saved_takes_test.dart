import 'package:echo/app/app.dart';
import 'package:echo/data/groups/sentence_groups.dart';
import 'package:echo/features/studio/studio_controller.dart';
import 'package:echo/features/studio/studio_data.dart';
import 'package:echo/features/studio/studio_page.dart';
import 'package:echo/features/studio/studio_store.dart';
import 'package:echo/platform/studio_audio.dart';
import 'package:echo/practice/take_analysis.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';
import '../support/studio_support.dart';
import 'sentence_groups_test.dart' show analyzer, settleIo;
import 'studio_test.dart' show fallingMorning, key, pumpStudio, settleRound;

StudioState studio(WidgetTester tester, String lessonId) =>
    ProviderScope.containerOf(tester.element(find.byType(EchoApp))).read(studioControllerProvider(lessonId));

/// Opens [location] again on the same data, as after closing Echo.
Future<void> reopen(WidgetTester tester, TestData data, String location) async {
  await unmountApp(tester);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      ...await appOverrides(data),
      studioAudioProvider.overrideWithValue(FakeStudioAudio(take: fallingMorning)),
      takeAnalyzerProvider.overrideWithValue((path, text) async => fallingMorning.content(text.split(' '))),
      analyzer,
    ],
    child: EchoApp(initialLocation: location),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadGoldenFonts);

  test('a take analysis is kept and read back', () {
    const content = TakeAnalysis(
      durationUs: 2500000,
      text: 'good morning',
      approximate: true,
      heard: [],
      expected: [ExpectedWord('Good', WordOp.omit, null)],
    );
    final back = TakeAnalysis.fromJson(content.toJson().cast<String, dynamic>());
    expect((back.durationUs, back.text, back.approximate, back.expected.single.op), (2500000, 'good morning', true, WordOp.omit));
  });

  testWidgets('a take is there again when the lesson reopens', (tester) async {
    final (data, _, _) = await pumpStudio(tester, take: fallingMorning);
    expect(find.byTooltip('Record a take first'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);
    final made = studio(tester, 'L1').takes.single;

    await reopen(tester, data, studioPath('L1'));
    final back = studio(tester, 'L1').takes;
    expect(back.map((t) => t.attemptId), [made.attemptId]);
    expect(back.single.unit, made.unit);
    expect(back.single.coaching.primary.templateId, made.coaching.primary.templateId, reason: 'the same advice as when it was made');
    expect(back.single.track, isNotNull);
    expect(find.byTooltip('Record a take first'), findsNothing, reason: 'Mine plays it');

    // Undo still removes it, for good.
    await key(tester, LogicalKeyboardKey.keyZ, control: true);
    await tester.pumpAndSettle();
    await reopen(tester, data, studioPath('L1'));
    expect(studio(tester, 'L1').takes, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('a take made in a group is the sentence’s take in its lesson too, and the other way', (tester) async {
    final (data, _, _) = await pumpStudio(tester, take: fallingMorning, extra: [analyzer]);
    await key(tester, LogicalKeyboardKey.enter); // "Good morning, everyone." in its lesson
    await settleRound(tester);
    final inLesson = studio(tester, 'L1').takes.single.attemptId;
    final l1 = studio(tester, 'L1');
    expect(l1.sentence, 0);

    // Save it into a group and practise the group.
    late String groupId;
    await tester.runAsync(() async {
      groupId = await createGroup(data.db, 'Daily');
      final s = (await loadStudioLesson(data.db, data.paths, 'L1')).sentences[0];
      await saveSentence(data.db, groupId: groupId, lessonId: 'L1', segmentId: s.id, text: s.text);
    });
    await reopen(tester, data, '/review');
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Play my recording'), findsOneWidget, reason: 'Review plays the newest take');
    await tester.tap(find.text('Practise'));
    await settleIo(tester, find.text('FROM MORNING STAND-UP'));
    final group = groupLessonId(groupId);
    expect(studio(tester, group).takes.map((t) => t.attemptId), [inLesson]);

    // A new take in the group…
    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);
    final inGroup = studio(tester, group).takes.last.attemptId;
    final keys = await tester.runAsync(() => data.db.select(data.db.attempts).get());
    expect(keys!.map((a) => a.sentenceKey).toSet(), {'L1|good morning everyone'});

    // …is there in the lesson, with its marks.
    await reopen(tester, data, studioPath('L1'));
    expect(studio(tester, 'L1').takes.map((t) => t.attemptId), [inLesson, inGroup]);
    final saved = await tester.runAsync(() => loadSavedTakes(data.db, data.paths, ['L1|good morning everyone']));
    expect(saved, hasLength(2));
    await unmountApp(tester);
  });

  testWidgets('only the newest takes of each part are reopened', (tester) async {
    final (data, _, _) = await pumpStudio(tester, take: fallingMorning);
    for (var i = 0; i < StudioController.restoredPerUnit + 2; i++) {
      await key(tester, LogicalKeyboardKey.enter);
      await settleRound(tester);
    }
    final all = studio(tester, 'L1').takes.map((t) => t.attemptId).toList();
    await reopen(tester, data, studioPath('L1'));
    expect(studio(tester, 'L1').takes.map((t) => t.attemptId), all.sublist(all.length - StudioController.restoredPerUnit));
    await unmountApp(tester);
  });
}
