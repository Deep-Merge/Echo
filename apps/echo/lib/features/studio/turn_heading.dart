// In a conversation, above the sentence: what the other person just said
// (the line you answer, with a button to hear it), which of your lines this
// is, and the idioms it uses.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'studio_controller.dart';
import 'studio_data.dart';

class TurnHeading extends StatelessWidget {
  const TurnHeading({super.key, required this.lesson, required this.state, required this.controller, this.compact = false});

  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = lesson.sentences[state.sentence];
    final turn = s.turn;
    if (!lesson.isConversation || turn == null) return const SizedBox.shrink();
    final echo = context.echo;
    final p = echo.palette;
    final eyebrow = echo.text.caption.copyWith(color: p.textTertiary, letterSpacing: 0.9, fontWeight: FontWeight.w600, fontSize: 11);
    final gap = compact ? Space.x2 : Space.x3;

    if (!s.mine) {
      return Padding(
        padding: EdgeInsets.only(bottom: gap),
        child: Text('${turn.name.toUpperCase()}’S LINE  ·  HEARD BEFORE YOURS', style: eyebrow),
      );
    }

    // A later sentence of a long answer: still under the line it answers.
    final turnRange = lesson.turnOf(state.sentence) ?? (state.sentence, state.sentence);
    final cue = lesson.cueOf(turnRange.$1);
    final mine = lesson.myLines.indexOf(state.sentence);
    final where = !lesson.longAnswers
        ? 'YOUR LINE ${mine + 1} OF ${lesson.myLines.length}'
        : [
            'YOUR ANSWER ${lesson.myTurns.indexOf(turnRange) + 1} OF ${lesson.myTurns.length}',
            if (turnRange.$2 > turnRange.$1) 'SENTENCE ${state.sentence - turnRange.$1 + 1} OF ${turnRange.$2 - turnRange.$1 + 1}',
          ].join('  ·  ');
    final asked = cue == null ? null : [for (var k = cue.$1; k <= cue.$2; k++) lesson.sentences[k].text].join(' ');
    final who = cue == null ? null : lesson.sentences[cue.$2].turn?.name;
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (asked != null) ...[
            Semantics(
              container: true,
              label: '$who says: $asked',
              child: Container(
                padding: EdgeInsets.fromLTRB(compact ? Space.x3 : Space.x4, Space.x2, Space.x2, Space.x2),
                decoration: BoxDecoration(
                  color: p.surface1,
                  borderRadius: Radii.card,
                  border: Border(left: BorderSide(color: p.lineStrong, width: 3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(who!.toUpperCase(), style: eyebrow),
                          const SizedBox(height: 2),
                          Text(asked, style: (compact ? echo.text.caption.copyWith(fontSize: 13) : echo.text.body).copyWith(color: p.textSecondary)),
                        ],
                      ),
                    ),
                    EchoIconButton(icon: LucideIcons.volume2, tooltip: 'Hear $who', size: compact ? 36 : 32, iconSize: 16, onPressed: state.busy ? null : controller.hearCue),
                  ],
                ),
              ),
            ),
            SizedBox(height: gap),
          ],
          Wrap(
            spacing: Space.x3,
            runSpacing: Space.x1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(where, style: eyebrow),
              for (final i in turn.idioms)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: i.phrase,
                        style: echo.text.label.copyWith(color: p.reference, fontSize: compact ? 13 : null),
                      ),
                      if (i.meaning.isNotEmpty)
                        TextSpan(
                          text: '  ${i.meaning}',
                          style: echo.text.caption.copyWith(color: p.textSecondary),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
