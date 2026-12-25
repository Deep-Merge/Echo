import 'package:flutter/foundation.dart';

import 'lesson_script.dart';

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
const ttsSpeeds = <(String, double)>[('Fast', 1.3), ('Brisk', 1.2), ('Natural', 1.0), ('Relaxed', 0.9), ('Slow', 0.8)];

/// The speed a new script lesson starts at: quicker than the voice's own
/// pace, which sounds slow next to real conversation.
const defaultTtsSpeed = 1.2;

/// [speed] as one of [ttsSpeeds] (the nearest): a lesson made with a speed
/// no longer offered opens on the closest one.
double ttsSpeedOf(double? speed) {
  if (speed == null) return defaultTtsSpeed;
  var best = ttsSpeeds.first.$2;
  for (final (_, s) in ttsSpeeds) {
    if ((s - speed).abs() < (best - speed).abs()) best = s;
  }
  return best;
}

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
class IdiomSet implements LessonScript {
  const IdiomSet({required this.title, required this.idioms, this.voice = 'af_heart', this.speed = 1.0});

  factory IdiomSet.fromJson(Map<String, dynamic> j) => IdiomSet(
        title: j['title'] as String? ?? '',
        voice: j['voice'] as String? ?? ttsVoices.first.id,
        speed: (j['speed'] as num?)?.toDouble() ?? 1.0,
        idioms: [for (final i in (j['idioms'] as List? ?? const [])) Idiom.fromJson((i as Map).cast<String, dynamic>())],
      );

  @override
  final String title;
  final List<Idiom> idioms;
  final String voice;
  @override
  final double speed;

  @override
  String get tag => 'Idioms';

  @override
  Map<String, dynamic> toJson() => {
        'kind': 'idioms',
        'title': title,
        'voice': voice,
        'speed': speed,
        'idioms': [for (final i in idioms) i.toJson()],
      };

  /// The idioms with something to say, tidied; what is sent to the worker.
  @override
  IdiomSet tidy() => IdiomSet(
        title: _clean(title),
        voice: voice,
        speed: speed,
        idioms: [for (final i in idioms) if (!i.isEmpty) i.trimmed()],
      );

  /// Lines the voice will say: each phrase, then its examples.
  @override
  int get lineCount => idioms.fold(0, (n, i) => n + 1 + i.examples.length);

  /// What stops this set from becoming a lesson, or null when it can.
  @override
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
  @override
  String toText() => [
        for (final i in idioms)
          [i.meaning.isEmpty ? i.phrase : '${i.phrase} = ${i.meaning}', ...i.examples].join('\n'),
      ].join('\n\n');
}

/// The worker's limits (tts.py), checked here first so the form can say so.
const maxScriptLines = 80;
const maxScriptLineChars = 300;

String _clean(String s) => s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');

/// Reads idioms typed or pasted as text, including an answer copied from
/// ChatGPT or Claude. Each idiom is a line with the phrase and, after `=`,
/// its meaning; the lines under it are example sentences.
///
///     touch base = make brief contact
///     I just wanted to touch base about the timeline.
///     Let's touch base next week.
///
///     hit the ground running = start fast and well
///     - I'm ready to hit the ground running.
///
/// What chat apps add is ignored: code fences, bullets and numbering,
/// **bold**, headings, quotation marks, labels such as "Example 1:", and
/// the lines before and after the idioms ("Here are…", "Let me know…").
/// Without any `=`, a blank line starts the next idiom and its first line
/// is the phrase (the meaning may follow `:` or ` - `).
List<Idiom> parseIdioms(String text) {
  final lines = [for (final l in text.replaceAll('\r\n', '\n').split('\n')) _tidyLine(l)];
  final out = lines.any((l) => l != null && _isHeader(l)) ? _byHeaders(lines) : _byBlocks(lines);
  return [for (final i in out) if (i.phrase.isNotEmpty) i.trimmed()];
}

