// Mock conversation: the whole conversation as a role-play. The other
// person's lines are played; the learner answers each from memory, or in
// their own words, with no script on screen; the next line follows the
// answer. At the end, one report on the whole conversation.

import 'package:flutter/foundation.dart';

import '../../practice/coach.dart';
import '../../practice/compare.dart';
import '../../practice/score.dart';
import 'studio_controller.dart';
import 'studio_data.dart';

/// The sentences of the turn holding sentence [i] (first, last): a turn of
/// several sentences is voiced as one sentence of the lesson each.
(int, int) turnSpan(StudioLesson lesson, int i) {
  final s = lesson.sentences;
  bool same(int a, int b) {
    final x = s[a].turn, y = s[b].turn;
    return x != null && y != null && x.turn == y.turn && (x.parts > 1 || y.parts > 1);
  }

  var a = i, b = i;
  while (a > 0 && same(a - 1, i)) {
    a--;
  }
  while (b + 1 < s.length && same(b + 1, i)) {
    b++;
  }
  return (a, b);
}

/// What the turn holding sentence [i] says, all its sentences.
String turnText(StudioLesson lesson, int i) {
  final (a, b) = turnSpan(lesson, i);
  return [for (var k = a; k <= b; k++) lesson.sentences[k].words.map((w) => w.text).join(' ')].join(' ');
}

/// Where a mock conversation is.
enum ConversationStep {
  /// The other person is speaking.
  theySpeak,

  /// The learner is answering (recording).
  yourTurn,

  /// The other person's closing lines, after the learner's last.
  closing,

  /// All said; the last answers are being checked.
  checking,

  /// The report is showing.
  done,
}

/// The learner's answer to one line.
@immutable
class ConversationAnswer {
  const ConversationAnswer({required this.sentence, this.take, this.responseUs, this.speechUs, this.missed = false, this.checking = true, this.withLine = false});

  /// The learner's line (sentence index) this answers.
  final int sentence;
  final TakeResult? take;

  /// From the end of the other person's line to the first word of the answer.
  final int? responseUs;

  /// How long the learner spoke.
  final int? speechUs;

  /// Nothing was heard.
  final bool missed;

  /// The words are still being checked.
  final bool checking;

  /// The learner's line was on screen while answering: read, not recalled.
  final bool withLine;

  ConversationAnswer copyWith({TakeResult? take, bool? missed, bool? checking}) => ConversationAnswer(
    sentence: sentence,
    take: take ?? this.take,
    responseUs: responseUs,
    speechUs: speechUs,
    missed: missed ?? this.missed,
    checking: checking ?? this.checking,
    withLine: withLine,
  );

  /// What the learner said, as recognised; null until checked or when not recognised.
  String? get heardText {
    final c = take?.content;
    if (c == null || c.approximate) return null;
    final words = c.heard.map((h) => h.word.text).join(' ').trim();
    return words.isEmpty ? (c.text.trim().isEmpty ? null : c.text.trim()) : words;
  }
}

@immutable
class MockConversation {
  const MockConversation({required this.lines, this.at = 0, this.step = ConversationStep.theySpeak, this.shownUpTo = -1, this.answers = const {}});

  /// The learner's lines (sentence indexes), in order.
  final List<int> lines;

  /// Index into [lines]: the line being answered (or about to be).
  final int at;
  final ConversationStep step;

  /// The transcript shows sentences up to this index.
  final int shownUpTo;

  /// By sentence index.
  final Map<int, ConversationAnswer> answers;

  bool get done => step == ConversationStep.done;
  bool get running => step != ConversationStep.done;

  MockConversation copyWith({int? at, ConversationStep? step, int? shownUpTo, Map<int, ConversationAnswer>? answers}) =>
      MockConversation(lines: lines, at: at ?? this.at, step: step ?? this.step, shownUpTo: shownUpTo ?? this.shownUpTo, answers: answers ?? this.answers);

  MockConversation withAnswer(ConversationAnswer a) => copyWith(answers: {...answers, a.sentence: a});
}

/// One answer in the report.
class LineReport {
  const LineReport({required this.sentence, required this.answer, this.score, this.ownWords = false, this.scriptShare, this.pace, this.tip});
  final int sentence;
  final ConversationAnswer? answer;

  /// How the delivery matched the original; null when it couldn't be compared.
  final TakeScore? score;

  /// The answer used other words than the prepared line: its melody can't
  /// be laid over the original's, so only the delivery is judged.
  final bool ownWords;

