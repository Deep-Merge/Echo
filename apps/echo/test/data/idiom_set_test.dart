import 'package:echo/data/lessons/idiom_prompt.dart';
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
      const Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ['I just wanted to touch base about the timeline.', "Let's touch base next week."]),
      const Idiom(phrase: 'hit the ground running', meaning: 'start fast and well', examples: ["I'm ready to hit the ground running."]),
      const Idiom(phrase: 'on the same page'),
    ]);
  });

  test('a set reads back what it writes', () {
    const set = IdiomSet(
      title: 'Teamwork',
      idioms: [
        Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ['Let’s touch base.']),
        Idiom(phrase: 'loop in', examples: ['I’ll loop you in.']),
      ],
    );
    expect(parseIdioms(set.toText()), set.idioms);
    expect(IdiomSet.fromJson(set.toJson()).toJson(), set.toJson());
  });

  test('tidy drops empty cards and blank examples; problems are named', () {
    const set = IdiomSet(
      title: '  Teamwork ',
      idioms: [
        Idiom(phrase: ' touch   base ', examples: ['', '  Let’s touch base. ']),
        Idiom(phrase: ''),
      ],
    );
    expect(set.tidy().idioms, [
      const Idiom(phrase: 'touch base', examples: ['Let’s touch base.']),
    ]);
    expect(set.tidy().title, 'Teamwork');
    expect(set.problem, isNull);
    expect(
      const IdiomSet(
        title: '',
        idioms: [Idiom(phrase: '')],
      ).problem,
      'Add at least one phrase.',
    );
    expect(
      const IdiomSet(
        title: '',
        idioms: [Idiom(phrase: '', meaning: 'x')],
      ).problem,
      'Idiom 1 has no phrase.',
    );
    expect(
      IdiomSet(
        title: '',
        idioms: [Idiom(phrase: 'x', examples: List.filled(80, 'A line.'))],
      ).problem,
      contains('81 lines'),
    );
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

  group('answers copied from a chat app', () {
    List<List<Object>> read(String text) => [
      for (final i in parseIdioms(text)) [i.phrase, i.meaning, i.examples],
    ];

    test('ChatGPT: a code block, with a line before and after', () {
      expect(
        read('''Here are your idioms in Echo's format:

```
touch base = make brief contact
I just wanted to touch base about the timeline.
Let's touch base next week.

hit the ground running = start fast and well
I'm ready to hit the ground running on day one.
```

Let me know if you'd like more examples!'''),
        [
          [
            'touch base',
            'make brief contact',
            ['I just wanted to touch base about the timeline.', "Let's touch base next week."],
          ],
          [
            'hit the ground running',
            'start fast and well',
            ["I'm ready to hit the ground running on day one."],
          ],
        ],
      );
    });

    test('markdown: headings, bold, numbering, bullets, quotes and labels', () {
      expect(
        read('''### 1. **Touch base** = make brief contact
**Examples:**
- Example 1: "I just wanted to touch base about the timeline."
- *Let's touch base next week.*

### 2. **Loop in** = include someone
1) “I'll loop in our designer early.”'''),
        [
          [
            'Touch base',
            'make brief contact',
            ['I just wanted to touch base about the timeline.', "Let's touch base next week."],
          ],
          [
            'Loop in',
            'include someone',
            ["I'll loop in our designer early."],
          ],
        ],
      );
    });

    test('a blank line between the phrase and its examples; a meaning on its own line', () {
      expect(
        read('''touch base =

Meaning: make brief contact
I wanted to touch base about the role.

Hope this helps.'''),
        [
          [
            'touch base',
            'make brief contact',
            ['I wanted to touch base about the role.'],
          ],
        ],
      );
    });

    test('without "=": blocks, a phrase ending in a colon', () {
      expect(
        read('''Here are some idioms:

touch base:
I wanted to touch base.

loop in - include someone
I'll loop you in.'''),
        [
          [
            'touch base',
            '',
            ['I wanted to touch base.'],
          ],
          [
            'loop in',
            'include someone',
            ["I'll loop you in."],
          ],
        ],
      );
    });
  });

  test('a paste adds only what is new, to the idioms already there', () {
    final r = mergeIdioms(
      [
        const Idiom(phrase: 'Touch base', examples: ["Let's touch base next week."]),
        const Idiom(phrase: ''),
      ],
      [
        const Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ["Let’s touch base next week", 'I wanted to touch base.']),
        const Idiom(phrase: 'loop in', meaning: 'include', examples: ["I'll loop you in."]),
      ],
    );
    expect(r.idioms.map((i) => [i.phrase, i.meaning, i.examples]).toList(), [
      [
        'Touch base',
        'make brief contact',
        ["Let's touch base next week.", 'I wanted to touch base.'],
      ],
      [
        'loop in',
        'include',
        ["I'll loop you in."],
      ],
    ]);
    expect((r.added, r.examples), (1, 2));
  });

  test('the prompt: the idioms you have, the format Echo reads', () {
    const set = IdiomSet(
      title: 'Teamwork',
      idioms: [
        Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ["Let's touch base."]),
      ],
    );
    final prompt = idiomPrompt(set, examples: 2, about: 'backend engineer');
    expect(prompt, contains('About me: backend engineer'));
    expect(prompt, contains('- touch base (meaning: make brief contact)'));
    expect(prompt, contains("I already have: Let's touch base."));
    expect(prompt, contains('2 new example sentences'));
    expect(prompt, contains('inside one code block'));
    // Its own example of the format reads back as idioms.
    final example = prompt.substring(prompt.indexOf('Like this:'));
    expect(parseIdioms(example).map((i) => i.phrase), ['touch base', 'hit the ground running']);

    final open = idiomPrompt(const IdiomSet(title: 'Leadership', idioms: []), idioms: 6);
    expect(open, contains('Choose 6 common'));
    expect(open, contains('on this topic: Leadership'));
    expect(open, isNot(contains('About me')));
  });
}