/// One pasted line without what chat apps put around it (bullets, bold,
/// quotes…); null for a blank line or a code fence.
String? tidyPastedLine(String raw) => _tidyLine(raw);

/// One pasted line without its decoration; null for a blank line (or a
/// code fence, which counts as one).
String? _tidyLine(String raw) {
  var l = raw.trim();
  if (l.isEmpty || l.startsWith('```') || l.startsWith('~~~')) return null;
  l = l
      .replaceFirst(RegExp(r'^#{1,6}\s*'), '') // headings
      .replaceFirst(RegExp(r'^>\s*'), '') // quotes
      .replaceAll(RegExp(r'\*\*|__|`'), '') // bold, code
      .replaceFirst(RegExp(r'^(?:[-*•·–—]|\(?\d{1,2}[.):]|\(?[a-hA-H][.)])\s+'), '') // bullets, numbering
      .replaceFirst(RegExp(r'^(?:example|ex\.?|sentence)\s*\d*\s*[:.)-]\s*', caseSensitive: false), '')
      .replaceFirst(RegExp(r'^(?:idiom|phrase|expression)\s*\d*\s*:\s*', caseSensitive: false), '')
      .trim();
  // Italic markers, then quotation marks around the whole line.
  l = l.replaceAllMapped(RegExp(r'(^|\s)[*_](\S[^*_]*\S|\S)[*_](?=\s|[.,;:!?]|$)'), (m) => '${m[1]}${m[2]}');
  final quoted = RegExp(r'^["“”„‘’\x27](.+)["“”‘’\x27]([.!?]?)$').firstMatch(l);
  if (quoted != null && !quoted[1]!.contains(RegExp(r'["“”]'))) l = '${quoted[1]}${quoted[2]}';
  l = _clean(l);
  return l.isEmpty ? null : l;
}

bool _isHeader(String l) => l.contains('=');

/// What chat apps put before a colon that is not an idiom.
const _chatter = {'note', 'notes', 'tip', 'tips', 'ps', 'p.s.', 'example', 'examples', 'meaning', 'here you go', 'sure'};

/// A line that only introduces what follows: "Examples:", "Here are five
/// idioms:", "Meaning:".
bool _isLabel(String l) => l.endsWith(':') && l.split(' ').length <= 8;

String? _meaningLine(String l) => RegExp(r'^(?:meaning|means|definition)\s*[:=-]\s*(.+)$', caseSensitive: false).firstMatch(l)?[1];

List<Idiom> _byHeaders(List<String?> lines) {
  final out = <Idiom>[];
  String? phrase;
  var meaning = '';
  var examples = <String>[];
  // After a blank line, a line has to use the phrase to count as an example:
  // that drops "Let me know if you want more!" under the last idiom.
  var loose = false;
  void flush() {
    if (phrase != null) out.add(Idiom(phrase: phrase, meaning: meaning, examples: examples));
  }

  for (final l in lines) {
    if (l == null) {
      loose = true;
      continue;
    }
    if (_isHeader(l)) {
      flush();
      final at = l.indexOf('=');
      phrase = _clean(l.substring(0, at));
      meaning = _clean(l.substring(at + 1));
      examples = <String>[];
      loose = false;
      continue;
    }
    if (phrase == null || _isLabel(l)) continue; // before the first idiom
    final m = _meaningLine(l);
    if (m != null) {
      if (meaning.isEmpty) meaning = _clean(m);
      continue;
    }
    if (loose && phraseSpan(l.split(' '), phrase).isEmpty) {
      // A next idiom written another way ("loop in: include"), or chatter.
      final (p2, m2) = _splitMeaning(l.endsWith(':') ? l.substring(0, l.length - 1) : l);
      final bare = m2.isEmpty && !RegExp(r'[.!?]$').hasMatch(l); // "on the same page"
      if ((m2.isNotEmpty || bare) && p2.split(' ').length <= 6 && !_chatter.contains(p2.toLowerCase())) {
        flush();
        phrase = p2;
        meaning = m2;
        examples = <String>[];
        loose = false;
      }
      continue;
    }
    examples.add(l);
  }
  flush();
  return out;
}