  /// Share of the prepared line's words that were said.
  final double? scriptShare;

  /// Words per second against the original's (1 = the same).
  final double? pace;

  /// The one thing to work on, or to keep.
  final Cue? tip;

  bool get missed => answer == null || answer!.missed || (answer!.take?.comparison.reason == 'no_speech');
}

/// The whole conversation, judged.
class ConversationReport {
  const ConversationReport({required this.lines, required this.overall, required this.aspects, required this.responseUs, required this.pace, required this.scriptShare});

  factory ConversationReport.of(StudioLesson lesson, MockConversation c) {
    final lines = <LineReport>[];
    for (final i in c.lines) {
      final a = c.answers[i];
      final t = a?.take;
      if (t == null) {
        lines.add(LineReport(sentence: i, answer: a));
        continue;
      }
      final cmp = t.comparison;
      final score = scoreTake(cmp, t.coaching, content: t.content);
      final content = t.content;
      double? share;
      if (content != null && !content.approximate && content.expected.isNotEmpty) {
        share = content.matches.length / content.expected.length;
      }
      double? pace;
      final (ta, tb) = turnSpan(lesson, i);
      final words = [for (var k = ta; k <= tb; k++) ...lesson.sentences[k].words];
      final refUs = words.last.endUs - words.first.startUs;
      final heard = content == null || content.approximate ? words.length : content.heard.length;
      final spoke = a!.speechUs;
      if (spoke != null && spoke > 0 && refUs > 0 && heard > 0) {
        pace = (heard / spoke) / (words.length / refUs);
      }
      lines.add(
        LineReport(
          sentence: i,
          answer: a,
          score: cmp.verdict == Verdict.insufficientEvidence ? null : score,
          ownWords: cmp.verdict == Verdict.differentWords,
          scriptShare: share,
          pace: pace,
          tip: cmp.verdict == Verdict.insufficientEvidence ? null : t.coaching.primary,
        ),
      );
    }

    double? mean(Iterable<double> xs) => xs.isEmpty ? null : xs.reduce((x, y) => x + y) / xs.length;
    final compared = [
      for (final l in lines)
        if (!l.ownWords && l.score?.overall != null) l,
    ];
    // In your own words only clarity compares: the melody belongs to other words.
    double? aspectMean(Aspect asp) => mean([
      for (final l in lines)
        if (l.score?[asp].score case final v? when !l.ownWords || asp == Aspect.clarity) v,
    ]);
    return ConversationReport(
      lines: lines,
      overall: mean([for (final l in compared) l.score!.overall!]),
      aspects: {for (final asp in Aspect.values) asp: ?aspectMean(asp)},
      responseUs: mean([
        for (final l in lines)
          if (!l.missed && l.answer?.responseUs != null) l.answer!.responseUs!.toDouble(),
      ])?.round(),
      pace: mean([
        for (final l in lines)
          if (l.pace != null) l.pace!,
      ]),
      scriptShare: mean([
        for (final l in lines)
          if (l.scriptShare != null) l.scriptShare!,
      ]),
    );
  }

  final List<LineReport> lines;

  /// 0–1: the delivery of the answers that kept to the prepared lines.
  final double? overall;
  final Map<Aspect, double> aspects;

  /// Average time before answering.
  final int? responseUs;

  /// Average words per second against the original's.
  final double? pace;

  /// Average share of the prepared words said.
  final double? scriptShare;

  int get answered => lines.where((l) => !l.missed).length;

  /// Answers given with the learner's line on screen.
  int get withLine => lines.where((l) => !l.missed && (l.answer?.withLine ?? false)).length;
  int get ownWords => lines.where((l) => l.ownWords).length;
  int? get percent => overall == null ? null : (overall! * 100).round();

  String get band => switch (percent) {
    null => answered == 0 ? 'No answers heard' : 'Answered in your own words',
    >= 90 => 'Very close to the speaker',
    >= 75 => 'Close: a detail or two',
    >= 60 => 'Getting there',
    _ => 'Keep at it',
  };

  /// The best and the weakest aspects, when they differ.
  (Aspect, Aspect)? get extremes {
    final sorted = aspects.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
    if (sorted.length < 2 || sorted.first.value == sorted.last.value) return null;
    return (sorted.first.key, sorted.last.key);
  }

