import 'package:echo/app/app.dart';
import 'package:echo/features/library/library_data.dart';
import 'package:echo/features/studio/mock_conversation.dart';
import 'package:echo/features/studio/studio_controller.dart';
import 'package:echo/practice/overlay_mix.dart';
import 'package:echo_native/echo_native.dart' show Slot;
import 'package:path/path.dart' as p;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';
import '../support/studio_support.dart';
import 'studio_test.dart' show key, pumpStudio, settleRound;

/// "Shall we start?", as the learner answers the interviewer.
final shallWeStart = FakeTake(
  [('Shall', 0.6, 0.9), ('we', 0.9, 1.05), ('start?', 1.05, 1.5)],
  (t) => t >= 0.6 && t < 0.9
      ? 130
      : t >= 0.9 && t < 1.05
      ? 125
      : t >= 1.05 && t < 1.5
      ? 120 + 30 * (t - 1.05) / 0.45
      : 0,
);

StudioState studio(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(EchoApp))).read(studioControllerProvider('L1'));

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('mock conversation: their line plays, I answer without the script, then the report', (tester) async {
    final (data, audio, analyzed) = await pumpStudio(tester, conversation: true, take: shallWeStart);
    await tester.tap(find.text('Mock conversation'));
    await tester.pump();
    expect(find.text('MOCK CONVERSATION'), findsOneWidget);
    expect(find.text('Shall we start?'), findsNothing, reason: 'my line is not shown while I answer');

    await settleRound(tester);
    final first = audio.plans.first.$1.single;
    expect(first.startUs, lessThan(1000000), reason: 'the interviewer’s line first');
    expect(first.endUs, lessThan(3000000));
    expect(audio.captures, 1, reason: 'then my answer is recorded');
    expect(analyzed.single.$2, 'Shall we start?', reason: 'checked against the line I prepared');

    final c = studio(tester).conversation!;
    expect(c.done, isTrue);
    final answer = c.answers.values.single;
    expect(answer.heardText, 'Shall we start?');
    expect(answer.responseUs, 750000, reason: 'from the end of their line to my first word');

    expect(find.text('THE WHOLE CONVERSATION'), findsOneWidget);
    expect(find.text('1 of 1 lines answered'), findsOneWidget);
    expect(find.text('YOU SAID'), findsOneWidget);
    expect(find.textContaining('Interviewer: Good morning, everyone.'), findsOneWidget);

    // The answer is kept like any take, as a role-play.
    final rows = await data.db.customSelect("SELECT mode, sentence_key FROM attempts").get();
    expect(rows.single.read<String>('mode'), 'role_play');
    expect(rows.single.read<String>('sentence_key'), startsWith('L1|'));

    // The words, for an AI to judge.
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.tap(find.text('Copy for AI feedback'));
    await tester.pump();
    expect(copied, contains('Interviewer: Good morning, everyone.'));
    expect(copied, contains('Me (prepared): Shall we start?'));
    expect(copied, contains('Me (said): Shall we start?'));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.text('Back to practice'));
    await tester.pumpAndSettle();
    expect(studio(tester).conversation, isNull);
    expect(find.text('Mock conversation'), findsOneWidget);
    expect(studio(tester).takes, hasLength(1), reason: 'the answer is there to hear and compare in the Studio');
    await unmountApp(tester);
  });

  testWidgets('the report plays the whole conversation: their lines and my answers in turn', (tester) async {
    final (data, audio, _) = await pumpStudio(tester, conversation: true, take: shallWeStart);
    await tester.tap(find.text('Mock conversation'));
    await settleRound(tester);

    await tester.tap(find.text('Play the whole conversation'));
    for (var i = 0; i < 100 && !studio(tester).playing; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(studio(tester).source, PlaySource.conversation);
    final mix = audio.loadedTake!;
    expect(p.dirname(mix), p.join(data.root.path, 'cache', 'conversation'));
    expect(audio.lastPlan.single.slot, Slot.take, reason: 'one sound, from start to finish');
    final pcm = await tester.runAsync(() => readWavPart(mix));
    // Their line (0.5–2.0 s, padded), a pause, then my speech (0.6–1.5 s of the take, padded).
    final us = pcm!.samples.length * 1000000 ~/ pcm.rate;
    expect(us, closeTo((2120000 - 440000) + 450000 + (1500000 + 250000 - 480000), 60000));
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(studio(tester).playing, isFalse);
    await unmountApp(tester);
  });

  testWidgets('Esc ends the conversation; Enter ends my answer', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, conversation: true, take: shallWeStart);
    await key(tester, LogicalKeyboardKey.keyC);
    for (var i = 0; i < 60 && studio(tester).conversation?.step != ConversationStep.yourTurn; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(studio(tester).conversation!.step, ConversationStep.yourTurn);
    expect(find.text('Your turn: answer now'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.enter);
    expect(audio.isCapturing, isFalse, reason: 'Enter: that is my answer');
    await settleRound(tester);
    expect(studio(tester).conversation!.done, isTrue);

    await key(tester, LogicalKeyboardKey.keyC);
    await tester.pump(const Duration(milliseconds: 100));
    expect(studio(tester).conversation!.running, isTrue, reason: 'C again: a new conversation');
    await key(tester, LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(studio(tester).conversation, isNull);
    expect(audio.isPlaying, isFalse);
    await unmountApp(tester);
  });

  testWidgets('H shows my line while I answer; the report says it was on screen', (tester) async {
    final (_, _, _) = await pumpStudio(tester, conversation: true, take: shallWeStart);
    await key(tester, LogicalKeyboardKey.keyC);
    for (var i = 0; i < 60 && studio(tester).conversation?.step != ConversationStep.yourTurn; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Shall we start?'), findsNothing, reason: 'hidden by default');
    expect(find.text('Show my lines'), findsOneWidget);

    await key(tester, LogicalKeyboardKey.keyH);
    expect(studio(tester).showMyLines, isTrue);
    expect(find.text('Shall we start?'), findsOneWidget, reason: 'now on screen while I answer');
    expect(find.text('Hide my lines'), findsOneWidget);

    await settleRound(tester);
    expect(studio(tester).conversation!.answers.values.single.withLine, isTrue);
    expect(find.text('with your line on screen'), findsOneWidget);
    expect(find.textContaining('Your lines were on screen for every answer'), findsOneWidget);

    // Remembered for next time, and switched off again with the button.
    await tester.tap(find.text('Again'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(studio(tester).showMyLines, isTrue);
    for (var i = 0; i < 60 && studio(tester).conversation?.step != ConversationStep.yourTurn; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('Hide my lines'));
    await tester.pump();
    expect(find.text('Shall we start?'), findsNothing);
    await settleRound(tester);
    expect(studio(tester).conversation!.answers.values.single.withLine, isTrue, reason: 'it was on screen for part of the answer');
    await unmountApp(tester);
  });

  testWidgets('phone: Mock conversation sits under the line', (tester) async {
    await pumpStudio(tester, conversation: true, take: shallWeStart, size: const Size(412, 915));
    await tester.tap(find.text('Mock conversation'));
    await settleRound(tester);
    expect(studio(tester).conversation!.done, isTrue);
    expect(find.text('THE WHOLE CONVERSATION'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a long answer: practised sentence by sentence, under the line it answers', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, longAnswer: true, take: shallWeStart);
    expect(find.textContaining('Your answer 1 of 1 · sentence 1 of 2', findRichText: true), findsOneWidget);
    await key(tester, LogicalKeyboardKey.arrowRight);
    expect(studio(tester).sentence, 2);
    expect(find.textContaining('Your answer 1 of 1 · sentence 2 of 2', findRichText: true), findsOneWidget);
    expect(find.text('YOUR ANSWER 1 OF 1  ·  SENTENCE 2 OF 2'), findsOneWidget);
    expect(find.text('Good morning, everyone.'), findsOneWidget, reason: 'still under the line it answers');

    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);
    expect(audio.plans.first.$1.single.startUs, greaterThan(3800000), reason: 'the second sentence follows my first, not their line');
    await unmountApp(tester);
  });

  testWidgets('a long answer is one answer in the mock conversation', (tester) async {
    final (data, audio, analyzed) = await pumpStudio(
      tester,
      longAnswer: true,
      take: FakeTake(
        [('Shall', 0.6, 0.9), ('we', 0.9, 1.05), ('start?', 1.05, 1.5), ('Let', 1.9, 2.0), ('us', 2.0, 2.1), ('begin', 2.1, 2.3), ('now.', 2.3, 2.5)],
        (t) => t >= 0.6 && t < 2.5 ? 130 : 0,
        durationUs: 3000000,
      ),
    );
    await tester.tap(find.text('Mock conversation'));
    await settleRound(tester);
    expect(audio.captures, 1, reason: 'both sentences in one answer');
    expect(analyzed.single.$2, 'Shall we start? Let us begin now.');
    final c = studio(tester).conversation!;
    expect(c.lines, [1]);
    expect(c.answers[1]!.heardText, 'Shall we start? Let us begin now.');
    expect(find.text('1 of 1 lines answered'), findsOneWidget);
    expect(find.text('Shall we start? Let us begin now.'), findsNWidgets(2), reason: 'what I said, and my line');

    final rows = await data.db.customSelect('SELECT mode, sentence_key FROM attempts').get();
    expect(rows.single.read<String>('mode'), 'role_play');
    expect(rows.single.readNullable<String>('sentence_key'), isNull, reason: 'the whole answer is no one sentence');
    expect(studio(tester).takes, isEmpty);
    await unmountApp(tester);
  });

  test('a conversation card counts only my lines', () async {
    final data = TestData();
    await seedStudioLesson(data, conversation: true);
    final card = (await lessonSummaries(data.db).get()).single;
    expect(card.sentences, 1, reason: 'the interviewer’s line is not practised');
    await data.db.close();
  });
}
