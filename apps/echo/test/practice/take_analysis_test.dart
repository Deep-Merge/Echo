import 'dart:convert';
import 'dart:io';

import 'package:echo/practice/take_analysis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("parses the real worker's take.analyze reply", () {
    // Recorded from the worker on a synthetic voice saying "I would love to
    // come, but I have to work on Friday." against the expected "I'd ...".
    final j = jsonDecode(File('test/fixtures/take_analyze_reply.json').readAsStringSync()) as Map<String, dynamic>;
    final a = TakeAnalysis.fromJson(j);
    expect(a.expected.first.text, "I'd");
    expect(a.expected.first.op, WordOp.substitute);
    expect(a.expected.skip(1).every((e) => e.op == WordOp.match), isTrue);
    expect(a.matches.length, a.expected.length - 1);
    for (final (e, h) in a.matches) {
      expect(a.heard[h].expected, e);
      expect(a.heard[h].word.endUs, greaterThan(a.heard[h].word.startUs));
      expect(a.heard[h].word.syllables, isNotEmpty);
      expect(a.heard[h].word.probability, isNotNull);
    }
    expect(a.heard.where((h) => h.op == WordOp.insert).map((h) => h.word.text), ['would']);
  });
}
