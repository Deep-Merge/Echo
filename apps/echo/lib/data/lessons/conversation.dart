// A conversation to role-play: people taking turns, each in their own
// voice, one of them the learner. Pasted as "Name: line" text (often an
// answer from ChatGPT or Claude); the names say who speaks and are never
// read aloud. The idioms it is there to practise are listed with it, and
// each line knows which of them it uses.

import 'package:flutter/foundation.dart';

import 'idiom_set.dart';
import 'lesson_script.dart';

/// One person in a conversation.
@immutable
class ConversationSpeaker {
  const ConversationSpeaker({required this.name, required this.voice, this.me = false});

  factory ConversationSpeaker.fromJson(Map<String, dynamic> j) => ConversationSpeaker(name: j['name'] as String? ?? '', voice: voiceById(j['voice'] as String?).id, me: j['me'] == true);

  final String name;
  final String voice;

  /// The learner: their lines are the ones practised.
  final bool me;

  Map<String, dynamic> toJson() => {'name': name, 'voice': voice, 'me': me};

  ConversationSpeaker copyWith({String? name, String? voice, bool? me}) => ConversationSpeaker(name: name ?? this.name, voice: voice ?? this.voice, me: me ?? this.me);

  @override
  bool operator ==(Object other) => other is ConversationSpeaker && other.name == name && other.voice == voice && other.me == me;
  @override
  int get hashCode => Object.hash(name, voice, me);
  @override
  String toString() => 'ConversationSpeaker($name, $voice${me ? ', me' : ''})';
}

/// One line of a conversation: who says it ([speaker], an index) and what.
@immutable
class ConversationTurn {
  const ConversationTurn({required this.speaker, required this.text});

  final int speaker;
  final String text;

  Map<String, dynamic> toJson() => {'speaker': speaker, 'text': text};

  @override
  bool operator ==(Object other) => other is ConversationTurn && other.speaker == speaker && other.text == text;
  @override
  int get hashCode => Object.hash(speaker, text);
  @override
  String toString() => 'ConversationTurn($speaker: $text)';
}

/// People in one conversation, at most (the worker's tts.MAX_SPEAKERS).
const maxConversationSpeakers = 4;

