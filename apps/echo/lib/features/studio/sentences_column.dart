import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'studio_controller.dart';
import 'studio_data.dart';

const sentencesColumnWidth = 280.0;

/// The lesson's sentences, each in full, with practice status. Opens
/// scrolled to the sentence being practised.
class SentencesColumn extends StatefulWidget {
  const SentencesColumn({super.key, required this.lesson, required this.state, required this.controller, required this.status, this.width = sentencesColumnWidth, this.onSelected});

  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final Map<String, UnitStatus> status;

  /// Null fills the space given (a phone's sheet).
  final double? width;

  /// After a sentence is chosen (a phone's sheet closes).
  final VoidCallback? onSelected;

  @override
  State<SentencesColumn> createState() => _SentencesColumnState();
}

class _SentencesColumnState extends State<SentencesColumn> {
  final _current = GlobalKey();
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    // Near the current sentence first (rows are about 70 px), then exact.
    _scroll = ScrollController(initialScrollOffset: math.max(0, widget.state.sentence * 70.0 - 160));
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void didUpdateWidget(SentencesColumn old) {
    super.didUpdateWidget(old);
    if (old.state.sentence != widget.state.sentence) WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  void _reveal() {
    final c = _current.currentContext;
    if (c != null && mounted) Scrollable.ensureVisible(c, alignment: 0.3, duration: const Duration(milliseconds: 200));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final lesson = widget.lesson;
    return Container(
      width: widget.width,
      decoration: widget.width == null
          ? null
          : BoxDecoration(
              color: p.bgRaised,
              border: Border(right: BorderSide(color: p.lineSubtle)),
            ),
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(vertical: Space.x4, horizontal: Space.x3),
        itemCount: lesson.sentences.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(Space.x2, 0, Space.x2, Space.x3),
              child: Text(lesson.isConversation ? 'CONVERSATION' : 'SENTENCES', style: echo.text.overline.copyWith(color: p.textTertiary)),
            );
          }
          final si = i - 1;
          final s = lesson.sentences[si];
          final selected = si == widget.state.sentence;
          final speaker = lesson.speakerLabels.length > 1 ? lesson.speakerLabels[s.speakerId] : null;
          // An idiom lesson: each idiom's lines under its number and meaning.
          final note = s.note;
          final startsIdiom = note != null && (si == 0 || lesson.sentences[si - 1].note?.idiom != note.idiom);
          final item = Padding(
            key: selected ? _current : null,
            padding: const EdgeInsets.only(bottom: Space.x1),
            child: _Item(
              index: '${si + 1}',
              text: s.text,
              detail: speaker,
              // In a conversation, the other person's lines are heard, not practised.
              muted: lesson.isConversation && !s.mine && lesson.myLines.isNotEmpty,
              status: widget.status[s.id] ?? UnitStatus.fresh,
              selected: selected,
              onTap: () {
                widget.controller.selectSentence(si);
                widget.onSelected?.call();
              },
            ),
          );
          if (!startsIdiom) return item;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(Space.x2, si == 0 ? 0 : Space.x3, Space.x2, Space.x1),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'IDIOM ${note.idiom + 1}',
                        style: echo.text.overline.copyWith(color: p.reference),
                      ),
                      if (note.meaning != null && note.meaning!.isNotEmpty)
                        TextSpan(
                          text: '   ${note.meaning}',
                          style: echo.text.caption.copyWith(color: p.textTertiary),
                        ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              item,
            ],
          );
        },
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.index, required this.text, required this.status, required this.selected, required this.onTap, this.detail, this.muted = false});

  final String index;
  final String text;
  final String? detail;
  final bool muted;
  final UnitStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final (icon, color, label) = switch (status) {
      UnitStatus.fresh => (LucideIcons.circle, p.textTertiary, 'new'),
      UnitStatus.practiced => (LucideIcons.circleDot, p.learner, 'practiced'),
      UnitStatus.matchedWithHelp => (LucideIcons.circleCheck, p.reference, 'matched with help'),
      UnitStatus.recalled => (LucideIcons.badgeCheck, p.success, 'recalled independently'),
    };
    return Pressable(
      onPressed: onTap,
      isToggled: selected,
      semanticLabel: '$index $text, $label',
      builder: (context, s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: Space.x2),
        decoration: BoxDecoration(color: selected ? p.surface2 : (s.hovered ? p.surface1 : null), borderRadius: Radii.input),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Tooltip(
                message: label,
                child: Icon(icon, size: 14, color: color),
              ),
            ),
            const SizedBox(width: Space.x2),
            SizedBox(
              width: context.scaled(28),
              child: Text(index, style: echo.text.caption),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: echo.text.bodySecondary.copyWith(
                      color: selected ? p.textPrimary : (muted ? p.textTertiary : p.textSecondary),
                      fontWeight: selected ? FontWeight.w600 : null,
                      fontStyle: muted ? FontStyle.italic : null,
                    ),
                  ),
                  if (detail != null) Text(detail!, style: echo.text.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
