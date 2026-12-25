import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/clock.dart';
import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../data/groups/group_lesson.dart';
import '../../data/groups/sentence_groups.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../platform/lesson_player.dart';
import '../studio/studio_page.dart' show studioPath;
import '../studio/studio_store.dart' show latestTake;

/// Review: the learner's groups of saved sentences ("Sentences", "Idioms"…),
/// each practised in the Studio as one lesson, every day.
class ReviewPage extends ConsumerWidget {
  const ReviewPage({super.key});

  static const subtitle = 'Your saved sentences, in groups. Practise each group every day.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(sentenceGroupsProvider);
    final make = EchoButton(label: 'New group', icon: LucideIcons.folderPlus, variant: EchoButtonVariant.primary, onPressed: () => newGroup(context, ref));
    final list = groups.value;
    if (list == null || list.isEmpty) {
      return PageScaffold(
        title: 'Review',
        subtitle: subtitle,
        child: list == null
            ? const SizedBox.shrink()
            : EmptyState(
                icon: LucideIcons.heart,
                title: 'No saved sentences yet',
                message:
                    'Make a group, for example “Sentences” or “Idioms”. Then tap the heart beside any sentence '
                    'in the Studio to save it there, and practise the group here every day.',
                actions: [make],
              ),
      );
    }
    return PageScaffold(
      title: 'Review',
      subtitle: subtitle,
      actions: [make],
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final g in list)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x4),
              child: GroupCard(group: g),
            ),
          Text('Tap the heart beside a sentence in the Studio to save it into a group.', style: context.echo.text.caption),
        ],
      ),
    );
  }
}

Future<void> newGroup(BuildContext context, WidgetRef ref) async {
  final name = await showTextPrompt(context, title: 'New group', initial: '', action: 'Make group');
  if (name == null || name.trim().isEmpty) return;
  await createGroup(ref.read(databaseProvider), name);
}

/// "Practised today", or how long ago; null when never.
String? practisedLabel(DateTime? at, DateTime now) {
  if (at == null) return null;
  final a = at.toLocal(), n = now.toLocal();
  final days = DateTime(n.year, n.month, n.day).difference(DateTime(a.year, a.month, a.day)).inDays;
  return switch (days) {
    <= 0 => 'Practised today',
    1 => 'Practised yesterday',
    _ => 'Practised $days days ago',
  };
}

/// One group: its name, how many sentences, when it was last practised;
/// Practise opens it in the Studio. Its sentences unfold below.
class GroupCard extends ConsumerStatefulWidget {
  const GroupCard({super.key, required this.group});
  final GroupSummary group;

  @override
  ConsumerState<GroupCard> createState() => _GroupCardState();
}

class _GroupCardState extends ConsumerState<GroupCard> {
  bool _open = false;
  bool _busy = false;

  GroupSummary get g => widget.group;

  Future<void> _practise() async {
    setState(() => _busy = true);
    try {
      final made = await buildGroupLesson(ref.read(databaseProvider), ref.read(appPathsProvider), g.id, analyze: ref.read(groupFeatureAnalyzerProvider), now: ref.read(clockProvider)());
      if (!mounted) return;
      if (made.missing > 0) {
        EchoToast.show(
          context,
          made.missing == 1 ? "1 saved sentence couldn't be found: its lesson was changed or deleted." : "${made.missing} saved sentences couldn't be found: their lessons were changed or deleted.",
          icon: LucideIcons.info,
        );
      }
      context.go(studioPath(made.lessonId));
    } on GroupLessonError catch (e) {
      if (mounted) EchoToast.show(context, e.message, icon: LucideIcons.triangleAlert, tone: Tone.caution);
    } catch (e) {
      if (mounted) EchoToast.show(context, "This group couldn't be put together: $e", icon: LucideIcons.triangleAlert, tone: Tone.record);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename() async {
    final name = await showTextPrompt(context, title: 'Rename group', initial: g.name, action: 'Rename');
    if (name == null || name.trim().isEmpty) return;
    await renameGroup(ref.read(databaseProvider), g.id, name);
  }

  Future<void> _delete() async {
    final ok = await showConfirm(
      context,
      title: 'Delete “${g.name}”?',
      message: 'Its ${g.count == 1 ? 'saved sentence goes' : '${g.count} saved sentences go'} with it. The lessons they came from stay.',
      action: 'Delete group',
    );
    if (ok != true) return;
    await deleteGroup(ref.read(databaseProvider), ref.read(appPathsProvider), g.id);
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final practised = practisedLabel(g.practisedAt, ref.watch(clockProvider)());
    final today = practised == 'Practised today';
    final facts = Wrap(
      spacing: Space.x2,
      runSpacing: Space.x1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(g.count == 1 ? '1 sentence' : '${g.count} sentences', style: echo.text.caption.copyWith(color: p.textSecondary)),
        if (practised != null) Pill(practised, tone: today ? Tone.success : Tone.neutral, icon: today ? LucideIcons.check : null) else if (g.count > 0) const Pill('Not practised yet'),
      ],
    );
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EchoIconButton(icon: LucideIcons.pencil, tooltip: 'Rename group', onPressed: _rename),
        EchoIconButton(icon: LucideIcons.trash2, tooltip: 'Delete group', onPressed: _delete),
        const SizedBox(width: Space.x2),
        EchoButton(label: _busy ? 'Preparing…' : 'Practise', icon: LucideIcons.play, variant: EchoButtonVariant.primary, onPressed: _busy || g.count == 0 ? null : _practise),
      ],
    );
    return Panel(
      padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x4, Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Space.x4,
            runSpacing: Space.x3,
            children: [
              Pressable(
                onPressed: g.count == 0 ? null : () => setState(() => _open = !_open),
                semanticLabel: '${g.name}, ${_open ? 'hide' : 'show'} its sentences',
                builder: (context, s) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: p.referenceSoft, borderRadius: BorderRadius.circular(10)),
                      child: Icon(LucideIcons.heart, size: 18, color: p.reference),
                    ),
                    const SizedBox(width: Space.x3),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(g.name, style: echo.text.heading, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                              if (g.count > 0) ...[const SizedBox(width: Space.x1), Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 16, color: p.textTertiary)],
                            ],
                          ),
                          const SizedBox(height: 2),
                          facts,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              buttons,
            ],
          ),
          if (g.count == 0) ...[
            const SizedBox(height: Space.x3),
            Text('Empty: tap the heart beside a sentence in the Studio to save it here.', style: echo.text.caption.copyWith(color: p.textSecondary)),
          ],
          if (_open && g.count > 0) _Sentences(groupId: g.id),
        ],
      ),
    );
  }
}

