import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:echo/app/app.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/jobs/job_runner.dart';
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/data/lessons/lesson_script.dart';
import 'package:echo/design/components/components.dart';
import 'package:echo/features/new_lesson/idiom_set_page.dart';
import 'package:echo/features/studio/idiom_heading.dart';
import 'package:echo/link/link_client.dart';
import 'package:echo/link/phone_link.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/golden_support.dart';
import 'studio_test.dart' show pumpStudio;

/// Records the sets it is asked to voice instead of running them.
class _Runner extends JobRunner {
  static final started = <IdiomSet>[];
  @override
  Map<String, JobView> build() => const {};
  static final revoiced = <(String, IdiomSet)>[];
  @override
  Future<String> startScript(LessonScript set) async {
    started.add(set as IdiomSet);
    return 'L-new';
  }

  @override
  Future<String> revoice(String lessonId, LessonScript set) async {
    revoiced.add((lessonId, set as IdiomSet));
    return lessonId;
  }
}

const _saved = IdiomSet(
  title: 'Week 1',
  voice: 'am_michael',
  speed: 0.9,
  idioms: [
    Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ['Let’s touch base next week.']),
  ],
);

/// An idiom lesson as the PC keeps it: the lesson and the job with its set.
Future<void> seedIdiomLesson(TestData d, {String id = 'L9'}) async {
  final now = DateTime.utc(2026, 12, 18);
  await d.db.into(d.db.lessons).insert(LessonsCompanion.insert(id: id, title: _saved.title, sourceType: 'script', status: const Value('ready'), createdAt: now));
  await d.db
      .into(d.db.jobs)
      .insert(
        JobsCompanion.insert(
          id: 'J$id',
          operation: importOperation,
          inputHash: '',
          pipelineVersion: pipelineVersion,
          stage: 'done',
          checkpointJson: Value(jsonEncode({'script': _saved.toJson(), 'done': <String>[]})),
          lessonId: Value(id),
          updatedAt: now,
        ),
      );
}

/// A phone paired with a PC; sets sent to it are recorded.
class _PairedPhone extends PhoneLink {
  static final sent = <IdiomSet>[];
  @override
  PhoneLinkState build() => const PhoneLinkState(
    pc: LinkedPc(name: 'DESK-PC', host: '192.168.1.45', port: 47821, token: 't'),
  );
  @override
  Future<void> sendScript(LessonScript set, {String? lessonId}) async => sent.add(set as IdiomSet);
}

Future<void> pumpIdioms(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  String theme = 'dark',
  Map<String, Object> prefs = const {},
  List<Override> extra = const [],
  String location = idiomSetPath,
  Future<void> Function(TestData data)? seed,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  if (seed != null) await tester.runAsync(() => seed(data));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...await appOverrides(data, theme: theme, prefs: prefs),
        jobRunnerProvider.overrideWith(_Runner.new),
        ...extra,
      ],
      child: EchoApp(initialLocation: location),
    ),
  );
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(of: find.bySemanticsLabel(label), matching: find.byType(EditableText));

