import 'package:flutter/foundation.dart';

/// A voice Echo can speak a script in (the worker's tts.VOICES).
@immutable
class TtsVoice {
  const TtsVoice(this.id, this.name, this.description);
  final String id;
  final String name;
  final String description;
}

/// American English voices, all offline (Kokoro). The first is the default.
const ttsVoices = <TtsVoice>[
  TtsVoice('af_heart', 'Heart', 'Woman · warm'),
  TtsVoice('af_bella', 'Bella', 'Woman · bright'),
  TtsVoice('af_nicole', 'Nicole', 'Woman · soft'),
  TtsVoice('am_michael', 'Michael', 'Man · calm'),
  TtsVoice('am_puck', 'Puck', 'Man · upbeat'),
  TtsVoice('am_fenrir', 'Fenrir', 'Man · deep'),
];

TtsVoice voiceById(String? id) => ttsVoices.firstWhere((v) => v.id == id, orElse: () => ttsVoices.first);

/// Speaking speeds offered for a script: label and rate.
const ttsSpeeds = <(String, double)>[('Natural', 1.0), ('Relaxed', 0.9), ('Slow', 0.8)];

/// One idiom or phrase: what it means and sentences that use it.
@immutable
class Idiom {
  const Idiom({required this.phrase, this.meaning = '', this.examples = const []});

  factory Idiom.fromJson(Map<String, dynamic> j) => Idiom(
        phrase: j['phrase'] as String? ?? '',
        meaning: j['meaning'] as String? ?? '',
        examples: [...(j['examples'] as List? ?? const []).cast<String>()],
      );

  final String phrase;
  final String meaning;
  final List<String> examples;

  Idiom trimmed() => Idiom(
        phrase: _clean(phrase),
        meaning: _clean(meaning),
        examples: [for (final e in examples) if (_clean(e).isNotEmpty) _clean(e)],
      );

  bool get isEmpty => phrase.trim().isEmpty && meaning.trim().isEmpty && examples.every((e) => e.trim().isEmpty);

  Map<String, dynamic> toJson() => {'phrase': phrase, 'meaning': meaning, 'examples': examples};

  @override
  bool operator ==(Object other) =>
      other is Idiom && other.phrase == phrase && other.meaning == meaning && listEquals(other.examples, examples);

  @override
  int get hashCode => Object.hash(phrase, meaning, Object.hashAll(examples));

  @override
  String toString() => 'Idiom($phrase = $meaning; $examples)';
}

/// A lesson of idioms to be spoken by a voice (a script job's input).
@immutable
class IdiomSet {
  const IdiomSet({required this.title, required this.idioms, this.voice = 'af_heart', this.speed = 1.0});

  factory IdiomSet.fromJson(Map<String, dynamic> j) => IdiomSet(
        title: j['title'] as String? ?? '',
        voice: j['voice'] as String? ?? ttsVoices.first.id,
        speed: (j['speed'] as num?)?.toDouble() ?? 1.0,
        idioms: [for (final i in (j['idioms'] as List? ?? const [])) Idiom.fromJson((i as Map).cast<String, dynamic>())],
      );

  final String title;
  final List<Idiom> idioms;
  final String voice;
  final double speed;

  Map<String, dynamic> toJson() => {
        'kind': 'idioms',
        'title': title,
        'voice': voice,
        'speed': speed,
        'idioms': [for (final i in idioms) i.toJson()],
      };

  /// The idioms with something to say, tidied; what is sent to the worker.
  IdiomSet tidy() => IdiomSet(
        title: _clean(title),
        voice: voice,
        speed: speed,
        idioms: [for (final i in idioms) if (!i.isEmpty) i.trimmed()],
      );

  /// Lines the voice will say: each phrase, then its examples.
  int get lineCount => idioms.fold(0, (n, i) => n + 1 + i.examples.length);

  /// What stops this set from becoming a lesson, or null when it can.
  String? get problem {
    final t = tidy();
    if (t.idioms.isEmpty) return 'Add at least one phrase.';
    for (var k = 0; k < t.idioms.length; k++) {
      if (t.idioms[k].phrase.isEmpty) return 'Idiom ${k + 1} has no phrase.';
    }
    if (t.lineCount > maxScriptLines) return 'That is ${t.lineCount} lines; $maxScriptLines at most. Split it into two lessons.';
    for (final i in t.idioms) {
      for (final line in [i.phrase, ...i.examples]) {
        if (line.length > maxScriptLineChars) return '“${line.substring(0, 30)}…” is too long for one line. Split it into shorter sentences.';
      }
    }
    return null;
  }