class _Sentences extends ConsumerWidget {
  const _Sentences({required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final rows = ref.watch(groupSentencesProvider(groupId)).value ?? const [];
    return Padding(
      padding: const EdgeInsets.only(top: Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in rows)
            Container(
              padding: const EdgeInsets.fromLTRB(Space.x3, Space.x2, Space.x1, Space.x2),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.lineSubtle)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.text, style: echo.text.body),
                        Text(
                          s.lessonTitle,
                          style: echo.text.caption.copyWith(color: p.textTertiary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  PlayMyTake(sentenceKey: takeKey(s.lessonId, s.text)),
                  EchoIconButton(icon: LucideIcons.x, tooltip: 'Remove from group', onPressed: () => removeSaved(ref.read(databaseProvider), s.id)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The learner's newest recording of a sentence, wherever it was made.
final latestTakeProvider = StreamProvider.autoDispose.family<(String, int)?, String>((ref, key) => latestTake(ref.watch(databaseProvider), ref.watch(appPathsProvider), key));

/// Plays the learner's newest recording of sentence [sentenceKey]; stops it
/// when pressed again. Greyed out until the sentence has been recorded.
class PlayMyTake extends ConsumerStatefulWidget {
  const PlayMyTake({super.key, required this.sentenceKey});
  final String sentenceKey;

  @override
  ConsumerState<PlayMyTake> createState() => _PlayMyTakeState();
}

class _PlayMyTakeState extends ConsumerState<PlayMyTake> {
  Timer? _watch;
  bool _playing = false;

  @override
  void dispose() {
    _watch?.cancel();
    if (_playing) _player?.stop();
    super.dispose();
  }

  LessonPlayer? get _player => ref.read(lessonPlayerProvider);

  Future<void> _toggle((String, int) take) async {
    final player = _player;
    if (player == null) return;
    if (_playing) {
      player.stop();
      _done();
      return;
    }
    setState(() => _playing = true);
    try {
      await player.load(take.$1);
      if (!mounted || !_playing) return;
      player.play(0, take.$2);
      _watch = Timer.periodic(const Duration(milliseconds: 150), (_) {
        if (!player.isPlaying) _done();
      });
    } catch (e) {
      _done();
      if (mounted) EchoToast.show(context, "Your recording couldn't be played: $e", icon: LucideIcons.triangleAlert, tone: Tone.caution);
    }
  }

  void _done() {
    _watch?.cancel();
    _watch = null;
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final take = ref.watch(latestTakeProvider(widget.sentenceKey)).value;
    final p = context.echo.palette;
    return EchoIconButton(
      icon: _playing ? LucideIcons.square : LucideIcons.mic,
      tooltip: take == null ? 'Not recorded yet' : (_playing ? 'Stop' : 'Play my recording'),
      color: take == null ? null : p.learner,
      selected: _playing,
      onPressed: take == null || _player == null ? null : () => _toggle(take),
    );
  }
}