  /// A few plain sentences on the conversation as a whole.
  List<String> get summary {
    final out = <String>[];
    final n = lines.length;
    if (answered < n) out.add('You answered $answered of $n lines${n - answered == 1 ? '; one went unanswered' : ''}.');
    final r = responseUs;
    if (r != null) {
      final s = r / 1e6;
      out.add(
        s <= 1.2
            ? 'You answered promptly, ${_secs(r)} after the question on average, as in a real conversation.'
            : s <= 2.5
            ? 'You took ${_secs(r)} on average to start answering. In a real conversation, aim for about a second.'
            : 'You took ${_secs(r)} on average to start answering: know your lines well enough to come in within a second or two.',
      );
    }
    final pc = pace;
    if (pc != null) {
      out.add(
        pc < 0.8
            ? 'You spoke more slowly than the original (${_pct(pc)} of its pace). Keep the words flowing within each thought group.'
            : pc > 1.25
            ? 'You spoke faster than the original (${_pct(pc)} of its pace). Slow down at the stressed words.'
            : 'Your pace was close to the original (${_pct(pc)}).',
      );
    }
    final sh = scriptShare;
    if (sh != null && ownWords < answered) {
      out.add(
        sh >= 0.9
            ? 'You kept to your prepared lines (${_pct(sh)} of the words).'
            : 'You said ${_pct(sh)} of your prepared words${ownWords > 0 ? ', and answered $ownWords ${ownWords == 1 ? 'line' : 'lines'} in your own words' : ''}.',
      );
    } else if (ownWords > 0) {
      out.add(
        'You answered $ownWords ${ownWords == 1 ? 'line' : 'lines'} in your own words: Echo judged how clearly and how readily you spoke them. For feedback on the words, copy the conversation for an AI.',
      );
    }
    final ex = extremes;
    if (ex != null) out.add('Strongest: ${ex.$1.label}. Work on: ${ex.$2.label}.');
    final seen = withLine;
    if (seen > 0) {
      out.add(
        seen == answered
            ? 'Your lines were on screen for every answer. Next time, hide them (H) and answer from memory.'
            : 'Your line was on screen for $seen of $answered answers; the others you said from memory.',
      );
    }
    return out;
  }
}

String _secs(int us) => '${(us / 1e6).toStringAsFixed(1)} s';
String _pct(double v) => '${(v * 100).round()}%';

/// A prompt for any AI chat: the conversation as it went, for feedback on
/// the words (Echo judges the sound, not the language).
String mockConversationPrompt(StudioLesson lesson, MockConversation c) {
  final b = StringBuffer()
    ..writeln(
      'I am practising spoken American English. I just did a mock conversation ("${lesson.title}") as a role-play: '
      'the other person\'s lines were played to me, and I answered each one aloud without reading. '
      'Below is the conversation. For each of my answers you get the line I had prepared and what I actually said, '
      'as transcribed by speech recognition (so a small slip may be the recogniser\'s, not mine).',
    )
    ..writeln()
    ..writeln('Please give me feedback as a friendly American English coach:')
    ..writeln('1. For each of my answers: is what I said correct and natural? If not, give a better way to say it, and say why in one line.')
    ..writeln('2. Did my answers fit what the other person said?')
    ..writeln('3. Finally, the three most useful things to work on, with an example for each.')
    ..writeln()
    ..writeln('---');
  final last = c.lines.isEmpty ? -1 : c.lines.last;
  for (var i = 0; i < lesson.sentences.length; i = turnSpan(lesson, i).$2 + 1) {
    final s = lesson.sentences[i];
    if (!s.mine) {
      if (i > last && c.answers.isEmpty) continue;
      b.writeln('${s.turn?.name.isNotEmpty == true ? s.turn!.name : 'Them'}: ${turnText(lesson, i)}');
      continue;
    }
    final a = c.answers[i];
    b
      ..writeln('Me (prepared): ${turnText(lesson, i)}')
      ..writeln('Me (said): ${a == null || a.missed ? '(no answer)' : a.heardText ?? '(not transcribed)'}');
  }
  b.writeln('---');
  return b.toString();
}

/// Seconds, for the report.
String secondsLabel(int us) => _secs(us);

/// The other person's lines that close the conversation, after the
/// learner's last line.
(int, int)? closingLines(StudioLesson lesson) {
  final mine = lesson.myLines;
  if (mine.isEmpty) return null;
  final first = mine.last + 1;
  var end = first;
  while (end < lesson.sentences.length && !lesson.sentences[end].mine) {
    end++;
  }
  return end > first ? (first, end - 1) : null;
}
