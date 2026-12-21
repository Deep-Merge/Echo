import 'dart:convert';

import 'package:echo/app/app.dart';
import 'package:echo/data/jobs/job_runner.dart';
import 'package:echo/data/lessons/idiom_set.dart';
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
  @override
  Future<String> startScript(IdiomSet set) async {
    started.add(set);
    return 'L-new';
  }
}

/// A phone paired with a PC; sets sent to it are recorded.
class _PairedPhone extends PhoneLink {
  static final sent = <IdiomSet>[];
  @override
  PhoneLinkState build() => const PhoneLinkState(pc: LinkedPc(name: 'DESK-PC', host: '192.168.1.45', port: 47821, token: 't'));
  @override
  Future<void> sendScript(IdiomSet set) async => sent.add(set);
}

Future<void> pumpIdioms(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  String theme = 'dark',
  Map<String, Object> prefs = const {},
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      ...await appOverrides(data, theme: theme, prefs: prefs),
      jobRunnerProvider.overrideWith(_Runner.new),
      ...extra,
    ],
    child: const EchoApp(initialLocation: idiomSetPath),
  ));
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(of: find.bySemanticsLabel(label), matching: find.byType(EditableText));

void main() {
  setUpAll(loadGoldenFonts);
  setUp(() {
    _Runner.started.clear();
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
        {'phrase': 'touch base', 'meaning': 'make brief contact', 'examples': ['Let’s touch base next week.', 'I’ll touch base on Friday.']},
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
    expect(find.text('2 idioms, 2 examples'), findsOneWidget);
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
      {'phrase': 'touch base', 'meaning': '', 'examples': ['']},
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
    await pumpIdioms(tester, size: const Size(412, 915), extra: [
      isPhoneProvider.overrideWithValue(true),
      phoneLinkProvider.overrideWith(_PairedPhone.new),
    ]);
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
}