/// A lesson to be voiced from a conversation (a script job's input).
@immutable
class Conversation implements LessonScript {
  const Conversation({required this.title, required this.speakers, required this.turns, this.idioms = const [], this.speed = 1.0});

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        title: j['title'] as String? ?? '',
        speed: (j['speed'] as num?)?.toDouble() ?? 1.0,
        speakers: [for (final s in (j['speakers'] as List? ?? const [])) ConversationSpeaker.fromJson((s as Map).cast<String, dynamic>())],
        turns: [for (final t in (j['turns'] as List? ?? const [])) ConversationTurn(speaker: ((t as Map)['speaker'] as num?)?.toInt() ?? 0, text: t['text'] as String? ?? '')],
        idioms: [for (final i in (j['idioms'] as List? ?? const [])) Idiom.fromJson((i as Map).cast<String, dynamic>())],
      );

  @override
  final String title;
  @override
  final double speed;
  final List<ConversationSpeaker> speakers;
  final List<ConversationTurn> turns;

  /// The idioms the conversation practises (phrase and meaning).
  final List<Idiom> idioms;

  @override
  String get tag => 'Conversation';

  /// The learner's speaker index, or null when none is chosen.
  int? get me {
    final i = speakers.indexWhere((s) => s.me);
    return i < 0 ? null : i;
  }

  @override
  Map<String, dynamic> toJson() => {
        'kind': 'conversation',
        'title': title,
        'speed': speed,
        // The voice the learner imitates: the lesson's own.
        'voice': speakers.isEmpty ? ttsVoices.first.id : speakers[me ?? 0].voice,
        'speakers': [for (final s in speakers) s.toJson()],
        'turns': [for (final t in turns) t.toJson()],
        'idioms': [
          for (final i in idioms) {'phrase': i.phrase, 'meaning': i.meaning},
        ],
      };

  /// Tidied: blank lines and people with no lines dropped, idioms each once.
  @override
  Conversation tidy() {
    final kept = <ConversationTurn>[
      for (final t in turns)
        if (_clean(t.text).isNotEmpty && t.speaker >= 0 && t.speaker < speakers.length) ConversationTurn(speaker: t.speaker, text: _clean(t.text)),
    ];
    final used = [
      for (var i = 0; i < speakers.length; i++)
        if (kept.any((t) => t.speaker == i)) i,
    ];
    final seen = <String>{};
    return Conversation(
      title: _clean(title),
      speed: speed,
      speakers: [for (final i in used) speakers[i].copyWith(name: _clean(speakers[i].name))],
      turns: [for (final t in kept) ConversationTurn(speaker: used.indexOf(t.speaker), text: t.text)],
      idioms: [
        for (final i in idioms)
          if (_clean(i.phrase).isNotEmpty && seen.add(idiomKey(i.phrase))) Idiom(phrase: _clean(i.phrase), meaning: _clean(i.meaning)),
      ],
    );
  }

  /// Lines the learner says.
  List<ConversationTurn> get myTurns => [
        for (final t in turns)
          if (speakers[t.speaker].me) t,
      ];

  @override
  int get lineCount => turns.length;

  @override
  String? get problem {
    final t = tidy();
    if (t.turns.isEmpty) return 'Paste or write the conversation: one line per turn, starting with who says it.';
    if (t.speakers.length > maxConversationSpeakers) return 'That is ${t.speakers.length} people; $maxConversationSpeakers at most.';
    if (t.me == null) return 'Choose which person is you.';
    if (t.myTurns.isEmpty) return 'You have no lines yet.';
    if (t.lineCount > maxScriptLines) return 'That is ${t.lineCount} lines; $maxScriptLines at most. Split it into two lessons.';
    // A long answer is voiced sentence by sentence: each sentence is a line.
    final sentences = [for (final turn in t.turns) ...sentencesOf(turn.text)];
    if (sentences.length > maxConversationSentences) return 'That is ${sentences.length} sentences; $maxConversationSentences at most. Split it into two lessons.';
    for (final s in sentences) {
      if (s.length > maxScriptLineChars) return '“${s.substring(0, 30)}…” is too long for one sentence. Split it into shorter sentences.';
    }
    return null;
  }

  /// The idioms [text] uses (a verb may change form).
  List<Idiom> idiomsIn(String text) {
    final words = text.split(RegExp(r'\s+'));
    return [
      for (final i in idioms)
        if (phraseSpan(words, i.phrase).isNotEmpty) i,
    ];
  }

  /// Idioms none of the learner's lines use.
  List<Idiom> get unused => [
        for (final i in idioms)
          if (!myTurns.any((t) => idiomsIn(t.text).contains(i))) i,
      ];

  /// The conversation in the paste format ([parseConversation] reads it back).
  @override
  String toText() => [
        for (final t in turns) '${speakers[t.speaker].name}: ${t.text}',
        if (idioms.isNotEmpty) ...['', 'Idioms:', for (final i in idioms) i.meaning.isEmpty ? i.phrase : '${i.phrase} = ${i.meaning}'],
      ].join('\n');

  @override
  bool operator ==(Object other) =>
      other is Conversation && other.title == title && other.speed == speed && listEquals(other.speakers, speakers) && listEquals(other.turns, turns) && listEquals(other.idioms, idioms);
  @override
  int get hashCode => Object.hash(title, speed, Object.hashAll(speakers), Object.hashAll(turns), Object.hashAll(idioms));
}

/// The most sentences the PC voices in one conversation (the worker's limit).
const maxConversationSentences = 120;

/// The sentences of a turn, about as the PC splits it to voice it.
List<String> sentencesOf(String text) => [
      for (final s in text.split(_sentenceEnd))
        if (s.trim().isNotEmpty) s.trim(),
    ];

final _sentenceEnd = RegExp(r'(?<=[a-z0-9)]{2}[.!?]+["”’)]*)\s+(?=["“‘(]?[A-Z0-9])');

String _clean(String s) => s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');

/// What a pasted conversation says: who says each line, in order, and the
/// idioms listed after it.
typedef PastedConversation = ({List<(String, String)> turns, List<Idiom> idioms});

/// Names that start chat-app notes, not lines of the conversation.
const _notNames = {'note', 'notes', 'tip', 'tips', 'ps', 'p.s', 'here', 'sure', 'example', 'meaning', 'idioms', 'idiom', 'phrases', 'format'};

