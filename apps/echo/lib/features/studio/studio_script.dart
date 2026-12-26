// The sentence as text to read from: large, wrapped like prose, never
// squeezed by timing. The words being practiced are bright, the spoken word
// is lit during playback, and the hints the learner keeps switched on mark
// stress, pauses and the rise or fall at group ends.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/lessons/idiom_set.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'sentence_marks.dart';
import '../../practice/word_stress.dart';
import 'studio_controller.dart';
import 'studio_data.dart';

TextStyle scriptStyle(BuildContext context) =>
    context.echo.text.display.copyWith(fontSize: 34, height: 1.45, fontWeight: FontWeight.w500, letterSpacing: -0.2);

class StudioScript extends StatelessWidget {
  const StudioScript({
    super.key,
    required this.lesson,
    required this.state,
    required this.controller,
    required this.unit,
    required this.playhead,
    this.flagged = const {},
  });

  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final PracticeUnit unit;
  final ValueNotifier<int?> playhead;

  /// Words the coach's cue is about.
  final Set<int> flagged;

  @override
  Widget build(BuildContext context) {
    final s = lesson.sentences[state.sentence];
    final marks = SentenceMarks.of(lesson, state.sentence);
    // In an example sentence, the idiom it is there to show; in a
    // conversation line, every idiom it uses.
    final note = s.note;
    final texts = [for (final w in s.words) w.text];
    final phrase = <int>{
      if (note != null && !note.isPhrase) ...phraseSpan(texts, note.phrase),
      for (final i in s.turn?.idioms ?? const <Idiom>[]) ...phraseSpan(texts, i.phrase),
      for (final (phrase, _) in s.saved?.idioms ?? const <(String, String)>[]) ...phraseSpan(texts, phrase),
    };
    return ValueListenableBuilder<int?>(
      valueListenable: playhead,
      builder: (context, t, _) {
        final now = t == null || !state.playing ? null : _wordAt(s, t);
        // Each word with its marks is one piece that wraps as a whole;
        // hyphen halves ("long" "-term") stay together on one line.
        final pieces = <Widget>[];
        var run = <Widget>[];
        for (var i = 0; i < s.words.length; i++) {
          final join = i + 1 < s.words.length && (s.words[i + 1].text.startsWith('-') || s.words[i].text.endsWith('-'));
          run.addAll(_word(context, s, marks, i, now,
              joinNext: join, inPhrase: phrase.contains(i), phrasePrev: phrase.contains(i - 1), phraseNext: phrase.contains(i + 1)));
          if (!join) {
            pieces.add(Row(mainAxisSize: MainAxisSize.min, children: run));
            run = [];
          }
        }
        return Wrap(
          spacing: 0,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: pieces,
        );
      },
    );
  }

  /// The word being heard: the last one that has started.
  int? _wordAt(StudioSentence s, int t) {
    if (t < s.words.first.startUs - 80000 || t > s.words.last.endUs + 80000) return null;
    var k = 0;
    for (var i = 0; i < s.words.length; i++) {
      if (s.words[i].startUs <= t) k = i;
    }
    return k;
  }

