import 'package:echo/app/app.dart';
import 'package:echo/features/studio/studio_controller.dart';
import 'package:echo_native/echo_native.dart' show Slot;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';
import 'studio_test.dart' show key, pumpStudio;

StudioController controller(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(EchoApp))).read(studioControllerProvider('L1').notifier);

StudioState studio(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(EchoApp))).read(studioControllerProvider('L1'));

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Play lesson plays every sentence in turn, round and round, and follows along', (tester) async {
    final (_, audio, _) = await pumpStudio(tester);
    final sentences = controller(tester).lesson.sentences;
    final n = sentences.length;
    expect(n, greaterThan(1));
    await key(tester, LogicalKeyboardKey.arrowRight); // start from the second sentence
    expect(studio(tester).sentence, 1);

    await tester.tap(find.text('Play lesson'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final (items, repeats, gapUs) = audio.plans.last;
    expect(repeats, 0, reason: 'until stopped');
    expect(gapUs, studio(tester).gapMs * 1000, reason: 'the Timing gap goes between sentences');
    expect(items, hasLength(n), reason: 'every sentence once per round');
    expect(items.every((i) => i.slot == Slot.reference), isTrue);
    expect(items.first.startUs, lessThan(sentences[1].words.first.startUs), reason: 'it starts where I am');
    expect(items.first.endUs, greaterThan(sentences[1].words.last.endUs));
    expect(items.last.endUs, greaterThan(sentences[0].words.last.endUs), reason: 'and wraps round to the first');
    expect(studio(tester).source, PlaySource.lesson);
    expect(find.text('Stop lesson'), findsOneWidget);

    // The selection follows the sentence being heard.
    audio.audibleAt(sentences[(1 + 1) % n].words.first.startUs, item: 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(studio(tester).sentence, (1 + 1) % n);
    expect(studio(tester).playing, isTrue);

    // P stops it.
    await key(tester, LogicalKeyboardKey.keyP);
    await tester.pump(const Duration(milliseconds: 100));
    expect(studio(tester).playing, isFalse);
    expect(audio.isPlaying, isFalse);
    expect(find.text('Play lesson'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('phone: Play lesson sits under the sentence', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, size: const Size(412, 915));
    await tester.tap(find.text('Play lesson'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(studio(tester).source, PlaySource.lesson);
    expect(audio.plans.last.$1, hasLength(controller(tester).lesson.sentences.length));
    await tester.tap(find.text('Stop lesson'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(studio(tester).playing, isFalse);
    await unmountApp(tester);
  });
}
