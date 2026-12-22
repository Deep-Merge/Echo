import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'studio_controller.dart';

/// Always-visible playback and recording controls (plan §3.6).
class TransportBar extends StatelessWidget {
  const TransportBar({super.key, required this.state, required this.controller, required this.hasTake, required this.level, required this.favorite, required this.onFavorite});

  final StudioState state;
  final StudioController controller;
  final bool hasTake;

  /// Input peak while recording, 0–1.
  final ValueNotifier<double> level;
  final bool favorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final recording = state.phase == Phase.capture;

    final settings = [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EchoIconButton(icon: LucideIcons.minus, tooltip: 'Slower ([)', onPressed: () => controller.stepSpeed(-1)),
          SizedBox(
            width: context.scaled(52),
            child: Text('${state.speed.toStringAsFixed(2)}×', textAlign: TextAlign.center, style: echo.text.mono),
          ),
          EchoIconButton(icon: LucideIcons.plus, tooltip: 'Faster (])', onPressed: () => controller.stepSpeed(1)),
        ],
      ),
      TimingButton(state: state, controller: controller),
    ];

    final repeats = state.repeats;
    final lessonPlaying = state.playing && state.source == PlaySource.lesson;
    final playLesson = EchoButton(
      label: lessonPlaying ? 'Stop lesson' : 'Play lesson',
      icon: lessonPlaying ? LucideIcons.square : LucideIcons.listRestart,
      variant: lessonPlaying ? EchoButtonVariant.primary : EchoButtonVariant.secondary,
      shortcut: 'P',
      tooltip: lessonPlaying ? 'Stop playing the lesson' : 'Play every sentence of the lesson in turn, over and over until you stop it',
      onPressed: state.busy && !lessonPlaying ? null : controller.togglePlayLesson,
    );
    final center = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EchoButton(
          label: repeats == 0 ? 'Repeating' : (repeats > 1 ? 'Repeat ×$repeats' : 'Repeat'),
          icon: LucideIcons.repeat,
          variant: repeats == 0 ? EchoButtonVariant.primary : EchoButtonVariant.secondary,
          tooltip: repeats == 0 ? 'Play the sentence once (keys 1–5 set a count)' : 'Play the sentence over and over until you stop it',
          onPressed: controller.toggleRepeat,
        ),
        const SizedBox(width: Space.x3),
        PlayPair(state: state, controller: controller, hasTake: hasTake),
        const SizedBox(width: Space.x3),
        EchoButton(
          label: recording ? 'Stop' : 'Record',
          icon: recording ? LucideIcons.square : LucideIcons.mic,
          variant: EchoButtonVariant.record,
          size: EchoButtonSize.large,
          shortcut: 'R',
          onPressed: state.phase == Phase.checking || state.mode == PracticeMode.listen && !recording ? null : controller.record,
        ),
        if (recording) ...[
          const SizedBox(width: Space.x3),
          SizedBox(
            width: 72,
            child: ValueListenableBuilder<double>(
              valueListenable: level,
              builder: (_, v, _) => LevelMeter(level: v, tone: Tone.record),
            ),
          ),
        ],
        if (controller.playScope().narrowed) ...[const SizedBox(width: Space.x3), PlayScope(state: state, controller: controller)],
      ],
    );

    final trailing = [
      EchoIconButton(icon: LucideIcons.undo2, tooltip: 'Undo last take (Ctrl Z)', onPressed: hasTake && !state.busy ? controller.undoTake : null),
      EchoIconButton(icon: LucideIcons.star, tooltip: favorite ? 'Remove from favorites' : 'Add to favorites', selected: favorite, color: favorite ? p.caution : null, onPressed: onFavorite),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x5, vertical: Space.x3),
      decoration: BoxDecoration(
        color: p.bgRaised,
        border: Border(top: BorderSide(color: p.lineSubtle)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          // Wide: settings | play and record, centred | undo and favorite.
          if (box.maxWidth >= context.scaled(1180)) {
            return Row(
              children: [
                Expanded(
                  child: Wrap(spacing: Space.x3, runSpacing: Space.x2, crossAxisAlignment: WrapCrossAlignment.center, children: settings),
                ),
                playLesson,
                const SizedBox(width: Space.x3),
                center,
                Expanded(
                  child: Row(mainAxisAlignment: MainAxisAlignment.end, children: trailing),
                ),
              ],
            );
          }
          return Wrap(spacing: Space.x3, runSpacing: Space.x2, crossAxisAlignment: WrapCrossAlignment.center, children: [playLesson, center, ...settings, ...trailing]);
        },
      ),
    );
  }
}

String _seconds(int ms) => '${(ms / 1000).toStringAsFixed(ms % 1000 == 0 ? 0 : 1)} s';

/// Gap between repeats and the countdown before recording, in one menu.
class TimingButton extends StatelessWidget {
  const TimingButton({super.key, required this.state, required this.controller});
  final StudioState state;
  final StudioController controller;