  List<Widget> _word(
    BuildContext context,
    StudioSentence s,
    SentenceMarks marks,
    int i,
    int? now, {
    bool joinNext = false,
    bool inPhrase = false,
    bool phrasePrev = false,
    bool phraseNext = false,
  }) {
    final p = context.echo.palette;
    final concealed = state.concealed;
    final inUnit = i >= unit.first && i < unit.end;
    final stressed = !concealed && state.hint(Hint.stress) && marks.emphasis.contains(i);
    final syllable = concealed || !state.hint(Hint.syllables) ? null : stressedLetters(s.words[i]);
    final ending = concealed || !state.hint(Hint.melody) ? null : marks.endingAt(i);
    final pause = !concealed && state.hint(Hint.pauses) && marks.pausesAfter.contains(i);
    final g = s.groupOf(i);
    return [
      _ScriptWord(
        joinedLeft: i > 0 && (s.words[i].text.startsWith('-') || s.words[i - 1].text.endsWith('-')),
        joinedRight: joinNext && ending == null && !pause,
        text: s.words[i].text,
        inUnit: inUnit,
        upcoming: inUnit && now != null && i > now,
        current: now == i,
        stressed: stressed,
        syllable: syllable,
        inPhrase: inPhrase && !concealed,
        // The highlight is one shape across the idiom: round only its ends.
        phraseOpenLeft: phrasePrev,
        phraseOpenRight: phraseNext && ending == null && !pause,
        flagged: !concealed && flagged.contains(i),
        concealed: concealed,
        ending: ending,
        onTap: () => controller.audition(state.sentence, i),
        onDoubleTap: () => controller.repeatGroup(g),
      ),
      if (ending != null)
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 4),
          child: Icon(
            ending == 'rise' ? LucideIcons.arrowUpRight : LucideIcons.arrowDownRight,
            size: MediaQuery.textScalerOf(context).scale(24),
            color: inUnit ? p.reference : p.textTertiary,
            semanticLabel: ending == 'rise' ? 'voice rises' : 'voice falls',
          ),
        ),
      if (pause)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Semantics(
            label: 'pause',
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var k = 0; k < 2; k++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  width: 2,
                  height: MediaQuery.textScalerOf(context).scale(24),
                  decoration: BoxDecoration(color: p.textTertiary, borderRadius: BorderRadius.circular(1)),
                ),
            ]),
          ),
        )
      else if (!joinNext)
        // Inside the idiom the highlight runs on across the space.
        inPhrase && phraseNext && !concealed && ending == null
            ? Container(
                width: MediaQuery.textScalerOf(context).scale(4),
                height: MediaQuery.textScalerOf(context).scale(34) * 1.45,
                color: p.reference.withValues(alpha: 0.10),
              )
            : SizedBox(width: MediaQuery.textScalerOf(context).scale(4)),
    ];
  }
}

class _ScriptWord extends StatefulWidget {
  const _ScriptWord({
    required this.text,
    required this.inUnit,
    required this.upcoming,
    required this.current,
    required this.stressed,
    this.syllable,
    required this.flagged,
    required this.concealed,
    this.inPhrase = false,
    this.phraseOpenLeft = false,
    this.phraseOpenRight = false,
    required this.ending,
    required this.onTap,
    required this.onDoubleTap,
    this.joinedLeft = false,
    this.joinedRight = false,
  });

  /// Half of a hyphenated word: no padding where the halves meet.
  final bool joinedLeft, joinedRight;
  final String text;
  final bool inUnit;
  final bool upcoming;
  final bool current;
  final bool stressed;

  /// The letters of the word's stressed syllable, [start, end), marked.
  final (int, int)? syllable;

  /// Part of the idiom the example sentence shows.
  final bool inPhrase;
  final bool phraseOpenLeft, phraseOpenRight;
  final bool flagged;
  final bool concealed;
  final String? ending;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  @override
  State<_ScriptWord> createState() => _ScriptWordState();
}

