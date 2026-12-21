import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/link/link_client.dart';
import 'package:echo/link/phone_link.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';

Future<void> _pump(WidgetTester tester, {required bool phone, List<Override> extra = const []}) async {
  tester.view.physicalSize = phone ? const Size(900, 1400) : const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  await tester.pumpWidget(ProviderScope(
    overrides: [...await appOverrides(data), isPhoneProvider.overrideWithValue(phone), ...extra],
    child: EchoApp(initialLocation: Destination.link.path),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('on the PC: off until you let your phone connect', (tester) async {
    await _pump(tester, phone: false);
    expect(find.text('Let my phone connect'), findsOneWidget);
    expect(find.textContaining('Off.'), findsOneWidget);
    expect(find.text('PAIRING CODE'), findsNothing, reason: 'no code while phones cannot connect');
    expect(find.text('No phone yet.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('on the phone: it looks for the PC and offers to pair', (tester) async {
    await _pump(tester, phone: true, extra: [
      pcDiscoveryProvider.overrideWithValue(() async => const [FoundPc('DESK-PC', '192.168.1.20', 47821)]),
    ]);
    expect(find.text('Connect to your PC'), findsOneWidget);
    expect(find.text('FOUND ON THIS WI-FI'), findsOneWidget);
    expect(find.text('DESK-PC'), findsOneWidget);
    await tester.tap(find.text('DESK-PC'));
    await tester.pumpAndSettle();
    expect(find.text('Code shown on DESK-PC'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('on the phone: nothing found says what to check', (tester) async {
    await _pump(tester, phone: true, extra: [pcDiscoveryProvider.overrideWithValue(() async => const <FoundPc>[])]);
    expect(find.text('NO PC FOUND'), findsOneWidget);
    expect(find.text('Enter its address'), findsOneWidget);
    await unmountApp(tester);
  });
}