  static const gapChoices = [0, 300, 600, 1000, 1500, 2000];

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.x3, Space.x2, Space.x3, Space.x1),
      child: Text(text, style: echo.text.caption.copyWith(color: p.textTertiary)),
    );
    final countdown = state.countdownMs == 0 ? 'no countdown' : '${_seconds(state.countdownMs)} countdown';
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.surface2),
        side: WidgetStatePropertyAll(BorderSide(color: p.lineStrong)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: Radii.input)),
      ),
      menuChildren: [
        heading('Countdown before recording'),
        for (final ms in countdownChoices)
          RadioMenuButton<int>(
            value: ms,
            groupValue: state.countdownMs,
            onChanged: (v) => controller.setCountdownMs(v ?? ms),
            child: Text(ms == 0 ? 'Off: record at once' : _seconds(ms), style: echo.text.body),
          ),
        const Divider(height: 1),
        heading('Gap between repeats and sentences'),
        for (final ms in gapChoices)
          RadioMenuButton<int>(
            value: ms,
            groupValue: state.gapMs,
            onChanged: (v) => controller.setGapMs(v ?? ms),
            child: Text(ms == 0 ? 'None' : _seconds(ms), style: echo.text.body),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: 'Timing: ${_seconds(state.gapMs)} gap, $countdown',
        child: EchoButton(
          label: state.countdownMs == 0 ? 'Timing · no count' : 'Timing · ${_seconds(state.countdownMs)}',
          icon: LucideIcons.timer,
          variant: EchoButtonVariant.ghost,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    );
  }
}

/// What Play plays: the whole sentence, one group, or a loop. When it is
/// narrowed, ✕ goes back to the whole sentence.
class PlayScope extends StatelessWidget {
  const PlayScope({super.key, required this.state, required this.controller});
  final StudioState state;
  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final scope = controller.playScope();
    final icon = state.loop != null ? LucideIcons.repeat : (scope.narrowed ? LucideIcons.squareDashed : LucideIcons.textAlignStart);
    final color = state.loop != null ? p.caution : p.textSecondary;
    final label = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: context.scaled(190)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: Space.x2),
          Flexible(
            child: Text(
              scope.label,
              overflow: TextOverflow.ellipsis,
              style: echo.text.caption.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
    if (!scope.narrowed) {
      return Semantics(label: 'Play plays: ${scope.label}', child: label);
    }
    return Pressable(
      onPressed: state.busy ? null : controller.playWholeSentence,
      tooltip: 'Play the whole sentence again (Esc clears a loop)',
      semanticLabel: 'Play plays: ${scope.label}. Back to the whole sentence',
      borderRadius: Radii.input,
      builder: (context, s) => AnimatedContainer(
        duration: echo.motion(Motion.fast),
        padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
        decoration: BoxDecoration(
          color: s.hovered ? p.surface3 : p.surface2,
          borderRadius: Radii.input,
          border: Border.all(color: state.loop != null ? p.caution.withValues(alpha: 0.5) : p.lineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            label,
            const SizedBox(width: Space.x2),
            Icon(LucideIcons.x, size: 14, color: p.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Two play buttons side by side: the original, and my take. With a loop
/// set, both play just those words (mine: the same words in my take).
class PlayPair extends StatelessWidget {
  const PlayPair({super.key, required this.state, required this.controller, required this.hasTake});
  final StudioState state;
  final StudioController controller;
  final bool hasTake;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final scope = controller.playScope();
    final what = scope.narrowed ? scope.label : 'the sentence';
    Widget half(PlaySource from, String label, Color accent, {required bool enabled, required String tooltip, required BorderRadius radius}) {
      final active = state.playing && state.source == from;
      return Pressable(
        onPressed: enabled && (!state.busy || active) ? () => controller.togglePlay(from) : null,
        tooltip: active ? 'Stop' : tooltip,
        semanticLabel: active ? 'Stop' : 'Play $label',
        borderRadius: radius,
        pressScale: 0.97,
        builder: (context, s) => AnimatedContainer(
          duration: echo.motion(Motion.fast),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: Space.x4),
          decoration: BoxDecoration(borderRadius: radius, color: active ? accent.withValues(alpha: 0.16) : (s.hovered ? p.surface3 : null)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(shape: BoxShape.circle, color: s.enabled ? accent : p.surface3),
                child: Icon(active ? LucideIcons.square : LucideIcons.play, size: 14, color: s.enabled ? p.bgBase : p.textTertiary),
              ),
              const SizedBox(width: Space.x2),
              Text(active ? 'Stop' : label, style: echo.text.label.copyWith(color: s.enabled ? p.textPrimary : p.textTertiary)),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: p.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.lineStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          half(
            PlaySource.original,
            'Original',
            p.reference,
            enabled: true,
            tooltip: 'Play the original: $what (Space)',
            radius: const BorderRadius.horizontal(left: Radius.circular(999)),
          ),
          Container(width: 1, height: 28, color: p.lineStrong),
          half(
            PlaySource.mine,
            'Mine',
            p.learner,
            enabled: hasTake,
            tooltip: hasTake ? 'Play my take: $what (Shift Space) · A plays one after the other' : 'Record a take first',
            radius: BorderRadius.zero,
          ),
          Container(width: 1, height: 28, color: p.lineStrong),
          half(
            PlaySource.together,
            'Together',
            Color.lerp(p.reference, p.learner, 0.5)!,
            enabled: hasTake,
            tooltip: hasTake ? 'Play the original and my take at the same time (T)' : 'Record a take to hear it with the original',
            radius: const BorderRadius.horizontal(right: Radius.circular(999)),
          ),
        ],
      ),
    );
  }
}
