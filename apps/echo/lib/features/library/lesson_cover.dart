import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../design/theme.dart';

/// A lesson's cover: its own melody as a lavender line on a dark gradient,
/// angled and tinted by a seed from the lesson id, so every cover differs and
/// means something. While a lesson is being prepared, a faint placeholder line.
class LessonCover extends StatelessWidget {
  const LessonCover({super.key, required this.seed, this.contour});

  final String seed;
  final Float32List? contour;

  @override
  Widget build(BuildContext context) {
    final p = context.echo.palette;
    return CustomPaint(
      painter: _CoverPainter(
        seed: seed.hashCode,
        contour: contour,
        top: p.surface2,
        bottom: p.bgBase,
        line: p.reference,
        grid: p.lineSubtle,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _CoverPainter extends CustomPainter {
  _CoverPainter({required this.seed, required this.contour, required this.top, required this.bottom, required this.line, required this.grid});

  final int seed;
  final Float32List? contour;
  final Color top, bottom, line, grid;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final rect = Offset.zero & size;
    final angle = rnd.nextDouble() * math.pi * 2;
    final tint = Color.lerp(top, line, 0.10 + rnd.nextDouble() * 0.12)!;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(math.cos(angle), math.sin(angle)),
          end: Alignment(-math.cos(angle), -math.sin(angle)),
          colors: [tint, bottom],
        ).createShader(rect),
    );

    // Dot grid, very faint.
    final dot = Paint()..color = grid.withValues(alpha: 0.35);
    for (var x = 8.0; x < size.width; x += 14) {
      for (var y = 8.0; y < size.height; y += 14) {
        canvas.drawCircle(Offset(x, y), 0.7, dot);
      }
    }

    final values = contour ?? _placeholder(rnd);
    final placeholder = contour == null;
    final finite = values.where((v) => !v.isNaN).toList();
    if (finite.isEmpty) return;
    finite.sort();
    final lo = finite[(finite.length * 0.05).floor()], hi = finite[((finite.length - 1) * 0.95).floor()];
    final range = math.max(4.0, hi - lo);
    final mid = (hi + lo) / 2;
    // The lower part of the cover, clear of the status badge and the menu
    // in its top corners: from 38 % to 90 % of the height.
    final padX = size.width * 0.08, h = size.height * 0.46;
    final baseline = size.height * (0.64 + (rnd.nextDouble() - 0.5) * 0.04);

    final path = Path();
    var drawing = false;
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v.isNaN) {
        drawing = false;
        continue;
      }
      final x = padX + (size.width - 2 * padX) * i / math.max(1, values.length - 1);
      final y = baseline - ((v - mid) / range).clamp(-0.55, 0.55) * h;
      if (drawing) {
        path.lineTo(x, y);
      } else {
        path.moveTo(x, y);
        drawing = true;
      }
    }
    final alpha = placeholder ? 0.25 : 1.0;
    canvas.drawPath(
      path,
      Paint()
        ..color = line.withValues(alpha: 0.35 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = line.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  static Float32List _placeholder(math.Random rnd) {
    final n = 48;
    final out = Float32List(n);
    final f1 = 1.5 + rnd.nextDouble() * 2, f2 = 4 + rnd.nextDouble() * 3, ph = rnd.nextDouble() * 6;
    for (var i = 0; i < n; i++) {
      final t = i / n;
      out[i] = 3 * math.sin(t * f1 * math.pi + ph) + math.sin(t * f2 * math.pi);
    }
    return out;
  }

  @override
  bool shouldRepaint(_CoverPainter old) =>
      old.seed != seed || old.contour != contour || old.line != line || old.top != top || old.bottom != bottom;
}
