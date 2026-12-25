// The prompt for writing a conversation in ChatGPT or Claude: copied into
// the chat app, its answer pasted back and read by [parseConversation].

import 'conversation.dart';

/// Lines for the learner, asked for.
const promptTurnChoices = [3, 4, 6];

/// How long each of the learner's answers is.
enum AnswerLength {
  short('1 sentence', 'one sentence, 12 to 25 words'),
  medium('2–3 sentences', '2 or 3 sentences, 25 to 50 words in all'),
  long('3–5 sentences', '3 to 5 sentences, 45 to 80 words in all, like a full interview answer');

  const AnswerLength(this.label, this.rule);
  final String label;
  final String rule;
}

/// A prompt for a role-play conversation in Echo's paste format.
///
/// [situation] is what the conversation is (a job interview, a salary
/// talk…). The idioms already listed in [current] are used; with none the AI
/// chooses [idioms] of them. The speakers keep [current]'s names when it has
/// two (else "Interviewer" and "You"). [about] is the learner in their words.
///
/// [answers] is how long each of the learner's answers is: an answer of
/// several sentences is practised sentence by sentence.
String conversationPrompt(Conversation current, {String situation = '', int myLines = 4, int idioms = 4, String about = '', AnswerLength answers = AnswerLength.medium}) {
  final tidy = current.tidy();
  final me = tidy.me;
  final names = tidy.speakers.length == 2 && me != null ? (them: tidy.speakers[1 - me].name, me: tidy.speakers[me].name) : (them: 'Interviewer', me: 'You');
  final where = situation.trim().isEmpty ? 'a job interview' : situation.trim();
  final listed = [
    for (final i in tidy.idioms)
      if (i.phrase.isNotEmpty) i,
  ];
  final b = StringBuffer()
    ..writeln(
      'I am practising spoken American English with an app called Echo. It reads a conversation aloud in natural '
      'American voices; I role-play my part: I hear the other person, then say my line. Write a short, realistic '
      'conversation I can practise.',
    )
    ..writeln()
    ..writeln('Situation: $where')
    ..writeln('The other person is "${names.them}". I am "${names.me}".');
  if (about.trim().isNotEmpty) b.writeln('About me: ${about.trim()}');
  b.writeln();
  if (listed.isEmpty) {
    b.writeln(
      'Choose $idioms common American English idioms or phrases that a confident native speaker would really use in '
      'this situation, and use each once in my lines.',
    );
  } else {
    b.writeln('Use each of these once, in my lines, exactly as written (a verb may change form, like "touched base"):');
    for (final i in listed) {
      b.writeln('- ${i.phrase}${i.meaning.isEmpty ? '' : ' (${i.meaning})'}');
    }
  }
  b
    ..writeln()
    ..writeln('The conversation:')
    ..writeln('- starts with ${names.them} and gives me exactly $myLines lines, each answering the line before it')
    ..writeln('- ${names.them}: short questions or reactions, under 20 words')
    ..writeln('- ${names.me}: each answer ${answers.rule}; spoken, warm and confident, with contractions and specific details')
    ..writeln('- at most one idiom per sentence, used naturally, never forced')
    ..writeln('- no stage directions, no emojis, no real company names')
    ..writeln()
    ..writeln('Answer in exactly this format, because Echo reads it as text:')
    ..writeln('- the whole answer inside one code block, with nothing before or after it')
    ..writeln('- one line per turn, starting with "${names.them}:" or "${names.me}:"; all the sentences of an answer on its one line')
    ..writeln('- then a blank line, "Idioms:", and each idiom you used as "phrase = meaning" (meaning in 2 to 6 plain words, lower case)')
    ..writeln('- no numbering, bullets, bold, headings, quotation marks or notes')
    ..writeln()
    ..writeln('Like this:')
    ..writeln('```')
    ..writeln('${names.them}: So, how do you usually approach a new project?')
    ..writeln(
      answers == AnswerLength.short
          ? "${names.me}: Well, I like to touch base with the team first, just to make sure we're all on the same page."
          : "${names.me}: Well, I like to touch base with the team first. That way we're all on the same page before anyone starts building.",
    )
    ..writeln('${names.them}: And how quickly do you pick up new tools?')
    ..writeln(
      answers == AnswerLength.short
          ? '${names.me}: Pretty quickly, actually, it usually takes me a few days to get the hang of things.'
          : '${names.me}: Pretty quickly, actually. It usually takes me a few days to get the hang of things.',
    )
    ..writeln()
    ..writeln('Idioms:')
    ..writeln('touch base = check in briefly')
    ..writeln('on the same page = agreeing on the plan')
    ..writeln('get the hang of = learn how to do')
    ..write('```');
  return b.toString();
}
