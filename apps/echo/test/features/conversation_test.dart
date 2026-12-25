import 'dart:convert';

import 'package:echo/app/app.dart';
import 'package:echo/data/jobs/job_runner.dart';
import 'package:echo/data/lessons/conversation.dart';
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/data/lessons/lesson_script.dart';
import 'package:echo/features/new_lesson/conversation_page.dart';
import 'package:echo/features/studio/turn_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';
import 'studio_test.dart' show key, pumpStudio, settleRound;

class _Runner extends JobRunner {
  static final started = <LessonScript>[];
  @override
  Map<String, JobView> build() => const {};
  @override
  Future<String> startScript(LessonScript script) async {
    started.add(script);
    return 'L-new';
  }
}

/// The user's script, as they wrote it.
const userScript = '''Interviewer: So, how do you usually approach a new project?
You: Well, I like to touch base with the team first, just to make sure we're all on the same page.
Interviewer: And how quickly do you adapt to new technologies?
You: Pretty quickly, actually. It usually takes me a few days to get the hang of things.
Interviewer: What if the client's requirements keep changing?
You: I usually clarify the priorities first. Sometimes we have to play it by ear, depending on the client's feedback.
Interviewer: And what would you say is your biggest strength?
You: I'd say I'm someone who's always willing to go the extra mile, especially when it comes to solving problems for clients.''';

/// A conversation being written, as its draft is kept.
final conversationDraft = jsonEncode(
  conversationFrom((
    turns: parseConversation(userScript).turns,
    idioms: const [
      Idiom(phrase: 'touch base', meaning: 'check in briefly'),
      Idiom(phrase: 'on the same page', meaning: 'agreeing on the plan'),
      Idiom(phrase: 'get the hang of', meaning: 'learn how to do'),
      Idiom(phrase: 'play it by ear', meaning: 'decide as things happen'),
      Idiom(phrase: 'go the extra mile', meaning: 'do more than expected'),
    ],
  ), title: 'Interview: how I work').toJson(),
);

Future<void> pumpConversation(WidgetTester tester, {Size size = const Size(1440, 900), String theme = 'dark', Map<String, Object> prefs = const {}, List<Override> extra = const []}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...await appOverrides(data, theme: theme, prefs: prefs),
        jobRunnerProvider.overrideWith(_Runner.new),
        ...extra,
      ],
      child: const EchoApp(initialLocation: conversationPath),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _field(Pattern label) => find.descendant(of: find.bySemanticsLabel(label), matching: find.byType(EditableText));

