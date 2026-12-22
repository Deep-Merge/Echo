@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:echo/data/groups/sentence_groups.dart';
import 'package:echo/features/studio/studio_data.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/sentence_groups_test.dart' show analyzer, pumpReview, settleIo;
import '../features/studio_test.dart' show pumpStudio;
import '../support/golden_support.dart';
import '../support/studio_support.dart';

/// "Idioms" with two sentences from two lessons, practised yesterday; an
/// empty "Sentences".
Future<void> seedGroups(TestData d) async {
  await seedStudioLesson(d, id: 'L2', title: 'Idioms at work', idioms: true);
  final idioms = await createGroup(d.db, 'Idioms', now: DateTime.utc(2026, 12, 18));
  await createGroup(d.db, 'Sentences', now: DateTime.utc(2026, 12, 19));
  for (final (lesson, k) in [('L1', 1), ('L2', 0)]) {
    final s = (await loadStudioLesson(d.db, d.paths, lesson)).sentences[k];
    await saveSentence(d.db, groupId: idioms, lessonId: lesson, segmentId: s.id, text: s.text);
  }
}

void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in ['dark', 'light']) {
    testWidgets('review · groups · $theme', (tester) async {
      await pumpReview(tester, theme: theme, seed: seedGroups);
      await tester.tap(find.text('Idioms'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/review_groups_$theme.png'));
      await unmountApp(tester);
    });
  }

  testWidgets('review · empty', (tester) async {
    await pumpReview(tester);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/review_empty_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('review · phone', (tester) async {
    await pumpReview(tester, size: const Size(412, 915), seed: seedGroups, extra: [isPhoneProvider.overrideWithValue(true)]);
    await tester.tap(find.text('Idioms'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/review_groups_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('studio · save sentence', (tester) async {
    final (data, _, _) = await pumpStudio(tester, extra: [analyzer]);
    await tester.runAsync(() async {
      await createGroup(data.db, 'Daily');
      await createGroup(data.db, 'Idioms');
    });
    await tester.tap(find.byTooltip('Save this sentence to a group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/studio_save_sentence_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('studio · practising a group', (tester) async {
    await pumpReview(tester, seed: seedGroups);
    await tester.tap(find.text('Practise').first);
    await settleIo(tester, find.text('FROM MORNING STAND-UP'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/studio_group_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('studio · practising a group · phone', (tester) async {
    await pumpReview(tester, size: const Size(412, 915), seed: seedGroups, extra: [isPhoneProvider.overrideWithValue(true)]);
    await tester.tap(find.text('Practise').first);
    await settleIo(tester, find.text('FROM MORNING STAND-UP'));
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/studio_group_dark.png'));
    await unmountApp(tester);
  });
}
