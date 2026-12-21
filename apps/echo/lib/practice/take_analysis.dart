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
  const TakeAnalysis({required this.durationUs, required this.text, required this.heard, required this.expected});

  final int durationUs;
  final String text;
  final List<HeardWord> heard;
  final List<ExpectedWord> expected;

  /// (expected index, heard index) of every matched word, in order.
  List<(int, int)> get matches => [
        for (var i = 0; i < expected.length; i++)
          if (expected[i].op == WordOp.match) (i, expected[i].heard!),
      ];

  static int _us(Object? s) => ((s as num) * 1e6).round();

  factory TakeAnalysis.fromJson(Map<String, dynamic> j) => TakeAnalysis(
        durationUs: _us(j['duration']),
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