class _ScriptWordState extends State<_ScriptWord> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final base = scriptStyle(context);
    final color = !widget.inUnit ? p.textTertiary : (widget.upcoming ? p.textSecondary : p.textPrimary);
    var style = base.copyWith(color: color);
    if (widget.stressed) {
      style = style.copyWith(
        fontWeight: FontWeight.w600,
        color: widget.inUnit ? Color.alphaBlend(p.reference.withValues(alpha: 0.85), p.textPrimary) : p.textTertiary,
        decoration: TextDecoration.underline,
        decorationColor: (widget.inUnit ? p.reference : p.textTertiary).withValues(alpha: 0.75),
        decorationThickness: 2,
      );
    }
    if (widget.flagged) {
      style = style.copyWith(
        decoration: TextDecoration.underline,
        decorationColor: p.caution,
        decorationStyle: TextDecorationStyle.dotted,
        decorationThickness: 2.5,
      );
    }
    final syllable = widget.concealed ? null : widget.syllable;
    final semantic = [
      widget.text,
      if (widget.inPhrase) 'idiom',
      if (widget.stressed) 'stressed',
      if (syllable != null) 'stress on ${widget.text.substring(syllable.$1, syllable.$2)}',
      if (widget.ending != null) widget.ending == 'rise' ? 'voice rises' : 'voice falls',
      if (widget.flagged) 'see coach',
    ].join(', ');
    final accent = widget.inUnit ? p.reference : p.textTertiary;
    final Widget text;
    if (syllable == null) {
      text = Text(widget.text, style: widget.concealed ? style.copyWith(color: Colors.transparent, decoration: TextDecoration.none) : style);
    } else {
      final (a, b) = syllable;
      final strong = style.copyWith(color: accent, fontWeight: widget.stressed ? FontWeight.w800 : FontWeight.w700);
      final scaler = MediaQuery.textScalerOf(context);
      double width(String t, TextStyle st) => (TextPainter(text: TextSpan(text: t, style: st), textDirection: TextDirection.ltr, textScaler: scaler)..layout()).width;
      final left = width(widget.text.substring(0, a), style);
      final mid = width(widget.text.substring(a, b), strong);
      final dot = scaler.scale(6);
      text = Stack(clipBehavior: Clip.none, children: [
        Text.rich(TextSpan(style: style, children: [
          TextSpan(text: widget.text.substring(0, a)),
          TextSpan(text: widget.text.substring(a, b), style: strong),
          TextSpan(text: widget.text.substring(b)),
        ])),
        // A dot over the stressed syllable, as dictionaries mark it.
        Positioned(
          left: left + (mid - dot) / 2,
          top: 0,
          child: Container(width: dot, height: dot, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
        ),
      ]);
    }
    return Semantics(
      button: true,
      label: widget.concealed ? 'Hidden word' : semantic,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          onDoubleTap: widget.onDoubleTap,
          child: AnimatedContainer(
            duration: echo.motion(Motion.fast),
            padding: EdgeInsets.only(left: widget.joinedLeft ? 0 : 3, right: widget.joinedRight ? 0 : 3),
            decoration: BoxDecoration(
              color: widget.current
                  ? p.reference.withValues(alpha: 0.22)
                  : (_hover && !widget.concealed ? p.surface2 : (widget.inPhrase ? p.reference.withValues(alpha: 0.10) : null)),
              borderRadius: widget.inPhrase ? BorderRadius.horizontal(left: Radius.circular(widget.phraseOpenLeft ? 0 : 8), right: Radius.circular(widget.phraseOpenRight ? 0 : 8)) : BorderRadius.circular(8),
            ),
            child: widget.concealed
                ? Stack(alignment: Alignment.center, children: [
                    text,
                    Positioned.fill(
                      child: FractionallySizedBox(
                        heightFactor: 0.3,
                        child: DecoratedBox(decoration: BoxDecoration(color: p.surface2, borderRadius: Radii.pill)),
                      ),
                    ),
                  ])
                : text,
          ),
        ),
      ),
    );
  }
}

/// What the marks mean; only the hints that are on.
class ScriptLegend extends StatelessWidget {
  const ScriptLegend({super.key, required this.hints});
  final Set<Hint> hints;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final st = echo.text.caption.copyWith(color: p.textTertiary);
    Widget item(Widget mark, String t) => Row(mainAxisSize: MainAxisSize.min, children: [mark, const SizedBox(width: 6), Text(t, style: st)]);
    return Wrap(spacing: Space.x5, runSpacing: Space.x1, children: [
      if (hints.contains(Hint.stress))
        item(
            Text('Aa',
                style: st.copyWith(fontWeight: FontWeight.w700, color: p.reference, decoration: TextDecoration.underline, decorationColor: p.reference)),
            'emphasis'),
      if (hints.contains(Hint.syllables))
        item(
            Stack(clipBehavior: Clip.none, children: [
              Text.rich(TextSpan(style: st, children: [
                TextSpan(text: 'Py', style: st.copyWith(color: p.reference, fontWeight: FontWeight.w700)),
                const TextSpan(text: 'thon'),
              ])),
              Positioned(left: 5, top: -3, child: Container(width: 4, height: 4, decoration: BoxDecoration(color: p.reference, shape: BoxShape.circle))),
            ]),
            'stressed syllable'),
      if (hints.contains(Hint.melody)) ...[
        item(Icon(LucideIcons.arrowDownRight, size: 14, color: p.reference), 'voice falls'),
        item(Icon(LucideIcons.arrowUpRight, size: 14, color: p.reference), 'voice rises'),
      ],
      if (hints.contains(Hint.pauses))
        item(Row(mainAxisSize: MainAxisSize.min, children: [
          for (var k = 0; k < 2; k++) Container(margin: const EdgeInsets.symmetric(horizontal: 1), width: 2, height: 12, color: p.textTertiary),
        ]), 'pause'),
    ]);
  }
}
