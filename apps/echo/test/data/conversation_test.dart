import 'package:echo/data/lessons/conversation.dart';
import 'package:echo/data/lessons/conversation_prompt.dart';
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/data/lessons/lesson_script.dart';
import 'package:flutter_test/flutter_test.dart';

/// The user's own script, as typed.
const _typed = '''Interviewer: So, how do you usually approach a new project?
You: Well, I like to touch base with the team first, just to make sure we're all on the same page.
Interviewer: And how quickly do you adapt to new technologies?
You: Pretty quickly, actually. It usually takes me a few days to get the hang of things.''';

List<List<String>> _turns(PastedConversation c) => [
  for (final (who, said) in c.turns) [who, said],
];

void main() {
  group('a pasted conversation', () {
    test('names say who speaks and are not part of the line', () {
      final c = parseConversation(_typed);
      expect(_turns(c), [
        ['Interviewer', 'So, how do you usually approach a new project?'],
        ['You', "Well, I like to touch base with the team first, just to make sure we're all on the same page."],
        ['Interviewer', 'And how quickly do you adapt to new technologies?'],
        ['You', 'Pretty quickly, actually. It usually takes me a few days to get the hang of things.'],
      ]);
      expect(c.idioms, isEmpty);
    });

    test('a chat answer: code block, bold names, quotes, a wrapped line, idioms after it', () {
      const answer = '''Sure! Here's a conversation you can practise:

```
**Interviewer:** So, tell me about yourself.
**You:** "I'm a product designer with six years of experience,
mostly in fintech."
- Interviewer: What brings you here?
- You: I want to hit the ground running on a bigger team.

Idioms:
hit the ground running = start fast and well
- on the same page — agreeing on the plan
```

Let me know if you'd like another version!''';
      final c = parseConversation(answer);
      expect(_turns(c), [
        ['Interviewer', 'So, tell me about yourself.'],
        ['You', "I'm a product designer with six years of experience, mostly in fintech."],
        ['Interviewer', 'What brings you here?'],
        ['You', 'I want to hit the ground running on a bigger team.'],
      ], reason: 'the closing words after a blank line are not part of the last line');
      expect(
        [
          for (final i in c.idioms) [i.phrase, i.meaning],
        ],
        [
          ['hit the ground running', 'start fast and well'],
          ['on the same page', 'agreeing on the plan'],
        ],
      );
    });

    test('an answer of several paragraphs is one answer; a chat note after it is not', () {
      const answer = '''Recruiter: So, tell me a little bit about yourself.
You: Sure. I'm a data analyst with six years of experience, mostly in retail.

I started at a small startup. I spent three years there building dashboards.

Then I moved to a bank,
and I've been there ever since.
Recruiter: What are you looking for next?
You: A bigger team.

I'd like to lead a project from start to finish.

Let me know if you'd like the conversation shorter!''';
      expect(_turns(parseConversation(answer)), [
        ['Recruiter', 'So, tell me a little bit about yourself.'],
        [
          'You',
          "Sure. I'm a data analyst with six years of experience, mostly in retail. I started at a small startup. I spent three years there building dashboards. "
              "Then I moved to a bank, and I've been there ever since.",
        ],
        ['Recruiter', 'What are you looking for next?'],
        ['You', "A bigger team. I'd like to lead a project from start to finish."],
      ]);
    });

    test('names in any case are one person; notes are not people', () {
      final c = parseConversation('INTERVIEWER: Hi there.\ninterviewer (Sarah): Welcome.\nNote: keep it short.\nyou: Thanks!');
      expect(_turns(c), [
        ['Interviewer', 'Hi there.'],
        ['Interviewer', 'Welcome.'],
        ['You', 'Thanks!'],
      ]);
    });

    test('becomes two people: the one called You is the learner, each with their own voice', () {
      final c = conversationFrom(parseConversation(_typed), title: 'Interview');
      expect(c.speakers.map((s) => (s.name, s.me)), [('Interviewer', false), ('You', true)]);
      expect(c.speakers[1].voice, 'am_michael');
      expect(c.speakers[0].voice, isNot(c.speakers[1].voice));
      expect(c.turns.map((t) => t.speaker), [0, 1, 0, 1]);
      expect(c.problem, isNull);
    });

    test('without a "You", the second to speak is the learner; earlier choices are kept by name', () {
      final c = conversationFrom(parseConversation('Manager: Ready?\nAlex: Ready.'));
      expect(c.speakers.map((s) => s.me), [false, true]);
      final chosen = Conversation(
        title: '',
        turns: const [],
        speakers: const [
          ConversationSpeaker(name: 'manager', voice: 'am_fenrir', me: true),
          ConversationSpeaker(name: 'Alex', voice: 'af_bella'),
        ],
      );
      final again = conversationFrom(parseConversation('Manager: Ready?\nAlex: Ready.'), previous: chosen);
      expect(again.speakers.map((s) => (s.voice, s.me)), [('am_fenrir', true), ('af_bella', false)]);
    });
  });

  group('a conversation', () {
    final talk = Conversation(
      title: ' Interview ',
      speakers: const [
        ConversationSpeaker(name: 'Interviewer', voice: 'af_heart'),
        ConversationSpeaker(name: 'Nobody', voice: 'am_puck'),
        ConversationSpeaker(name: 'You', voice: 'am_michael', me: true),
      ],
      turns: const [
        ConversationTurn(speaker: 0, text: 'How do you start?'),
        ConversationTurn(speaker: 2, text: '  I touched base   with the team. '),
        ConversationTurn(speaker: 2, text: ' '),
      ],
      idioms: const [
        Idiom(phrase: 'touch base', meaning: 'check in briefly'),
        Idiom(phrase: 'Touch base'),
        Idiom(phrase: 'go the extra mile'),
      ],
    );

    test('tidied: blank lines and silent people dropped, idioms once', () {
      final t = talk.tidy();
      expect(t.title, 'Interview');
      expect(t.speakers.map((s) => s.name), ['Interviewer', 'You']);
      expect(t.turns, const [ConversationTurn(speaker: 0, text: 'How do you start?'), ConversationTurn(speaker: 1, text: 'I touched base with the team.')]);
      expect(t.idioms.map((i) => i.phrase), ['touch base', 'go the extra mile']);
      expect(t.idiomsIn(t.turns[1].text).map((i) => i.phrase), ['touch base'], reason: 'a verb may change form');
      expect(t.unused.map((i) => i.phrase), ['go the extra mile']);
    });

    test('says what is missing', () {
      expect(const Conversation(title: '', speakers: [], turns: []).problem, contains('Paste or write'));
      expect(
        const Conversation(
          title: '',
          speakers: [
            ConversationSpeaker(name: 'A', voice: 'af_heart'),
            ConversationSpeaker(name: 'B', voice: 'am_puck'),
          ],
          turns: [
            ConversationTurn(speaker: 0, text: 'Hi.'),
            ConversationTurn(speaker: 1, text: 'Hello.'),
          ],
        ).problem,
        'Choose which person is you.',
      );
    });

    test('a long answer is fine while each of its sentences is short enough', () {
      Conversation saying(String answer) => Conversation(
            title: '',
            speakers: const [
              ConversationSpeaker(name: 'Recruiter', voice: 'af_heart'),
              ConversationSpeaker(name: 'You', voice: 'am_puck', me: true),
            ],
            turns: [const ConversationTurn(speaker: 0, text: 'Tell me about yourself.'), ConversationTurn(speaker: 1, text: answer)],
          );
      final sentence = 'I spent about four and a half years there building writing tools with Dr. Lee and J. Smith. ';
      expect(saying(sentence * 8).problem, isNull, reason: '${(sentence * 8).length} characters, in sentences of ${sentence.length}');
      expect(sentencesOf(sentence * 2), hasLength(2), reason: '"Dr." and "J." end no sentence');
      expect(saying('${'very ' * 70}long.').problem, contains('too long for one sentence'));
      expect(saying('Yes. ' * 121).problem, contains('sentences; 120 at most'));
    });

    test('round-trips through JSON and through its text', () {
      final t = talk.tidy();
      final back = lessonScriptFromJson(t.toJson());
      expect(back, isA<Conversation>());
      expect(back, t);
      expect(t.toJson()['voice'], 'am_michael');
      final read = conversationFrom(parseConversation(t.toText()), previous: t, title: t.title);
      expect(read.turns, t.turns);
      expect(read.idioms, t.idioms);
      expect(
        lessonScriptFromJson(
          const IdiomSet(
            title: 'x',
            idioms: [Idiom(phrase: 'a')],
          ).toJson(),
        ),
        isA<IdiomSet>(),
      );
    });
  });

  test('the prompt names the people, asks for the idioms and shows the format', () {
    final c = conversationFrom(parseConversation(_typed));
    final withIdioms = conversationPrompt(
      Conversation(
        title: '',
        speakers: c.speakers,
        turns: c.turns,
        idioms: const [Idiom(phrase: 'touch base', meaning: 'check in briefly')],
      ),
      situation: 'a design job interview',
      myLines: 6,
      about: 'senior designer',
    );
    expect(withIdioms, contains('Situation: a design job interview'));
    expect(withIdioms, contains('The other person is "Interviewer". I am "You".'));
    expect(withIdioms, contains('About me: senior designer'));
    expect(withIdioms, contains('- touch base (check in briefly)'));
    expect(withIdioms, contains('exactly 6 lines'));
    expect(withIdioms, contains('Idioms:\ntouch base = check in briefly'));
    // Its own example reads back as a conversation.
    final example = withIdioms.substring(withIdioms.indexOf('```'));
    final read = parseConversation(example);
    expect(read.turns, hasLength(4));
    expect(read.idioms, hasLength(3));

    expect(withIdioms, contains('each answer 2 or 3 sentences'), reason: 'answers of a few sentences by default');
    final long = conversationPrompt(
      const Conversation(title: '', speakers: [], turns: []),
      answers: AnswerLength.long,
    );
    expect(long, contains('each answer 3 to 5 sentences'));
    expect(long, contains('all the sentences of an answer on its one line'));
    expect(
      conversationPrompt(
        const Conversation(title: '', speakers: [], turns: []),
        answers: AnswerLength.short,
      ),
      contains('each answer one sentence'),
    );

    final choose = conversationPrompt(const Conversation(title: '', speakers: [], turns: []), idioms: 5);
    expect(choose, contains('Choose 5 common American English idioms'));
    expect(choose, contains('Situation: a job interview'));
  });

  test('a speed no longer offered opens on the nearest one', () {
    expect(ttsSpeedOf(null), defaultTtsSpeed);
    expect(ttsSpeedOf(1.1), anyOf(1.0, 1.2));
    expect(ttsSpeedOf(1.23), 1.2);
    expect(ttsSpeedOf(0.8), 0.8);
    expect(ttsSpeedOf(1.4), 1.3);
  });
}
