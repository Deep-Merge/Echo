import 'dart:io';

import 'package:echo/app/app.dart';
import 'package:echo/features/studio/studio_controller.dart';
import 'package:echo/features/studio/transport_bar.dart' show PlayPair;
import 'package:echo_native/echo_native.dart' show Slot;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/golden_support.dart';
import 'studio_test.dart' show fallingMorning, key, pumpStudio, settleRound;

StudioState studio(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(EchoApp))).read(studioControllerProvider('L1'));

/// Waits for the mix to be written (real files).
Future<void> untilPlaying(WidgetTester tester) async {
  for (var i = 0; i < 100 && !studio(tester).playing; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Together plays the original and my take at the same time', (tester) async {
    final (data, audio, _) = await pumpStudio(tester, take: fallingMorning);
    expect(find.byTooltip('Record a take to hear it with the original'), findsOneWidget, reason: 'Together waits for a take');
    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);

    await tester.tap(find.text('Together'));
    await untilPlaying(tester);
    expect(studio(tester).source, PlaySource.together);
    final mix = audio.loadedTake!;
    expect(p.dirname(mix), p.join(data.root.path, 'cache', 'together'));
    expect(File(mix).existsSync(), isTrue);
    expect(audio.lastPlan.single.slot, Slot.take, reason: 'one sound with both voices');

    // Mine (which stops Together) plays the take itself again.
    await tester.pump();
    await tester.tap(find.descendant(of: find.byType(PlayPair), matching: find.text('Mine')));
    await tester.pumpAndSettle();
    expect(audio.loadedTake, studio(tester).takes.last.path);

    // T, the second time: the same mix, not made again.
    await key(tester, LogicalKeyboardKey.keyT);
    await untilPlaying(tester);
    expect(audio.loadedTake, mix);
    await unmountApp(tester);
  });

  testWidgets('phone: Together is in the take’s result strip', (tester) async {
    final (_, audio, _) = await pumpStudio(tester, size: const Size(412, 915), take: fallingMorning);
    await key(tester, LogicalKeyboardKey.enter);
    await settleRound(tester);
    await tester.tap(find.text('Play together'));
    await untilPlaying(tester);
    expect(studio(tester).source, PlaySource.together);
    expect(audio.lastPlan.single.slot, Slot.take);
    await unmountApp(tester);
  });
}