  /// The set in the paste format ([parseIdioms] reads it back).
  String toText() => [
        for (final i in idioms)
          [i.meaning.isEmpty ? i.phrase : '${i.phrase} = ${i.meaning}', ...i.examples].join('\n'),
      ].join('\n\n');
}

/// The worker's limits (tts.py), checked here first so the form can say so.
const maxScriptLines = 80;
const maxScriptLineChars = 300;

String _clean(String s) => s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');

/// Reads idioms typed or pasted as text. A blank line starts the next idiom.
/// Its first line is the phrase, optionally with its meaning after `=`, `:`,
/// ` - ` or ` – `; the lines under it are example sentences. Bullets and
/// numbering are ignored.
///
///     touch base = make brief contact
///     I just wanted to touch base about the timeline.
///     Let's touch base next week.
///
///     hit the ground running: start fast and well
///     - I'm ready to hit the ground running.
List<Idiom> parseIdioms(String text) {
  final blocks = text.replaceAll('\r\n', '\n').split(RegExp(r'\n\s*\n'));
  final out = <Idiom>[];
  for (final block in blocks) {
    final lines = [
      for (final l in block.split('\n'))
        if (l.trim().isNotEmpty) l.trim().replaceFirst(RegExp(r'^(?:[-*•·]|\d+[.)])\s+'), ''),
    ];
    if (lines.isEmpty) continue;
    final (phrase, meaning) = _splitMeaning(lines.first);
    out.add(Idiom(phrase: phrase, meaning: meaning, examples: lines.sublist(1)).trimmed());
  }
  return out;
}

(String, String) _splitMeaning(String line) {
  for (final sep in [' = ', '=', ' – ', ' — ', ' - ', ': ']) {
    final at = line.indexOf(sep);
    if (at > 0) return (line.substring(0, at).trim(), line.substring(at + sep.length).trim());
  }
  return (line, '');
}

/// Where a sentence of a script lesson sits: which idiom, and whether it is
/// the phrase itself or an example (lesson.json's sentence `note`).
@immutable
class SentenceNote {
  const SentenceNote({required this.idiom, required this.role, required this.phrase, this.meaning});

  static SentenceNote? fromJson(Object? j) {
    if (j is! Map) return null;
    final idiom = j['idiom'], phrase = j['phrase'];
    if (idiom is! int || phrase is! String) return null;
    return SentenceNote(idiom: idiom, role: j['role'] == 'idiom' ? NoteRole.idiom : NoteRole.example, phrase: phrase, meaning: j['meaning'] as String?);
  }

  final int idiom;
  final NoteRole role;
  final String phrase;
  final String? meaning;

  bool get isPhrase => role == NoteRole.idiom;

  Map<String, dynamic> toJson() => {'idiom': idiom, 'role': role == NoteRole.idiom ? 'idiom' : 'example', 'phrase': phrase, 'meaning': meaning};
}

enum NoteRole { idiom, example }

/// Which of [words] spell [phrase] (the first place it appears), allowing
/// the usual endings: "touched base", "hitting the ground running". Empty
/// when the phrase isn't there.
Set<int> phraseSpan(List<String> words, String phrase) {
  String bare(String w) => w.toLowerCase().replaceAll(RegExp(r"[^a-z0-9']"), '');
  final target = [for (final t in phrase.split(RegExp(r'\s+'))) if (bare(t).isNotEmpty) bare(t)];
  final said = [for (final w in words) bare(w)];
  if (target.isEmpty) return const {};
  bool same(String w, String t) {
    if (w == t) return true;
    if (t.length < 3 || w.length <= t.length || w.length - t.length > 4) return false;
    // touch/touched, run/running, make/making, try/tried.
    final stem = t.replaceFirst(RegExp(r'[ey]$'), '');
    return w.startsWith(stem);
  }

  for (var i = 0; i + target.length <= said.length; i++) {
    var k = 0;
    while (k < target.length && same(said[i + k], target[k])) {
      k++;
    }
    if (k == target.length) return {for (var j = i; j < i + k; j++) j};
  }
  return const {};
}
