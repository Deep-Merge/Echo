import 'package:echo/data/lessons/idiom_set.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pasted text becomes idioms: phrase = meaning, then examples', () {
    final idioms = parseIdioms('''
touch base = make brief contact
I just wanted to touch base about the timeline.
  Let's touch base next week.

1. hit the ground running: start fast and well
- I'm ready to hit the ground running.

on the same page
''');
    expect(idioms, [
      const Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: [
        'I just wanted to touch base about the timeline.',
        "Let's touch base next week.",
      ]),
      const Idiom(phrase: 'hit the ground running', meaning: 'start fast and well', examples: ["I'm ready to hit the ground running."]),
      const Idiom(phrase: 'on the same page'),
    ]);
  });

  test('a set reads back what it writes', () {
    const set = IdiomSet(title: 'Teamwork', idioms: [
      Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ['Let’s touch base.']),
      Idiom(phrase: 'loop in', examples: ['I’ll loop you in.']),
    ]);
    expect(parseIdioms(set.toText()), set.idioms);
    expect(IdiomSet.fromJson(set.toJson()).toJson(), set.toJson());
  });

  test('tidy drops empty cards and blank examples; problems are named', () {
    const set = IdiomSet(title: '  Teamwork ', idioms: [
      Idiom(phrase: ' touch   base ', examples: ['', '  Let’s touch base. ']),
      Idiom(phrase: ''),
    ]);
    expect(set.tidy().idioms, [const Idiom(phrase: 'touch base', examples: ['Let’s touch base.'])]);
    expect(set.tidy().title, 'Teamwork');
    expect(set.problem, isNull);
    expect(const IdiomSet(title: '', idioms: [Idiom(phrase: '')]).problem, 'Add at least one phrase.');
    expect(const IdiomSet(title: '', idioms: [Idiom(phrase: '', meaning: 'x')]).problem, 'Idiom 1 has no phrase.');
    expect(IdiomSet(title: '', idioms: [Idiom(phrase: 'x', examples: List.filled(80, 'A line.'))]).problem, contains('81 lines'));
  });

  test('the idiom is found in its example, with the usual endings', () {
    List<String> w(String s) => s.split(' ');
    expect(phraseSpan(w("Let's touch base next week."), 'touch base'), {1, 2});
    expect(phraseSpan(w('We touched base on Monday.'), 'touch base'), {1, 2});
    expect(phraseSpan(w('She was hitting the ground running.'), 'hit the ground running'), {2, 3, 4, 5});
    expect(phraseSpan(w('Are we on the same page?'), 'on the same page'), {2, 3, 4, 5});
    expect(phraseSpan(w('Nothing to see here.'), 'touch base'), isEmpty);
  });

  test('a sentence note reads what the worker writes', () {
    final n = SentenceNote.fromJson({'idiom': 1, 'role': 'example', 'phrase': 'touch base', 'meaning': 'make brief contact'})!;
    expect((n.idiom, n.isPhrase, n.phrase, n.meaning), (1, false, 'touch base', 'make brief contact'));
    expect(SentenceNote.fromJson({'role': 'idiom'}), isNull);
    expect(SentenceNote.fromJson(null), isNull);
  });
}
