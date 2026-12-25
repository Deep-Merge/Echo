// The prompt for writing an idiom set in ChatGPT or Claude. Echo never calls
// an AI itself: the learner copies this prompt into the chat app they use and
// pastes the answer back, which [parseIdioms] reads.

import 'idiom_set.dart';

/// Example sentences asked for per idiom.
const promptExampleChoices = [2, 3, 4];

/// Idioms asked for when the set has none yet.
const promptIdiomChoices = [4, 5, 6];

/// A prompt asking for idioms in Echo's paste format. The phrases already
/// in [set] are kept (with their meaning and examples, which the answer must
/// not repeat); with none, the AI chooses [idioms] of them. [about] is the
/// learner's situation, in their words.
String idiomPrompt(IdiomSet set, {int examples = 3, int idioms = 5, String about = ''}) {
  final tidy = set.tidy();
  final topic = tidy.title.trim();
  final mine = [
    for (final i in tidy.idioms)
      if (i.phrase.isNotEmpty) i,
  ];
  final b = StringBuffer()
    ..writeln(
      'I am practising spoken American English for job interviews, with an app called Echo that reads your answer '
      'aloud in a natural American voice so I can repeat it.',
    )
    ..writeln();
  if (about.trim().isNotEmpty) {
    b
      ..writeln('About me: ${about.trim()}')
      ..writeln();
  }
  if (mine.isEmpty) {
    b.writeln(
      'Choose $idioms common, natural American English idioms or phrases that sound good in a job interview'
      '${topic.isEmpty ? '' : ', on this topic: $topic'}. Prefer ones a confident native speaker really uses at work, '
      'not old-fashioned or rare ones.',
    );
  } else {
    b.writeln('Here are the idioms and phrases I want to use${topic.isEmpty ? '' : ' (topic: $topic)'}:');
    for (final i in mine) {
      b.writeln('- ${i.phrase}${i.meaning.isEmpty ? '' : ' (meaning: ${i.meaning})'}');
      for (final e in i.examples) {
        b.writeln('  I already have: $e');
      }
    }
    b.writeln('Keep each phrase exactly as written${mine.any((i) => i.meaning.isNotEmpty) ? ', and keep the meanings I gave' : ''}.');
  }
  b
    ..writeln()
    ..writeln('For each one, give:')
    ..writeln('- its meaning, in 2 to 6 plain words, in lower case')
    ..writeln('- $examples ${mine.any((i) => i.examples.isNotEmpty) ? 'new ' : ''}example sentences I could say out loud in an interview')
    ..writeln()
    ..writeln('The example sentences:')
    ..writeln('- sound like a confident candidate talking to an interviewer: spoken, warm and professional, with contractions')
    ..writeln('- are one sentence each, 8 to 20 words')
    ..writeln('- use the exact phrase (a verb may change form, like "touched base")')
    ..writeln('- cover different moments: a past project, teamwork, a challenge, the new role')
    ..writeln('- use no other idioms and no real company names')
    ..writeln(mine.any((i) => i.examples.isNotEmpty) ? '- are different from the ones I already have' : '- are different from each other')
    ..writeln()
    ..writeln('Answer in exactly this format, because Echo reads it as text:')
    ..writeln('- the whole answer inside one code block, with nothing before or after it')
    ..writeln('- one idiom per group, with one blank line between groups')
    ..writeln('- the first line of a group is the phrase, then " = ", then the meaning')
    ..writeln('- then one example sentence per line')
    ..writeln('- no numbering, bullets, bold, headings, quotation marks or notes')
    ..writeln()
    ..writeln('Like this:')
    ..writeln('```')
    ..writeln('touch base = make brief contact')
    ..writeln('I just wanted to touch base about the timeline for the next round.')
    ..writeln("Let's touch base next week once you've reviewed my portfolio.")
    ..writeln()
    ..writeln('hit the ground running = start fast and well')
    ..writeln("I'm ready to hit the ground running on day one.")
    ..writeln("In my last role, I hit the ground running by shadowing the on-call team.")
    ..write('```');
  return b.toString();
}
