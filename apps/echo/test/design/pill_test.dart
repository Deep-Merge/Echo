import 'package:echo/design/components/components.dart';
import 'package:echo/design/theme.dart';
import 'package:echo/design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a long label fits a narrow column, ending in "…"', (tester) async {
    // The Editor's speaker column: 128 px, with a synthetic voice's name.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildEchoThemeData(EchoPalette.dark),
        home: const Center(
          child: SizedBox(
            width: 128,
            child: Align(alignment: Alignment.topLeft, child: Pill('Fenrir (synthetic)', dot: true)),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull, reason: 'no overflow');
    expect(tester.getSize(find.byType(Pill)).width, lessThanOrEqualTo(128));
    final text = tester.widget<Text>(find.text('Fenrir (synthetic)'));
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('a short label keeps its own width', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildEchoThemeData(EchoPalette.dark),
        home: const Center(
          child: SizedBox(
            width: 300,
            child: Align(alignment: Alignment.topLeft, child: Pill('Heart')),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(Pill)).width, lessThan(80));
  });
}