void main() {
  setUpAll(loadGoldenFonts);
  setUp(_Runner.started.clear);

  testWidgets('paste a conversation: the names become people, You is the learner', (tester) async {
    await pumpConversation(tester);
    await tester.enterText(_field('Conversation, one line per turn (an answer can have several sentences)'), userScript);
    await tester.enterText(_field('Idioms, one per line'), 'touch base = check in briefly\nbreak the ice = start talking');
    await tester.pumpAndSettle();
    expect(find.text('8 lines · 4 yours'), findsOneWidget);
    expect(find.text('Interviewer'), findsOneWidget);
    expect(find.text('You practise these'), findsOneWidget);
    expect(find.textContaining('Not in any of your lines: “break the ice”'), findsOneWidget);

    // The interviewer in Bella's voice.
    await tester.tap(find.bySemanticsLabel(RegExp('^Interviewer’s voice: Bella')));
    await tester.pump();
    await tester.tap(find.text('Make lesson'));
    await tester.pumpAndSettle();
    final made = _Runner.started.single as Conversation;
    expect(made.speakers.map((s) => (s.name, s.voice, s.me)), [('Interviewer', 'af_bella', false), ('You', 'am_michael', true)]);
    expect(made.turns.first.text, 'So, how do you usually approach a new project?', reason: 'no "Interviewer:" in what is spoken');
    expect(made.idioms.map((i) => i.phrase), ['touch base', 'break the ice']);
    expect(made.speed, 1.2, reason: 'a new lesson starts Brisk');
    await unmountApp(tester);
  });

  testWidgets('write with AI: copy the prompt, paste the answer', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpConversation(tester);
    await tester.tap(find.text('Write with AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy prompt'));
    await tester.pumpAndSettle();
    expect(copied, contains('The other person is "Interviewer". I am "You".'));
    expect(copied, contains('exactly 4 lines'));

    await tester.enterText(_field('Conversation as text'), '```\nInterviewer: Ready?\nYou: Let’s hit the ground running.\n\nIdioms:\nhit the ground running = start fast\n```');
    await tester.pumpAndSettle();
    expect(find.text('2 lines, 1 yours · 1 idiom'), findsOneWidget);
    await tester.tap(find.text('Use this conversation'));
    await tester.pumpAndSettle();
    expect(find.text('2 lines · 1 yours'), findsOneWidget);
    await tester.tap(find.text('Make lesson'));
    await tester.pumpAndSettle();
    expect((_Runner.started.single as Conversation).idioms.single.phrase, 'hit the ground running');
    await unmountApp(tester);
  });

  testWidgets('lines: each turn a card, edited, added, removed; text shows the same conversation', (tester) async {
    await pumpConversation(tester, prefs: {'conversation.draft': conversationDraft});
    expect(find.text('Lines'), findsOneWidget);
    expect(find.text('INTERVIEWER'), findsNWidgets(4));
    expect(find.text('Your answer 2 of 4 · 2 sentences'), findsOneWidget);

    await tester.enterText(_field('You, line 2'), 'Well, I like to touch base first.\n\nThen I sketch a plan.');
    await tester.pumpAndSettle();
    expect(find.text('Your answer 1 of 4 · 2 sentences'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete this line').first);
    await tester.pumpAndSettle();
    expect(find.text('7 lines · 4 yours'), findsOneWidget);

    await tester.ensureVisible(find.text('Your answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Your answer'));
    await tester.pumpAndSettle();
    await tester.enterText(_field(RegExp('^You, line 8')), 'Thank you for your time.');
    await tester.pumpAndSettle();
    expect(find.text('8 lines · 5 yours'), findsOneWidget);

    await tester.ensureVisible(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    final text = tester.widget<EditableText>(_field('Conversation, one line per turn (an answer can have several sentences)')).controller.text;
    expect(text.split('\n').first, 'You: Well, I like to touch base first. Then I sketch a plan.', reason: 'the first line, deleted, is gone; paragraphs join');
    expect(text.split('\n').last, 'You: Thank you for your time.');

    await tester.dragUntilVisible(find.text('Make lesson'), find.byType(Scrollable).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make lesson'));
    await tester.pumpAndSettle();
    final made = _Runner.started.single as Conversation;
    expect(made.turns, hasLength(8));
    expect(made.myTurns, hasLength(5));
    await unmountApp(tester);
  });

  testWidgets('Studio: opens on your line, under the line it answers; Enter plays that line first', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, conversation: true);
    expect(find.textContaining('Your line 1 of 1', findRichText: true), findsOneWidget);
    expect(find.text('INTERVIEWER'), findsOneWidget);
    expect(find.descendant(of: find.byType(TurnHeading), matching: find.text('Good morning, everyone.')), findsOneWidget);
    expect(find.textContaining('shall we  let us begin', findRichText: true), findsOneWidget, reason: 'the idiom this line uses');

    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);
    final first = audio.plans.first.$1.single;
    expect(first.startUs, lessThan(1000000), reason: 'the interviewer’s line (0.5–2.0 s) first');
    expect(first.endUs, lessThan(3000000));
    expect(audio.plans[1].$1.single.startUs, greaterThan(2800000), reason: 'then your line, to imitate');
    expect(audio.captures, 1);
    await unmountApp(tester);
  });
}
