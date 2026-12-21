import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'studio_controller.dart';

/// Always-visible playback and recording controls (plan §3.6).
class TransportBar extends StatelessWidget {
  const TransportBar({
    super.key,
    required this.state,
    required this.controller,
    required this.hasTake,
    required this.level,
    required this.favorite,
    required this.onFavorite,
  });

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
    Widget divider() => Container(
      width: 1,
      height: 24,
      color: p.lineSubtle,
      margin: const EdgeInsets.symmetric(horizontal: Space.x3),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
      decoration: BoxDecoration(
        color: p.bgRaised,
        border: Border(top: BorderSide(color: p.lineSubtle)),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: Space.x2,
        children: [
          EchoIconButton(
            icon: state.playing ? LucideIcons.square : LucideIcons.play,
            tooltip: state.playing ? 'Stop (Space)' : 'Play (Space)',
            onPressed: state.busy && !state.playing ? null : controller.togglePlay,
          ),
          const SizedBox(width: Space.x2),
          SegmentedControl<PlaySource>(
            segments: PlaySource.values,
            value: hasTake ? state.source : PlaySource.original,
            labelBuilder: (s) => switch (s) {
              PlaySource.original => 'Original',
              PlaySource.mine => 'Mine',
              PlaySource.both => 'Both',
            },
            onChanged: hasTake ? controller.setSource : null,
          ),
          divider(),
          Tooltip(
            message: 'Repeat count (1–5 keys)',
            child: SegmentedControl<int>(
              segments: repeatChoices,
              value: state.repeats,
              labelBuilder: (n) => n == 0 ? 'Loop' : '×$n',
              onChanged: controller.setRepeats,
            ),
          ),
          divider(),
          EchoIconButton(icon: LucideIcons.minus, tooltip: 'Slower ([)', onPressed: () => controller.stepSpeed(-1)),
          SizedBox(
            width: context.scaled(52),
            child: Text('${state.speed.toStringAsFixed(2)}×', textAlign: TextAlign.center, style: echo.text.mono),
          ),
          EchoIconButton(icon: LucideIcons.plus, tooltip: 'Faster (])', onPressed: () => controller.stepSpeed(1)),
          divider(),
          Text('Gap', style: echo.text.caption),
          const SizedBox(width: Space.x2),
          EchoSelect<int>(
            semanticLabel: 'Gap between repeats',
            width: context.scaled(92),
            value: state.gapMs,
            options: [
              for (final ms in const [0, 300, 600, 1000, 1500, 2000]) SelectOption(ms, '${(ms / 1000).toStringAsFixed(1)} s'),
            ],
            onChanged: controller.setGapMs,
          ),
          divider(),
          EchoButton(
            label: recording ? 'Stop' : 'Record',
            icon: recording ? LucideIcons.square : LucideIcons.mic,
            variant: EchoButtonVariant.record,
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
          const SizedBox(width: Space.x2),
          EchoIconButton(
            icon: LucideIcons.undo2,
            tooltip: 'Undo last take (Ctrl Z)',
            onPressed: hasTake && !state.busy ? controller.undoTake : null,
          ),
          divider(),
          EchoIconButton(
            icon: LucideIcons.star,
            tooltip: favorite ? 'Remove from favorites' : 'Add to favorites',
            selected: favorite,
            color: favorite ? p.caution : null,
            onPressed: onFavorite,
          ),
          EchoIconButton(
            icon: state.hintsHidden ? LucideIcons.eyeOff : LucideIcons.eye,
            tooltip: state.hintsHidden ? 'Show hints (H)' : 'Hide hints (H)',
            selected: state.hintsHidden,
            onPressed: controller.toggleHints,
          ),
        ],
      ),
    );
  }
}
