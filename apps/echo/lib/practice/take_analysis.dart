import 'prosody.dart';

/// How each expected word was (or wasn't) said.
enum WordOp { match, substitute, omit, insert, repeat }

WordOp _op(String s) => WordOp.values.byName(s);

class ExpectedWord {
  const ExpectedWord(this.text, this.op, this.heard);
  final String text;
  final WordOp op;

  /// Index into [TakeAnalysis.heard], for match and substitute.
  final int? heard;
}

class HeardWord {
  const HeardWord(this.word, this.op, this.expected);
  final SpokenWord word;
  final WordOp op;

  /// Index into [TakeAnalysis.expected], for match and substitute.
  final int? expected;
}

/// The worker's `take.analyze` result: what was said, when, and how it lines
/// up with the expected words.
class TakeAnalysis {
  const TakeAnalysis({required this.durationUs, required this.text, required this.heard, required this.expected, this.approximate = false});

  final int durationUs;

  /// True when the words weren't recognised, only assumed.
  final bool approximate;
  final String text;
  final List<HeardWord> heard;
  final List<ExpectedWord> expected;

  /// (expected index, heard index) of every matched word, in order.
  List<(int, int)> get matches => [
        for (var i = 0; i < expected.length; i++)
          if (expected[i].op == WordOp.match) (i, expected[i].heard!),
      ];

  /// When the take can't be transcribed (worker or model unavailable): the
  /// expected words stretched linearly over the take's speech. Content is
  /// unverified, so the coach keeps to phrase-level advice (spec §05.3).
  factory TakeAnalysis.approximate(List<SpokenWord> expected, int speechStartUs, int speechEndUs) {
    final r0 = expected.first.startUs, r1 = expected.last.endUs;
    final scale = (speechEndUs - speechStartUs) / (r1 - r0).clamp(1, 1 << 62);
    int at(int us) => speechStartUs + ((us - r0) * scale).round();
    return TakeAnalysis(
      durationUs: speechEndUs,
      text: '',
      approximate: true,
      heard: [
        for (var i = 0; i < expected.length; i++)
          HeardWord(
            SpokenWord(expected[i].text, at(expected[i].startUs), at(expected[i].endUs), probability: 0.8),
            WordOp.match,
            i,
          ),
      ],
      expected: [for (var i = 0; i < expected.length; i++) ExpectedWord(expected[i].text, WordOp.match, i)],
    );
  }

  static int _us(Object? s) => ((s as num) * 1e6).round();

  /// The worker's format, so [TakeAnalysis.fromJson] reads it back.
  Map<String, Object?> toJson() => {
        'duration': durationUs / 1e6,
        'text': text,
        if (approximate) 'approximate': true,
        'heard': [
          for (final h in heard)
            {
              'text': h.word.text,
              'start': h.word.startUs / 1e6,
              'end': h.word.endUs / 1e6,
              if (h.word.probability != null) 'asr_probability': h.word.probability,
              if (h.word.syllables.isNotEmpty)
                'syllables': [
                  for (final y in h.word.syllables) {'start': y.startUs / 1e6, 'end': y.endUs / 1e6, if (y.stress != null) 'stress': y.stress},
                ],
              'op': h.op.name,
              'expected': h.expected,
            },
        ],
        'expected': [for (final e in expected) {'text': e.text, 'op': e.op.name, 'heard': e.heard}],
      };

  factory TakeAnalysis.fromJson(Map<String, dynamic> j) => TakeAnalysis(
        durationUs: _us(j['duration']),
        approximate: j['approximate'] == true,
        text: j['text'] as String,
        heard: [
          for (final w in (j['heard'] as List).cast<Map<String, dynamic>>())
            HeardWord(
              SpokenWord(
                w['text'] as String,
                _us(w['start']),
                _us(w['end']),
                probability: (w['asr_probability'] as num?)?.toDouble(),
                syllables: [
                  for (final y in ((w['syllables'] as List?) ?? const []).cast<Map<String, dynamic>>())
                    Syllable(_us(y['start']), _us(y['end']), stress: y['stress'] as int?),
                ],
              ),
              _op(w['op'] as String),
              w['expected'] as int?,
            ),
        ],
        expected: [
          for (final w in (j['expected'] as List).cast<Map<String, dynamic>>())
            ExpectedWord(w['text'] as String, _op(w['op'] as String), w['heard'] as int?),
        ],
      );
}
