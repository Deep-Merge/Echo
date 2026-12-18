import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';

/// Card surface. Depth comes from tone, not shadows.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.x5),
    this.tone,
    this.border = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? tone;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final p = context.echo.palette;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tone ?? p.surface1,
        borderRadius: Radii.card,
        border: border ? Border.all(color: p.lineSubtle) : null,
      ),
      child: child,
    );
  }
}

/// Overline label with optional trailing widget: "TODAY'S PLAN ........ 15 min".
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.label, {super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: Row(
        children: [
          Semantics(
            header: true,
            child: Text(label.toUpperCase(), style: echo.text.overline),
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// Designed empty state: soft dot-grid halo, icon, title, explanation and
/// up to two actions.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
    this.tone,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final accent = tone ?? p.reference;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 160,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: DotGrid(
                      color: accent.withValues(alpha: 0.35),
                      spacing: 12,
                      radius: 1.2,
                      fade: DotGridFade.radial,
                    ),
                  ),
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: p.surface1,
                      shape: BoxShape.circle,
                      border: Border.all(color: accent.withValues(alpha: 0.5)),
                    ),
                    child: Icon(icon, size: 26, color: accent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.x4),
            Text(title, style: echo.text.title, textAlign: TextAlign.center),
            const SizedBox(height: Space.x2),
            Text(
              message,
              style: echo.text.bodySecondary,
              textAlign: TextAlign.center,
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: Space.x5),
              Wrap(
                spacing: Space.x2,
                runSpacing: Space.x2,
                alignment: WrapAlignment.center,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum DotGridFade { none, radial, top }

/// Echo's signature texture: a quiet grid of dots. Used sparingly behind
/// empty states, the welcome screen and the title bar wordmark.
class DotGrid extends StatelessWidget {
  const DotGrid({
    super.key,
    required this.color,
    this.spacing = 16,
    this.radius = 1,
    this.fade = DotGridFade.none,
  });

  final Color color;
  final double spacing;
  final double radius;
  final DotGridFade fade;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(painter: _DotGridPainter(color, spacing, radius, fade)),
  );
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter(this.color, this.spacing, this.radius, this.fade);

  final Color color;
  final double spacing;
  final double radius;
  final DotGridFade fade;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final center = size.center(Offset.zero);
    final maxD = size.shortestSide / 2;
    final ox = (size.width % spacing) / 2;
    final oy = (size.height % spacing) / 2;
    for (double y = oy; y <= size.height; y += spacing) {
      for (double x = ox; x <= size.width; x += spacing) {
        double a = 1;
        if (fade == DotGridFade.radial) {
          a = (1 - (Offset(x, y) - center).distance / maxD).clamp(0.0, 1.0);
        } else if (fade == DotGridFade.top) {
          a = (1 - y / size.height).clamp(0.0, 1.0);
        }
        if (a <= 0.02) continue;
        paint.color = color.withValues(alpha: color.a * a);
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) =>
      old.color != color ||
      old.spacing != spacing ||
      old.radius != radius ||
      old.fade != fade;
}
