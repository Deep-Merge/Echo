// In an idiom lesson, above the sentence: which idiom this is, what it
// means, and whether you are saying the phrase itself or an example.

import 'package:flutter/material.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'studio_data.dart';

class IdiomHeading extends StatelessWidget {
  const IdiomHeading({super.key, required this.lesson, required this.sentence, this.compact = false});

  final StudioLesson lesson;
  final int sentence;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final note = lesson.sentences[sentence].note;
    if (note == null) return const SizedBox.shrink();
    final echo = context.echo;
    final p = echo.palette;
    final idioms = lesson.sentences.map((s) => s.note?.idiom ?? -1).reduce((a, b) => a > b ? a : b) + 1;
    final mine = [
      for (final s in lesson.sentences)
        if (s.note?.idiom == note.idiom && !(s.note?.isPhrase ?? true)) s,
    ];
    final example = mine.indexWhere((s) => identical(s, lesson.sentences[sentence]));
    final where = note.isPhrase ? 'THE PHRASE' : 'EXAMPLE ${example + 1} OF ${mine.length}';
    final eyebrow = echo.text.caption.copyWith(color: p.textTertiary, letterSpacing: 0.9, fontWeight: FontWeight.w600, fontSize: 11);
    return Semantics(
      container: true,
      label:
          'Idiom ${note.idiom + 1} of $idioms: ${note.phrase}${note.meaning == null ? '' : ', meaning ${note.meaning}'}. ${note.isPhrase ? 'The phrase on its own' : 'Example ${example + 1} of ${mine.length}'}',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: compact ? Space.x2 : Space.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('IDIOM ${note.idiom + 1} OF $idioms  ·  $where', style: eyebrow),
            SizedBox(height: compact ? 2 : Space.x1),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: note.phrase,
                    style: (compact ? echo.text.label.copyWith(fontSize: 15) : echo.text.heading).copyWith(color: p.reference),
                  ),
                  if (note.meaning != null && note.meaning!.isNotEmpty)
                    TextSpan(
                      text: '   ${note.meaning}',
                      style: (compact ? echo.text.caption.copyWith(fontSize: 13) : echo.text.body).copyWith(color: p.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
