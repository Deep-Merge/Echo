import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';

enum Tone { neutral, reference, learner, success, caution, record }

extension ToneColors on Tone {
  (Color fg, Color bg) colors(BuildContext context) {
    final p = context.echo.palette;
    Color soft(Color c) => c.withValues(alpha: p.isDark ? 0.16 : 0.12);
    return switch (this) {
      Tone.neutral => (p.textSecondary, p.surface2),
      Tone.reference => (p.reference, p.referenceSoft),
      Tone.learner => (p.learner, p.learnerSoft),
      Tone.success => (p.success, soft(p.success)),
      Tone.caution => (p.caution, soft(p.caution)),
      Tone.record => (p.record, soft(p.record)),
    };
  }
}

/// Small rounded label for status and tags. Always text, never color alone.
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    this.tone = Tone.neutral,
    this.icon,
    this.dot = false,
  });

  final String label;
  final Tone tone;
  final IconData? icon;

  /// Leading status dot.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final (fg, bg) = tone.colors(context);
    return Container(
      height: context.scaled(22),
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.pill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[StatusDot(color: fg, size: 6), const SizedBox(width: 6)],
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          // A long label ends in "…" when the pill has to fit a column.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: echo.text.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A status dot. With [pulse] it breathes softly (used for live recording);
/// reduce-motion turns the pulse into a steady dot.
class StatusDot extends StatefulWidget {
  const StatusDot({
    super.key,
    required this.color,
    this.size = 8,
    this.pulse = false,
  });

  final Color color;
  final double size;
  final bool pulse;

  @override
  State<StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<StatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(StatusDot old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate = widget.pulse && !context.echo.reduceMotion;
    if (animate && !_c.isAnimating) _c.repeat();
    if (!animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.2,
      height: s * 2.2,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.isAnimating ? _c.value : 0.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (_c.isAnimating)
                Container(
                  width: s * (1 + 1.2 * t),
                  height: s * (1 + 1.2 * t),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: 0.35 * (1 - t)),
                  ),
                ),
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Keyboard shortcut hint.
class Keycap extends StatelessWidget {
  const Keycap(this.keyLabel, {super.key, this.onAccent = false});

  final String keyLabel;
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final fg = onAccent ? p.onAccent.withValues(alpha: 0.75) : p.textSecondary;
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      height: context.scaled(18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        border: Border.all(
          color: onAccent ? p.onAccent.withValues(alpha: 0.3) : p.lineStrong,
        ),
      ),
      child: Text(
        keyLabel,
        style: echo.text.mono.copyWith(fontSize: 10.5, color: fg, height: 1),
      ),
    );
  }
}

/// Horizontal input-level meter with a clipping zone.
class LevelMeter extends StatelessWidget {
  const LevelMeter({
    super.key,
    required this.level,
    this.tone = Tone.learner,
    this.height = 6,
  });

  /// 0..1 linear peak.
  final double level;
  final Tone tone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final clipping = level >= 0.98;
    final (fg, _) = (clipping ? Tone.record : tone).colors(context);
    return Semantics(
      label: 'Input level',
      value: clipping ? 'clipping' : '${(level * 100).round()} percent',
      child: ClipRRect(
        borderRadius: Radii.pill,
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: p.surface3)),
              FractionallySizedBox(
                widthFactor: level.clamp(0.0, 1.0),
                child: AnimatedContainer(
                  duration: echo.motion(Motion.fast),
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
