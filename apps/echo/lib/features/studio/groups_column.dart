import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'studio_controller.dart';
import 'studio_data.dart';

const groupsColumnWidth = 264.0;

/// Sentences and their thought groups, with practice status.
class GroupsColumn extends StatelessWidget {
  const GroupsColumn({super.key, required this.lesson, required this.state, required this.controller, required this.status});

  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final Map<String, UnitStatus> status;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Container(
      width: groupsColumnWidth,
      decoration: BoxDecoration(color: p.bgRaised, border: Border(right: BorderSide(color: p.lineSubtle))),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: Space.x4, horizontal: Space.x3),
        itemCount: lesson.sentences.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(Space.x2, 0, Space.x2, Space.x3),
              child: Text('GROUPS', style: echo.text.overline.copyWith(color: p.textTertiary)),
            );
          }
          final si = i - 1;
          final s = lesson.sentences[si];
          final selected = si == state.sentence;
          final speaker = lesson.speakerLabels.length > 1 ? lesson.speakerLabels[s.speakerId] : null;
          return Padding(
            padding: const EdgeInsets.only(bottom: Space.x1),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _Item(
                index: '${si + 1}',
                text: s.text,
                detail: speaker,
                status: status[s.id] ?? UnitStatus.fresh,
                selected: selected && state.group == null,
                strong: selected,
                onTap: () => controller.selectSentence(si),
              ),
              if (selected && s.groups.length > 1)
                for (var g = 0; g < s.groups.length; g++)
                  Padding(
                    padding: const EdgeInsets.only(left: Space.x5),
                    child: _Item(
                      index: '${si + 1}.${g + 1}',
                      text: s.words.sublist(s.groups[g].first, s.groups[g].end).map((w) => w.text).join(' '),
                      status: status[s.groups[g].id] ?? UnitStatus.fresh,
                      selected: state.group == g,
                      strong: false,
                      onTap: () => controller.selectGroup(g),
                    ),
                  ),
            ]),
          );
        },
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.index,
    required this.text,
    required this.status,
    required this.selected,
    required this.strong,
    required this.onTap,
    this.detail,
  });

  final String index;
  final String text;
  final String? detail;
  final UnitStatus status;
  final bool selected;
  final bool strong;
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
        decoration: BoxDecoration(
          color: selected ? p.surface2 : (s.hovered ? p.surface1 : null),
          borderRadius: Radii.input,
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Tooltip(message: label, child: Icon(icon, size: 14, color: color)),
          ),
          const SizedBox(width: Space.x2),
          SizedBox(width: context.scaled(28), child: Text(index, style: echo.text.caption)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: (strong ? echo.text.label : echo.text.bodySecondary).copyWith(color: selected || strong ? p.textPrimary : p.textSecondary)),
              if (detail != null) Text(detail!, style: echo.text.caption),
            ]),
          ),
        ]),
      ),
    );
  }
}