final _turnLine = RegExp(r"^\[?([A-Za-z][\w'.-]*(?: [A-Za-z][\w'.-]*){0,2})\]?(?:\s*\([^)]{0,40}\))?\s*[:：]\s*(.+)$");
final _idiomsHeader = RegExp(r'^(?:the\s+)?(?:idioms?|phrases?|expressions?)(?:\s+(?:used|i used|in this conversation|to practi[sc]e))*\s*:?$', caseSensitive: false);

/// Reads a conversation typed or pasted as text, including an answer copied
/// from ChatGPT or Claude:
///
///     Interviewer: So, how do you usually approach a new project?
///     You: Well, I like to touch base with the team first.
///
///     Idioms:
///     touch base = check in briefly
///
/// Every line starts with who says it. A line without a name carries on the
/// line before it, and so do paragraphs after a blank line: an answer can be
/// several paragraphs. A paragraph that reads like a chat app's note ("Let me
/// know if…") ends it. What chat apps add around it is ignored, as for idioms.
PastedConversation parseConversation(String text) {
  final turns = <(String, String)>[];
  final idioms = <Idiom>[];
  var inIdioms = false;
  var afterBlank = false;
  var listed = 0;
  // Paragraphs after the last line, kept until the next line or the end
  // shows whether they carry on its answer.
  final later = <String>[];
  var paragraph = '';
  void carryOn() {
    if (paragraph.isNotEmpty) later.add(paragraph);
    paragraph = '';
    final note = later.indexWhere(_chatNote.hasMatch);
    final kept = note < 0 ? later : later.sublist(0, note);
    if (kept.isNotEmpty && turns.isNotEmpty) {
      final (who, said) = turns.removeLast();
      turns.add((who, _unquote('$said ${kept.join(' ')}')));
    }
    later.clear();
  }

  for (final raw in text.replaceAll('\r\n', '\n').split('\n')) {
    final l = tidyPastedLine(raw);
    if (l == null) {
      afterBlank = true;
      if (paragraph.isNotEmpty) later.add(paragraph);
      paragraph = '';
      // The list ends at the first blank line after it starts.
      if (inIdioms && idioms.length > listed) inIdioms = false;
      continue;
    }
    if (_idiomsHeader.hasMatch(l)) {
      carryOn();
      inIdioms = true;
      listed = idioms.length;
      continue;
    }
    final turn = _turnLine.firstMatch(l);
    final name = turn?[1];
    if (turn != null && _notNames.contains(name!.toLowerCase()) && !inIdioms) continue; // "Note: …"
    final isTurn = turn != null && !_notNames.contains(name!.toLowerCase()) && !l.contains(' = ');
    if (inIdioms && !isTurn) {
      final at = l.indexOf('=');
      final (phrase, meaning) = at > 0 ? (l.substring(0, at).trim(), l.substring(at + 1).trim()) : _split(l);
      final sentence = at < 0 && meaning.isEmpty && RegExp(r'[.!?]$').hasMatch(l);
      if (phrase.isNotEmpty && phrase.split(' ').length <= 8 && !sentence) idioms.add(Idiom(phrase: _clean(phrase), meaning: _clean(meaning)));
      continue;
    }
    if (isTurn) {
      carryOn();
      inIdioms = false;
      afterBlank = false;
      final said = _unquote(turn[2]!.trim());
      if (said.isNotEmpty) turns.add((_title(name), said));
      continue;
    }
    // "touch base = check in briefly" with no header above it.
    final at = l.indexOf(' = ');
    if (at > 0 && l.substring(0, at).split(' ').length <= 8) {
      idioms.add(Idiom(phrase: _clean(l.substring(0, at)), meaning: _clean(l.substring(at + 3))));
      continue;
    }
    if (!afterBlank && turns.isNotEmpty) {
      final (who, said) = turns.removeLast();
      turns.add((who, _unquote('$said $l')));
    } else if (turns.isNotEmpty) {
      paragraph = paragraph.isEmpty ? l : '$paragraph $l';
    }
  }
  carryOn();
  return (turns: turns, idioms: idioms);
}

/// What a chat app says about its answer, after the conversation.
final _chatNote = RegExp(
  r"\b(?:let me know|feel free|hope (?:this|that|it) helps|would you like|do you want|want me to|i can (?:also )?(?:make|write|add|change|adjust|create|turn)|"
  r"here'?s|here is|(?:this|the|your) (?:conversation|dialogue|script|role-?play)|(?:these|the|your) (?:idioms|phrases|expressions)|good luck)\b",
  caseSensitive: false,
);

