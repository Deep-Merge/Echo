import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/database_provider.dart';
import '../../data/groups/sentence_groups.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'studio_data.dart';

/// The heart beside a sentence: filled when it is saved in a group. Opens
/// the groups to save it in (or take it out of). Not shown in a group's own
/// practice, whose sentences are already saved.
class SaveSentenceButton extends ConsumerWidget {
  const SaveSentenceButton({super.key, required this.lesson, required this.sentence, this.size = 36, this.iconSize = 18});
  final StudioLesson lesson;
  final int sentence;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (lesson.group) return const SizedBox.shrink();
    final s = lesson.sentences[sentence];
    final saves = ref.watch(lessonSavesProvider(lesson.lessonId)).value ?? const [];
    final saved = groupsHolding(saves, s.id, s.text).isNotEmpty;
    final p = context.echo.palette;
    return EchoIconButton(
      icon: LucideIcons.heart,
      tooltip: saved ? 'Saved: change its groups' : 'Save this sentence to a group',
      selected: saved,
      color: saved ? p.record : null,
      size: size,
      iconSize: iconSize,
      onPressed: () => showSaveSentence(context, lesson: lesson, sentence: sentence),
    );
  }
}

Future<void> showSaveSentence(BuildContext context, {required StudioLesson lesson, required int sentence}) => showEchoSheet<void>(
  context,
  title: 'Save sentence',
  builder: (_) => SaveSentenceSheet(lesson: lesson, sentence: sentence),
);

/// Which groups hold this sentence: tap one to put it in or take it out;
/// make a group by naming it.
class SaveSentenceSheet extends ConsumerStatefulWidget {
  const SaveSentenceSheet({super.key, required this.lesson, required this.sentence});
  final StudioLesson lesson;
  final int sentence;

  @override
  ConsumerState<SaveSentenceSheet> createState() => _SaveSentenceSheetState();
}

class _SaveSentenceSheetState extends ConsumerState<SaveSentenceSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  StudioSentence get _s => widget.lesson.sentences[widget.sentence];

  Future<void> _toggle(String groupId, bool saved) async {
    final db = ref.read(databaseProvider);
    if (saved) {
      await unsaveSentence(db, groupId: groupId, lessonId: widget.lesson.lessonId, segmentId: _s.id, text: _s.text);
    } else {
      await saveSentence(db, groupId: groupId, lessonId: widget.lesson.lessonId, segmentId: _s.id, text: _s.text);
    }
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final db = ref.read(databaseProvider);
    final groups = ref.read(sentenceGroupsProvider).value ?? const [];
    final same = groups.where((g) => g.name.toLowerCase() == name.toLowerCase()).firstOrNull;
    final id = same?.id ?? await createGroup(db, name);
    await saveSentence(db, groupId: id, lessonId: widget.lesson.lessonId, segmentId: _s.id, text: _s.text);
    _name.clear();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final groups = ref.watch(sentenceGroupsProvider).value;
    final saves = ref.watch(lessonSavesProvider(widget.lesson.lessonId)).value ?? const [];
    final holding = groupsHolding(saves, _s.id, _s.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('“${_s.text}”', style: echo.text.body.copyWith(color: p.textSecondary)),
        const SizedBox(height: Space.x4),
        if (groups != null && groups.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: Text('Make a group first, for example “Sentences” or “Idioms”. Practise each group every day from Review.', style: echo.text.caption.copyWith(color: p.textSecondary)),
          ),
        for (final g in groups ?? const <GroupSummary>[]) _GroupRow(group: g, saved: holding.contains(g.id), onTap: () => _toggle(g.id, holding.contains(g.id))),
        const SizedBox(height: Space.x2),
        Row(
          children: [
            Expanded(
              child: EchoTextField(controller: _name, hint: 'New group, e.g. Idioms', onSubmitted: (_) => _create()),
            ),
            const SizedBox(width: Space.x2),
            EchoButton(label: 'Make group', icon: LucideIcons.plus, onPressed: _create),
          ],
        ),
      ],
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.group, required this.saved, required this.onTap});
  final GroupSummary group;
  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onTap,
      semanticLabel: '${group.name}, ${group.count} saved',
      isToggled: saved,
      builder: (context, s) => Container(
        margin: const EdgeInsets.only(bottom: Space.x2),
        padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
        decoration: BoxDecoration(color: saved ? p.referenceSoft : (s.hovered ? p.surface3 : p.surface2), borderRadius: Radii.card),
        child: Row(
          children: [
            Icon(saved ? LucideIcons.heart : LucideIcons.folder, size: 18, color: saved ? p.record : p.textTertiary),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Text(group.name, style: echo.text.label.copyWith(color: saved ? p.reference : p.textPrimary)),
            ),
            Text('${group.count}', style: echo.text.caption.copyWith(color: p.textTertiary)),
            const SizedBox(width: Space.x3),
            Icon(saved ? LucideIcons.check : LucideIcons.plus, size: 16, color: saved ? p.reference : p.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// In a group's practice: which lesson this sentence came from, and the
/// idioms it uses with their meanings.
class SavedHeading extends StatelessWidget {
  const SavedHeading({super.key, required this.lesson, required this.sentence, this.compact = false});
  final StudioLesson lesson;
  final int sentence;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final note = lesson.sentences[sentence].saved;
    if (note == null) return const SizedBox.shrink();
    final echo = context.echo;
    final p = echo.palette;
    final eyebrow = echo.text.caption.copyWith(color: p.textTertiary, letterSpacing: 0.9, fontWeight: FontWeight.w600, fontSize: 11);
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? Space.x2 : Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('FROM ${note.lessonTitle.toUpperCase()}', style: eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
          for (final (phrase, meaning) in note.idioms) ...[
            SizedBox(height: compact ? 2 : Space.x1),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: phrase,
                    style: (compact ? echo.text.label.copyWith(fontSize: 15) : echo.text.heading).copyWith(color: p.reference),
                  ),
                  if (meaning.isNotEmpty)
                    TextSpan(
                      text: '   $meaning',
                      style: (compact ? echo.text.caption.copyWith(fontSize: 13) : echo.text.body).copyWith(color: p.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
