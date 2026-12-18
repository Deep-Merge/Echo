import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:echo_native/echo_native.dart';
import 'package:flutter/material.dart';

import 'spike_colors.dart';
import '../../timeline/time_axis.dart';

/// Timing view: both takes on their own elapsed seconds, speaker-relative
/// semitones on the vertical axis. Unvoiced frames leave gaps; nothing is
/// drawn across silence.
class ContourPainter extends CustomPainter {
  ContourPainter({
    required this.reference,
    required this.take,
    required this.spanUs,
    required this.cursorUs,
    required this.cursorSlot,
    this.referenceNuclei = const [],
    this.takeNuclei = const [],
  });

  final PitchTrack? reference;
  final PitchTrack? take;
  final int spanUs;
  final int? cursorUs;
  final Slot? cursorSlot;

  /// Syllable nuclei drawn as dots on each contour; prominent ones larger.
  final List<Nucleus> referenceNuclei;
  final List<Nucleus> takeNuclei;

  static const double gutter = 36; // left space for semitone labels

  TimeAxis axisFor(Size size) => TimeAxis(
    startUs: 0,
    endUs: math.max(spanUs, 1),
    left: gutter,
    width: size.width - gutter - 8,
  );

  double _range() {
    double r = 6;
    for (final t in [reference, take]) {
      if (t == null) continue;
      for (final v in t.semitones) {
        if (!v.isNaN) r = math.max(r, v.abs());
      }
    }
    return math.min(r.ceilToDouble() + 1, 18);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final axis = axisFor(size);
    final range = _range();
    const top = 8.0;
    final bottom = size.height - 22;
    double yOf(double st) => top + (bottom - top) * (range - st) / (2 * range);

    // Grid: semitone lines and one-second ticks.
    final grid = Paint()
      ..color = EchoColors.grid
      ..strokeWidth = 1;
    final step = range > 10 ? 6 : 3;
    for (int st = -(range ~/ step) * step; st <= range; st += step) {
      final y = yOf(st.toDouble());
      canvas.drawLine(
        Offset(axis.left, y),
        Offset(axis.left + axis.width, y),
        grid..strokeWidth = st == 0 ? 1.5 : 1,
      );
      _label(canvas, '${st > 0 ? '+' : ''}$st', Offset(2, y - 7));
    }
    for (int s = 0; s * 1000000 <= spanUs; s++) {
      final x = axis.xOf(s * 1000000);
      canvas.drawLine(Offset(x, bottom), Offset(x, bottom + 4), grid);
      _label(canvas, '${s}s', Offset(x - 6, bottom + 5));
    }

    if (reference != null) {
      _drawTrack(
        canvas,
        axis,
        reference!,
        yOf,
        EchoColors.reference,
        dashed: false,
      );
    }
    if (take != null) {
      _drawTrack(canvas, axis, take!, yOf, EchoColors.learner, dashed: true);
    }
    _drawNuclei(canvas, axis, referenceNuclei, yOf, EchoColors.reference);
    _drawNuclei(canvas, axis, takeNuclei, yOf, EchoColors.learner);

    final c = cursorUs;
    if (c != null) {
      final x = axis.xOf(c);
      canvas.drawLine(
        Offset(x, top),
        Offset(x, bottom),
        Paint()
          ..color = cursorSlot == Slot.take
              ? EchoColors.learner
              : EchoColors.reference
          ..strokeWidth = 2,
      );
    }
  }

  void _drawNuclei(
    Canvas canvas,
    TimeAxis axis,
    List<Nucleus> nuclei,
    double Function(double) yOf,
    Color color,
  ) {
    final fill = Paint()..color = color;
    final halo = Paint()..color = color.withValues(alpha: 0.22);
    final ring = Paint()
      ..color = EchoColors.background
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final n in nuclei) {
      if (n.pitchSt.isNaN) continue;
      final c = Offset(axis.xOf(n.timeUs), yOf(n.pitchSt));
      if (n.prominent) {
        canvas.drawCircle(c, 10, halo);
        canvas.drawCircle(c, 5.5, fill);
        canvas.drawCircle(c, 5.5, ring);
      } else {
        canvas.drawCircle(c, 3, fill);
        canvas.drawCircle(c, 3, ring);
      }
    }
  }

  void _drawTrack(
    Canvas canvas,
    TimeAxis axis,
    PitchTrack t,
    double Function(double) yOf,
    Color color, {
    required bool dashed,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    bool open = false;
    for (int i = 0; i < t.length; i++) {
      final v = t.semitones[i];
      if (v.isNaN) {
        open = false; // a gap: never bridge unvoiced frames
        continue;
      }
      final p = Offset(axis.xOf(i * t.hopUs), yOf(v));
      if (open) {
        path.lineTo(p.dx, p.dy);
      } else {
        path.moveTo(p.dx, p.dy);
        open = true;
      }
    }
    canvas.drawPath(dashed ? _dash(path, 7, 5) : path, paint);
  }

  Path _dash(Path source, double on, double off) {
    final out = Path();
    for (final ui.PathMetric m in source.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        out.addPath(m.extractPath(d, math.min(d + on, m.length)), Offset.zero);
        d += on + off;
      }
    }
    return out;
  }

  void _label(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: EchoColors.muted, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(ContourPainter old) =>
      old.reference != reference ||
      old.take != take ||
      old.spanUs != spanUs ||
      old.cursorUs != cursorUs ||
      old.cursorSlot != cursorSlot ||
      old.referenceNuclei != referenceNuclei ||
      old.takeNuclei != takeNuclei;
}
