import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/clock.dart';
import '../../data/jobs/job_runner.dart';
import '../../platform/worker/worker_client.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'lesson_cover.dart';
import 'library_data.dart';

/// Library card: cover, title, facts, and the import's state.
class LessonCard extends ConsumerWidget {
  const LessonCard({
    super.key,
    required this.lesson,
    this.job,
    this.onOpen,
    this.onPractice,
    this.onEdit,
    this.onRetry,
    this.onCancel,
    this.onRename,
    this.onDelete,
    this.onEditIdioms,
  });

  static const coverHeight = 140.0;

  /// Grid cell height that fits every card state.
  static const height = 272.0;

  final LessonSummary lesson;

  /// Live progress from the job runner, when this lesson is being prepared.
  final JobView? job;
  final VoidCallback? onOpen;

  /// Straight to the Studio, even with words still to check.
  final VoidCallback? onPractice;
  final VoidCallback? onEdit;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;
  final VoidCallback? onRename;

  /// An idiom or conversation lesson: change its script and voice it again.
  final VoidCallback? onEditIdioms;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contour = lesson.featuresPath == null
        ? null
        : ref.watch(coverContourProvider(lesson.featuresPath!)).value;
    final menu = _menu(context);
    final now = ref.watch(clockProvider)();
    Widget card(PressState s) => _card(context, s, contour, menu, now);
    return Semantics(
      container: true,
      label: '${lesson.title}. ${_statusText()}',
      // A card still preparing or failed isn't a button, but stays fully
      // legible (a disabled Pressable would dim it).
      child: lesson.openable
          ? Pressable(
              onPressed: onOpen,
              borderRadius: Radii.card,
              pressScale: 0.99,
              builder: (context, s) => card(s),
            )
          : card(
              const PressState(
                hovered: false,
                pressed: false,
                focused: false,
                enabled: true,
              ),
            ),
    );
  }

  Widget _card(
    BuildContext context,
    PressState s,
    Float32List? contour,
    Widget menu,
    DateTime now,
  ) {
    final echo = context.echo;
    final p = echo.palette;
    return AnimatedContainer(
      duration: echo.motion(Motion.fast),
      decoration: BoxDecoration(
        color: s.hovered && lesson.openable ? p.surface2 : p.surface1,
        borderRadius: Radii.card,
        border: Border.all(
          color: s.focused ? p.focusRing : p.lineSubtle,
          width: s.focused ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: LessonCard.coverHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                LessonCover(seed: lesson.id, contour: contour),
                Positioned(
                  top: Space.x2,
                  left: Space.x2,
                  child: _badge(context),
                ),
                Positioned(top: Space.x1, right: Space.x1, child: menu),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.x4,
                Space.x3,
                Space.x4,
                Space.x3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    LessonKindIcon(lesson: lesson),
                    const SizedBox(width: Space.x2),
                    Expanded(
                      child: Text(
                        lesson.title,
                        style: echo.text.heading,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]),
                  const SizedBox(height: Space.x1),
                  Row(children: [
                    Expanded(
                      child: Text(
                        _facts(),
                        style: echo.text.caption.copyWith(color: p.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Space.x2),
                    Tooltip(
                      message: 'Created ${longDate(lesson.createdAt.toLocal())}',
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(LucideIcons.calendar, size: 12, color: p.textTertiary),
                        const SizedBox(width: 4),
                        Text(
                          shortDate(lesson.createdAt.toLocal(), now),
                          style: echo.text.caption.copyWith(color: p.textTertiary),
                        ),
                      ]),
                    ),
                  ]),
                  if (lesson.openable && lesson.sentences > 0) ...[
                    const SizedBox(height: Space.x3),
                    PracticeProgress(lesson: lesson),
                  ],
                  if (lesson.preparing) ...[
                    const SizedBox(height: Space.x3),
                    _Progress(
                      job: job,
                      fallback: lesson.jobProgress ?? 0,
                      onCancel: onCancel,
                    ),
                  ],
                  if (lesson.failed) ...[
                    const SizedBox(height: Space.x3),
                    _Failure(
                      error: job?.error ?? lesson.jobError,
                      onRetry: onRetry,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(BuildContext context) => switch (lesson.status) {
    'needs_review' => const Pill(
      'Check transcript',
      tone: Tone.caution,
      icon: LucideIcons.textSearch,
    ),
    'failed' => const Pill(
      'Import failed',
      tone: Tone.record,
      icon: LucideIcons.circleAlert,
    ),
    'preparing' => const Pill('Preparing', tone: Tone.reference, dot: true),
    _ => const SizedBox.shrink(),
  };

  Widget _menu(BuildContext context) {
    final p = context.echo.palette;
    final items = <(String, IconData, VoidCallback?)>[
      if (lesson.openable) ('Practice', LucideIcons.mic, onPractice),
      if (lesson.openable && onEditIdioms != null)
        lesson.conversation ? ('Edit conversation', LucideIcons.messagesSquare, onEditIdioms) : ('Edit idioms', LucideIcons.quote, onEditIdioms),
      if (lesson.openable) ('Open editor', LucideIcons.squarePen, onEdit),
      if (lesson.preparing) ('Cancel import', LucideIcons.circleX, onCancel),
      if (lesson.failed) ('Try again', LucideIcons.rotateCw, onRetry),
      ('Rename', LucideIcons.pencilLine, onRename),
      ('Delete', LucideIcons.trash2, onDelete),
    ];
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.surface2),
        side: WidgetStatePropertyAll(BorderSide(color: p.lineStrong)),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: Radii.input),
        ),
      ),
      menuChildren: [
        for (final (label, icon, action) in items)
          MenuItemButton(
            leadingIcon: Icon(icon, size: 16, color: p.textSecondary),
            onPressed: action,
            child: Text(label, style: context.echo.text.body),
          ),
      ],
      builder: (context, controller, _) => EchoIconButton(
        icon: LucideIcons.ellipsis,
        tooltip: 'More',
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }

  String _facts() {
    final parts = <String>[];
    final d = lesson.durationUs;
    if (d != null && d > 0) {
      final s = (d / 1e6).round();
      parts.add(s >= 60 ? '${s ~/ 60} min ${s % 60} s' : '$s s');
    }
    if (lesson.speakers > 1) parts.add('${lesson.speakers} speakers');
    parts.add(switch (lesson.sourceType) {
      'video' => 'Video',
      'script' when lesson.conversation => 'Conversation · Synthetic voices',
      'script' => 'Idioms · Synthetic voice',
      'microphone' => 'Recording',
      _ => 'Audio',
    });
    return parts.join(' · ');
  }

  String _statusText() => switch (lesson.status) {
    'preparing' => 'Preparing: ${job?.label ?? 'waiting'}',
    'needs_review' => 'Some words need checking. ${PracticeProgress.text(lesson)}',
    'failed' => 'Import failed',
    _ => 'Ready. ${PracticeProgress.text(lesson)}',
  };
}

/// How far through a lesson the learner is: sentences practised (and, of
/// those, matched) out of all, as a line and a two-tone bar.
class PracticeProgress extends StatelessWidget {
  const PracticeProgress({super.key, required this.lesson});
  final LessonSummary lesson;

  static String text(LessonSummary l) {
    if (l.practised == 0) return '${l.sentences} ${l.sentences == 1 ? 'sentence' : 'sentences'} · not started';
    final done = l.practised >= l.sentences ? 'All ${l.sentences} practised' : '${l.practised} of ${l.sentences} practised';
    return l.matched > 0 ? '$done · ${l.matched} matched' : done;
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final n = lesson.sentences;
    final practised = (lesson.practised / n).clamp(0.0, 1.0);
    final matched = (lesson.matched / n).clamp(0.0, practised);
    // A few sentences of a long lesson would be a sliver: show at least a dot.
    double w(double maxWidth, double f, int count) => count == 0 ? 0 : (maxWidth * f).clamp(6.0, maxWidth);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text(lesson),
          style: echo.text.caption.copyWith(color: p.textSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: Space.x2),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: Radii.pill,
            child: SizedBox(
              height: 4,
              child: LayoutBuilder(
                builder: (context, c) => Stack(children: [
                  Positioned.fill(child: ColoredBox(color: p.surface3)),
                  Positioned(left: 0, top: 0, bottom: 0, width: w(c.maxWidth, practised, lesson.practised), child: ColoredBox(color: p.learner)),
                  Positioned(left: 0, top: 0, bottom: 0, width: w(c.maxWidth, matched, lesson.matched), child: ColoredBox(color: p.reference)),
                ]),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.job, required this.fallback, this.onCancel});
  final JobView? job;
  final double fallback;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final value = (job?.progress ?? fallback).clamp(0.0, 1.0);
    final label = job == null ? 'Waiting to resume' : job!.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: echo.text.caption.copyWith(color: p.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: echo.text.mono.copyWith(
                color: p.textTertiary,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.x2),
        Semantics(
          value: '${(value * 100).round()} percent',
          child: ClipRRect(
            borderRadius: Radii.pill,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: value),
              duration: echo.motion(Motion.medium),
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 4,
                backgroundColor: p.surface3,
                valueColor: AlwaysStoppedAnimation(p.reference),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.error, this.onRetry});
  final WorkerException? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final message = error?.message ?? 'Something went wrong.';
    final hint = error?.hint;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Tooltip(
            message: hint == null ? message : '$message\n$hint',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: echo.text.caption.copyWith(color: p.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (hint != null)
                  Text(
                    hint,
                    style: echo.text.caption.copyWith(color: p.textTertiary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.x2),
        EchoButton(
          label: 'Try again',
          icon: LucideIcons.rotateCw,
          size: EchoButtonSize.small,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

/// What kind of lesson it is, at a glance: a conversation, idioms, or a
/// recording (audio, video, the microphone).
({IconData icon, String label}) lessonKind(LessonSummary l) => switch (l.sourceType) {
      'script' when l.conversation => (icon: LucideIcons.messagesSquare, label: 'Conversation'),
      'script' => (icon: LucideIcons.quote, label: 'Idioms'),
      'video' => (icon: LucideIcons.clapperboard, label: 'Video'),
      'microphone' => (icon: LucideIcons.mic, label: 'Recording'),
      _ => (icon: LucideIcons.audioLines, label: 'Audio'),
    };

/// The lesson's kind as a small tinted icon beside its title.
class LessonKindIcon extends StatelessWidget {
  const LessonKindIcon({super.key, required this.lesson});
  final LessonSummary lesson;

  @override
  Widget build(BuildContext context) {
    final p = context.echo.palette;
    final kind = lessonKind(lesson);
    final script = lesson.sourceType == 'script';
    return Tooltip(
      message: kind.label,
      child: Semantics(
        label: kind.label,
        child: Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: script ? p.referenceSoft : p.surface3,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(kind.icon, size: 15, color: script ? p.reference : p.textSecondary),
        ),
      ),
    );
  }
}