(String, String) _split(String l) {
  for (final sep in [' – ', ' — ', ' - ', ': ']) {
    final at = l.indexOf(sep);
    if (at > 0) return (l.substring(0, at).trim(), l.substring(at + sep.length).trim());
  }
  return (l, '');
}

String _unquote(String s) {
  final m = RegExp(r'^["“”„‘’](.+)["“”‘’]([.!?]?)$').firstMatch(s);
  return m != null && !m[1]!.contains(RegExp(r'["“”]')) ? '${m[1]}${m[2]}' : s;
}

/// "interviewer" and "INTERVIEWER" are one person: "Interviewer".
String _title(String name) {
  if (name.toUpperCase() != name && name.toLowerCase() != name) return name;
  return name.split(' ').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase()).join(' ');
}

/// Names that mean the learner.
const _meNames = {'you', 'me', 'i', 'myself', 'candidate', 'learner'};

/// Voices for the other people, in turn (the learner's is chosen apart).
const _otherVoices = ['af_heart', 'am_puck', 'af_bella', 'am_fenrir', 'af_nicole', 'am_michael'];

/// [pasted] as a conversation, keeping what [previous] had chosen for
/// people of the same name (their voice, and who is the learner). A new
/// learner is the person called "You" (or "Me"), else the second to speak.
Conversation conversationFrom(PastedConversation pasted, {Conversation? previous, String title = '', double speed = 1.0, String myVoice = 'am_michael'}) {
  final names = <String>[];
  for (final (who, _) in pasted.turns) {
    if (!names.any((n) => n.toLowerCase() == who.toLowerCase())) names.add(who);
  }
  ConversationSpeaker? before(String name) => previous?.speakers.where((s) => s.name.toLowerCase() == name.toLowerCase()).firstOrNull;
  var meAt = names.indexWhere((n) => before(n)?.me ?? false);
  if (meAt < 0) meAt = names.indexWhere((n) => _meNames.contains(n.toLowerCase()));
  if (meAt < 0) meAt = names.length >= 2 ? 1 : 0;
  final mine = names.isEmpty ? myVoice : (before(names[meAt])?.voice ?? myVoice);
  final others = [
    for (final v in _otherVoices)
      if (v != mine) v,
  ];
  var next = 0;
  final speakers = <ConversationSpeaker>[
    for (var i = 0; i < names.length; i++) ConversationSpeaker(name: names[i], me: i == meAt, voice: i == meAt ? mine : (before(names[i])?.voice ?? others[next++ % others.length])),
  ];
  return Conversation(
    title: title,
    speed: speed,
    speakers: speakers,
    turns: [for (final (who, said) in pasted.turns) ConversationTurn(speaker: names.indexWhere((n) => n.toLowerCase() == who.toLowerCase()), text: said)],
    idioms: pasted.idioms,
  );
}

/// Where a sentence of a conversation lesson sits: whose line it is, and
/// the idioms it uses (lesson.json's sentence `note`, kind "turn").
@immutable
class TurnNote {
  const TurnNote({required this.turn, required this.speaker, required this.name, required this.me, this.idioms = const [], this.part = 0, this.parts = 1});

  static TurnNote? fromJson(Object? j) {
    if (j is! Map || j['kind'] != 'turn') return null;
    return TurnNote(
      turn: (j['turn'] as num?)?.toInt() ?? 0,
      speaker: (j['speaker'] as num?)?.toInt() ?? 0,
      name: j['name'] as String? ?? '',
      me: j['me'] == true,
      part: (j['part'] as num?)?.toInt() ?? 0,
      parts: (j['parts'] as num?)?.toInt() ?? 1,
      idioms: [
        for (final i in (j['idioms'] as List? ?? const []))
          if (i is Map) Idiom(phrase: i['phrase'] as String? ?? '', meaning: i['meaning'] as String? ?? ''),
      ],
    );
  }

  final int turn;
  final int speaker;
  final String name;
  final bool me;
  final List<Idiom> idioms;

  /// A turn of several sentences is voiced as one sentence of the lesson
  /// each: this is sentence [part] of [parts].
  final int part;
  final int parts;

  Map<String, dynamic> toJson() => {
        'kind': 'turn',
        'turn': turn,
        'speaker': speaker,
        'name': name,
        'me': me,
        if (parts > 1) ...{'part': part, 'parts': parts},
        'idioms': [
          for (final i in idioms) {'phrase': i.phrase, 'meaning': i.meaning},
        ],
      };
}