List<Idiom> _byBlocks(List<String?> lines) {
  final blocks = <List<String>>[[]];
  for (final l in lines) {
    if (l == null) {
      if (blocks.last.isNotEmpty) blocks.add([]);
    } else {
      blocks.last.add(l);
    }
  }
  final out = <Idiom>[];
  for (final b in blocks) {
    // "Here are five idioms:" on its own is no idiom.
    if (b.isEmpty || (b.length == 1 && _isLabel(b.first))) continue;
    final rows = b;
    final (phrase, meaning) = _splitMeaning(rows.first.endsWith(':') ? rows.first.substring(0, rows.first.length - 1) : rows.first);
    var m = meaning;
    final examples = <String>[];
    for (final l in rows.skip(1)) {
      final mm = _meaningLine(l);
      if (mm != null && m.isEmpty) {
        m = _clean(mm);
      } else if (!_isLabel(l)) {
        examples.add(l);
      }
    }
    out.add(Idiom(phrase: phrase, meaning: m, examples: examples));
  }
  return out;
}

(String, String) _splitMeaning(String line) {
  for (final sep in [' – ', ' — ', ' - ', ': ']) {
    final at = line.indexOf(sep);
    if (at > 0) return (line.substring(0, at).trim(), line.substring(at + sep.length).trim());
  }
  return (line, '');
}

/// [s] for comparing: case, punctuation and curly apostrophes ignored.
String idiomKey(String s) => _key(s);

String _key(String s) => s.toLowerCase().replaceAll(RegExp('[‘’`´]'), "'").replaceAll(RegExp(r"[^a-z0-9' ]"), '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// [pasted] folded into [current]: an idiom already there gets the examples
/// it doesn't have (and a meaning, if it had none); the others are added.
/// Empty cards make room. Returns the set and what changed.
({List<Idiom> idioms, int added, int examples}) mergeIdioms(List<Idiom> current, List<Idiom> pasted) {
  final out = [for (final i in current) if (!i.isEmpty) i];
  var added = 0, examples = 0;
  for (final p in pasted) {
    final at = out.indexWhere((i) => _key(i.phrase) == _key(p.phrase));
    if (at < 0) {
      out.add(p);
      added++;
      examples += p.examples.length;
      continue;
    }
    final have = out[at];
    final known = {for (final e in have.examples) _key(e)};
    final fresh = [for (final e in p.examples) if (e.trim().isNotEmpty && known.add(_key(e))) e];
    examples += fresh.length;
    out[at] = Idiom(
      phrase: have.phrase,
      meaning: have.meaning.trim().isEmpty ? p.meaning : have.meaning,
      examples: [...have.examples.where((e) => e.trim().isNotEmpty), ...fresh],
    );
  }
  return (idioms: out, added: added, examples: examples);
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

/// The note sentence [text] carries in a lesson voiced from [idioms]: the
/// phrase itself or one of its examples, as the worker numbers them. Null
/// when the text is neither (edited since it was voiced).
SentenceNote? noteOf(List<Idiom> idioms, String text) {
  final k = _key(text);
  if (k.isEmpty) return null;
  for (final (i, idiom) in idioms.indexed) {
    final role = _key(idiom.phrase) == k
        ? NoteRole.idiom
        : idiom.examples.any((e) => _key(e) == k)
            ? NoteRole.example
            : null;
    if (role == null) continue;
    final meaning = idiom.meaning.trim().replaceAll(RegExp(r'\s+'), ' ');
    return SentenceNote(
      idiom: i,
      role: role,
      phrase: idiom.phrase.trim().replaceAll(RegExp(r'\s+'), ' '),
      meaning: meaning.isEmpty ? null : meaning,
    );
  }
  return null;
}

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