void main() {
  setUpAll(loadGoldenFonts);
  setUp(() {
    _Runner.started.clear();
    _Runner.revoiced.clear();
    _PairedPhone.sent.clear();
  });

  testWidgets('type an idiom, choose a voice, make the lesson', (tester) async {
    await pumpIdioms(tester);
    expect(find.text('Make lesson'), findsOneWidget);
    await tester.enterText(find.descendant(of: find.byType(TextField).first, matching: find.byType(EditableText)), 'Interview: teamwork');
    await tester.enterText(field('Phrase of idiom 1'), 'touch base');
    await tester.enterText(field('Meaning of idiom 1'), 'make brief contact');
    await tester.enterText(field('Examples for idiom 1'), 'Let’s touch base next week.\n\nI’ll touch base on Friday.');
    await tester.tap(find.bySemanticsLabel(RegExp('^Voice Michael')));
    await tester.tap(find.text('Relaxed'));
    await tester.pump();
    expect(find.text('1 idiom · 3 lines to practise'), findsOneWidget);

    await tester.tap(find.text('Make lesson'));
    await tester.pumpAndSettle();
    expect(_Runner.started.single.tidy().toJson(), {
      'kind': 'idioms',
      'title': 'Interview: teamwork',
      'voice': 'am_michael',
      'speed': 0.9,
      'idioms': [
        {
          'phrase': 'touch base',
          'meaning': 'make brief contact',
          'examples': ['Let’s touch base next week.', 'I’ll touch base on Friday.'],
        },
      ],
    });
    expect(find.text('Library'), findsWidgets, reason: 'back to the Library, where it is voiced');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('idioms.draft'), isNull, reason: 'the draft is done with');
    await unmountApp(tester);
  });

  testWidgets('paste a whole set: the cards fill in', (tester) async {
    await pumpIdioms(tester);
    await tester.tap(find.text('Paste text'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Idioms as text'), 'touch base = make brief contact\nLet’s touch base.\n\nloop in: include\nI’ll loop you in.');
    await tester.pump();
    expect(find.text('2 idioms and 2 examples to add'), findsOneWidget);
    await tester.tap(find.text('Add to the set'));
    await tester.pumpAndSettle();
    expect(find.text('Idiom 2'), findsOneWidget);
    expect(find.text('Idiom 3'), findsNothing, reason: 'the empty first card made room');
    expect(find.text('2 idioms · 4 lines to practise'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a draft is kept when you leave, and shown again', (tester) async {
    await pumpIdioms(tester);
    await tester.enterText(field('Phrase of idiom 1'), 'touch base');
    await tester.pump(const Duration(seconds: 1));
    final prefs = await SharedPreferences.getInstance();
    final draft = prefs.getString('idioms.draft')!;
    expect((jsonDecode(draft) as Map)['idioms'], [
      {
        'phrase': 'touch base',
        'meaning': '',
        'examples': [''],
      },
    ]);
    await unmountApp(tester);

    await pumpIdioms(tester, prefs: {'idioms.draft': draft});
    expect(find.descendant(of: find.bySemanticsLabel('Phrase of idiom 1'), matching: find.text('touch base')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('nothing to say yet: Make lesson waits; Ctrl Enter does nothing', (tester) async {
    await pumpIdioms(tester);
    await tester.enterText(field('Meaning of idiom 1'), 'make brief contact');
    await tester.pump();
    expect(find.text('Idiom 1 has no phrase.'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(_Runner.started, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('on the phone: the set goes to the PC to be voiced', (tester) async {
    await pumpIdioms(tester, size: const Size(412, 915), extra: [isPhoneProvider.overrideWithValue(true), phoneLinkProvider.overrideWith(_PairedPhone.new)]);
    await tester.enterText(field('Phrase of idiom 1'), 'touch base');
    // Done typing: the keyboard goes, so the field stops pulling itself into view.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(find.text('Make lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make lesson'));
    await tester.pumpAndSettle();
    expect(_PairedPhone.sent.single.idioms.single.phrase, 'touch base');
    expect(_Runner.started, isEmpty, reason: 'the phone has no voice of its own');
    await unmountApp(tester);
  });

  testWidgets('on a phone not yet paired, it says to pair first', (tester) async {
    await pumpIdioms(tester, size: const Size(412, 915), extra: [isPhoneProvider.overrideWithValue(true)]);
    await tester.enterText(field('Phrase of idiom 1'), 'touch base');
    await tester.pump();
    expect(find.textContaining('Pair with Echo on your PC'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('Studio: an idiom lesson shows the idiom, its meaning and where you are', (tester) async {
    await pumpStudio(tester, idioms: true);
    expect(find.byType(IdiomHeading), findsOneWidget);
    expect(find.text('IDIOM 1 OF 2  ·  EXAMPLE 1 OF 1'), findsOneWidget);
    expect(find.text('good morning   a greeting', findRichText: true), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('IDIOM 2 OF 2  ·  EXAMPLE 1 OF 1'), findsOneWidget);
    expect(find.text('shall we   suggests doing something together', findRichText: true), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('edit an idiom lesson: it opens as it is, and Save re-voices it', (tester) async {
    await pumpIdioms(tester, location: idiomEditPath('L9'), seed: seedIdiomLesson);
    await tester.pumpAndSettle();
    expect(find.text('Edit idioms'), findsWidgets);
    expect(tester.widget<EditableText>(field('Phrase of idiom 1')).controller.text, 'touch base');
    expect(tester.widget<EditableText>(field('Examples for idiom 1')).controller.text, 'Let’s touch base next week.');
    final save = find.widgetWithText(EchoButton, 'Save and re-voice');
    expect(tester.widget<EchoButton>(save).onPressed, isNull, reason: 'nothing changed yet');

    await tester.tap(find.text('Add idiom'));
    await tester.pump();
    await tester.enterText(field('Phrase of idiom 2'), 'loop in');
    await tester.enterText(field('Examples for idiom 2'), 'I’ll loop you in.');
    await tester.pump();
    expect(tester.widget<EchoButton>(save).onPressed, isNotNull);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final (id, set) = _Runner.revoiced.single;
    expect(id, 'L9');
    expect(set.tidy().idioms.map((i) => i.phrase), ['touch base', 'loop in']);
    expect((set.voice, set.speed), ('am_michael', 0.9), reason: 'the voice it had');
    expect(_Runner.started, isEmpty, reason: 'not a new lesson');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('idioms.draft'), isNull, reason: 'the draft of a new set is left alone');
    await unmountApp(tester);
  });

  testWidgets('Write with AI: copy the prompt, paste the answer, the cards fill in', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await pumpIdioms(tester);
    await tester.enterText(find.descendant(of: find.byType(TextField).first, matching: find.byType(EditableText)), 'Interview: teamwork');
    await tester.enterText(field('Phrase of idiom 1'), 'touch base');
    await tester.enterText(field('Examples for idiom 1'), 'My own one about touch base.');
    await tester.pump();
    await tester.tap(find.text('Write with AI'));
    await tester.pumpAndSettle();
    expect(find.text('Copy the prompt'), findsOneWidget);
    expect(find.textContaining('It asks for “touch base”'), findsOneWidget);

    await tester.tap(find.text('4'));
    await tester.pump();
    await tester.tap(find.text('Copy prompt'));
    await tester.pump();
    expect(find.text('Copied'), findsOneWidget);
    expect(copied, contains('- touch base'));
    expect(copied, contains('I already have: My own one about touch base.'));
    expect(copied, contains('4 new example sentences'));
    expect(copied, contains('topic: Interview: teamwork'));

    // ChatGPT's answer, as copied: a preamble, a fence, bold, bullets.
    await tester.enterText(field('Idioms as text'), '''Sure! Here you go:

```text
**touch base** = check in briefly
- "I wanted to touch base about the next steps."
- I touched base with the team every Friday.

loop in = include in a conversation
1. I'll loop in our designer early.
```

Let me know if you want more!''');
    await tester.pump();
    expect(find.text('1 idiom and 3 examples to add'), findsOneWidget);
    await tester.tap(find.text('Add to the set'));
    await tester.pumpAndSettle();

    expect(tester.widget<EditableText>(field('Meaning of idiom 1')).controller.text, 'check in briefly');
    expect(
      tester.widget<EditableText>(field('Examples for idiom 1')).controller.text,
      'My own one about touch base.\nI wanted to touch base about the next steps.\nI touched base with the team every Friday.',
    );
    expect(tester.widget<EditableText>(field('Phrase of idiom 2')).controller.text, 'loop in');
    expect(find.text('1 idiom and 3 examples added'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await unmountApp(tester);
  });
}
