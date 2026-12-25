import 'dart:io';

import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/data/groups/group_lesson.dart';
import 'package:echo/data/groups/sentence_groups.dart';
import 'package:echo/features/studio/save_sentence.dart';
import 'package:echo/features/studio/studio_data.dart';
import 'package:echo/platform/studio_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';
import '../support/studio_support.dart';
import 'studio_test.dart' show pumpStudio;

final analyzer = groupFeatureAnalyzerProvider.overrideWithValue((input, output) async {
  File(output).writeAsBytesSync(studioFeatureBytes());
  return 450;
});

/// Waits for work that reads and writes real files.
Future<void> settleIo(WidgetTester tester, Finder until) async {
  for (var i = 0; i < 100 && until.evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<TestData> pumpReview(WidgetTester tester, {Size size = const Size(1440, 900), String theme = 'dark', List<Override> extra = const [], Future<void> Function(TestData)? seed}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  await tester.runAsync(() async {
    await seedStudioLesson(data);
    await seed?.call(data);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...await appOverrides(data, theme: theme),
        analyzer,
        studioAudioProvider.overrideWithValue(FakeStudioAudio()),
        ...extra,
      ],
      child: EchoApp(initialLocation: Destination.review.path),
    ),
  );
  await tester.pumpAndSettle();
  return data;
}

/// Group "Idioms" holding L1's second sentence.
Future<void> seedGroup(TestData d) async {
  final g = await createGroup(d.db, 'Idioms', now: DateTime.utc(2026, 12, 20));
  final s = (await loadStudioLesson(d.db, d.paths, 'L1')).sentences[1];
  await saveSentence(d.db, groupId: g, lessonId: 'L1', segmentId: s.id, text: s.text);
}

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('the heart saves a sentence into a group made on the spot', (tester) async {
    final (data, _, _) = await pumpStudio(tester, extra: [analyzer]);
    await tester.tap(find.byTooltip('Save this sentence to a group'));
    await tester.pumpAndSettle();
    expect(find.text('Save sentence'), findsOneWidget);
    expect(find.textContaining('Make a group first'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Idioms');
    await tester.tap(find.text('Make group'));
    await tester.pumpAndSettle();
    final saved = await data.db.select(data.db.savedSentences).get();
    expect(saved.single.sentenceText, 'Good morning, everyone.');
    expect(find.byTooltip('Saved: change its groups'), findsOneWidget);
    expect(find.widgetWithText(SaveSentenceSheet, 'Idioms'), findsOneWidget);

    // Tap the group again: out of it.
    await tester.tap(find.widgetWithText(SaveSentenceSheet, 'Idioms'));
    await tester.pumpAndSettle();
    expect(await data.db.select(data.db.savedSentences).get(), isEmpty);
    expect(find.byTooltip('Save this sentence to a group'), findsOneWidget);
    expect((await data.db.select(data.db.sentenceGroups).get()).single.name, 'Idioms', reason: 'the group stays');
    await unmountApp(tester);
  });

  testWidgets('Review: a group is practised in the Studio as one lesson', (tester) async {
    await pumpReview(tester, seed: seedGroup);
    expect(find.text('Idioms'), findsOneWidget);
    expect(find.text('1 sentence'), findsOneWidget);
    expect(find.text('Not practised yet'), findsOneWidget);

    await tester.tap(find.text('Idioms'));
    await tester.pumpAndSettle();
    expect(find.text('Shall we start?'), findsOneWidget);
    expect(find.text('Morning stand-up'), findsOneWidget);

    await tester.tap(find.text('Practise'));
    await settleIo(tester, find.text('FROM MORNING STAND-UP'));
    expect(find.text('FROM MORNING STAND-UP'), findsOneWidget);
    expect(find.byTooltip('Back to Review'), findsOneWidget);
    expect(find.byTooltip('Save this sentence to a group'), findsNothing, reason: 'already saved');
    expect(find.byTooltip('Edit lesson'), findsNothing);

    await tester.tap(find.byTooltip('Back to Review'));
    await tester.pumpAndSettle();
    expect(find.text('Practised today'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('Review: make, rename and delete a group', (tester) async {
    final data = await pumpReview(tester);
    expect(find.text('No saved sentences yet'), findsOneWidget);
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sentences');
    await tester.tap(find.text('Make group'));
    await tester.pumpAndSettle();
    expect(find.text('Sentences'), findsOneWidget);
    expect(find.textContaining('Empty: tap the heart'), findsOneWidget);

    await tester.tap(find.byTooltip('Rename group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Daily');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(find.text('Daily'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete group'));
    await tester.pumpAndSettle();
    expect(find.text('No saved sentences yet'), findsOneWidget);
    expect(await data.db.select(data.db.sentenceGroups).get(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('phone: the heart sits in the Studio header', (tester) async {
    await pumpStudio(tester, size: const Size(390, 844), extra: [analyzer]);
    expect(find.byTooltip('Save this sentence to a group'), findsOneWidget);
    await tester.tap(find.byTooltip('Save this sentence to a group'));
    await tester.pumpAndSettle();
    expect(find.text('Save sentence'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
}
