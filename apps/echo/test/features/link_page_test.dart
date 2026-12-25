import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/app/preferences.dart';
import 'package:echo/link/link_client.dart';
import 'package:echo/link/pc_link.dart';
import 'package:echo/link/phone_link.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/golden_support.dart';

Future<void> _pump(WidgetTester tester, {required bool phone, List<Override> extra = const [], Map<String, Object> prefs = const {}}) async {
  tester.view.physicalSize = phone ? const Size(900, 1400) : const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...await appOverrides(data, prefs: prefs),
        isPhoneProvider.overrideWithValue(phone),
        ...extra,
      ],
      child: EchoApp(initialLocation: Destination.link.path),
    ),
  );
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
    await _pump(
      tester,
      phone: true,
      extra: [
        pcDiscoveryProvider.overrideWithValue(() async => const [FoundPc('DESK-PC', '192.168.1.20', 47821)]),
      ],
    );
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
    expect(find.text("OR TYPE YOUR PC'S ADDRESS"), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('on the phone: the address you type is kept for next time', (tester) async {
    final none = [pcDiscoveryProvider.overrideWithValue(() async => const <FoundPc>[])];
    await _pump(tester, phone: true, extra: none);
    await tester.enterText(find.descendant(of: find.byKey(const ValueKey('phone-address')), matching: find.byType(EditableText)), '192.168.1.45');
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('link.lastAddress'), '192.168.1.45');
    await unmountApp(tester);

    // The next run starts with what was saved.
    await _pump(tester, phone: true, extra: none, prefs: {'link.lastAddress': '192.168.1.45'});
    expect(find.descendant(of: find.byKey(const ValueKey('phone-address')), matching: find.text('192.168.1.45')), findsOneWidget);
    await unmountApp(tester);
  });

  test('on the PC: the address you type is kept for next time; clearing it goes back to the one found', () async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    var c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
    expect(c.read(pcLinkProvider).address, isNull);
    c.read(pcLinkProvider.notifier).setAddress(' 192.168.1.45 ');
    expect(c.read(pcLinkProvider).address, '192.168.1.45');
    c.dispose();

    c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
    expect(c.read(pcLinkProvider).address, '192.168.1.45', reason: 'shown again on the next run');
    c.read(pcLinkProvider.notifier).setAddress('');
    expect(sp.getString('link.pcAddress'), isNull);
    c.dispose();
  });
}
