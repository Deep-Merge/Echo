// The Studio stage (plan §3.6): words at their spoken intervals, each row
// with its own pitch graph directly below and a timing strip. Shape view
// overlays the take through the time map; Timing view keeps both on real
// elapsed time.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../practice/coach.dart';
import '../../practice/compare.dart';
import '../../practice/prosody.dart';
import 'stage_layout.dart';
import 'studio_controller.dart';
import 'studio_data.dart';

/// Semitones from the speaker's baseline shown above and below the midline.
const stageRangeSt = 9.0;
const graphHeight = 132.0;
const stripHeight = 18.0;

/// What the stage draws over the reference: the latest take, already mapped
/// into reference time for the active view.
class TakeOverlay {
  const TakeOverlay({required this.runs, required this.words, required this.view});

  /// Voiced runs as (reference time, semitones relative to the learner).
  final List<List<(int, double)>> runs;

  /// Heard words mapped into reference time (Timing view only).
  final List<(String, int, int)> words;
  final StageView view;

  /// Maps [take] into reference time: through the time map in Shape view
  /// (dropping unmapped spans), shifted to the unit's start in Timing view.
  static TakeOverlay? of(TakeResult? take, StageView view, List<SpokenWord> unitWords) {
    final track = take?.track, content = take?.content;
    if (take == null || track == null || content == null || content.heard.isEmpty) return null;
    final map = take.comparison.timeMap;
    final refStart = unitWords.first.startUs;
    final takeStart = content.heard.first.word.startUs;
    int? toRef(int t) {
      if (view == StageView.timing || map == null || map.isEmpty) return refStart + (t - takeStart);
      final r = map.takeToRef(t);
      return map.isMappedRef(r) ? r : null;
    }

    final runs = <List<(int, double)>>[];
    for (final run in track.voicedRuns(0, track.timeOf(track.length))) {
      List<(int, double)>? open;
      for (final (t, st) in run) {
        final r = toRef(t);
        if (r == null) {
          open = null;
          continue;
        }
        if (open == null) runs.add(open = []);
        open.add((r, st));
      }
    }
    return TakeOverlay(
      runs: runs,
      view: view,
      words: view == StageView.timing
          ? [for (final h in content.heard) (h.word.text, refStart + h.word.startUs - takeStart, refStart + h.word.endUs - takeStart)]
          : const [],
    );
  }
}

/// Reference time of what is audible now, for the playhead.
int? playheadRefUs({required Slotted position, required TakeResult? take, required StageView view, required List<SpokenWord> unitWords}) {
  final us = position.positionUs;
  if (us == null) return null;
  if (!position.isTake) return us;
  final content = take?.content;
  if (take == null || content == null || content.heard.isEmpty) return null;
  final map = take.comparison.timeMap;
  if (view == StageView.shape && map != null && !map.isEmpty) return map.takeToRef(us);
  return unitWords.first.startUs + us - content.heard.first.word.startUs;
}

/// An engine position reduced to what the stage needs.
class Slotted {
  const Slotted(this.positionUs, {this.isTake = false});
  final int? positionUs;
  final bool isTake;
}

class StudioStage extends StatefulWidget {
  const StudioStage({
    super.key,
    required this.lesson,
    required this.state,
    required this.controller,
    required this.take,
    required this.playhead,
  });

  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final TakeResult? take;

  /// Reference time of the playhead; repaints the graphs only.
  final ValueNotifier<int?> playhead;

  @override
  State<StudioStage> createState() => _StageViewState();
}

class _StageViewState extends State<StudioStage> {
  double _zoom = 1;
  (int, double)? _hover; // row, x
  (int, int)? _drag; // row, word index where a loop drag started
  double _dragX = 0;

  StudioSentence get _sentence => widget.lesson.sentences[widget.state.sentence];

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final style = echo.text.transcript;
    final scaler = MediaQuery.textScalerOf(context);
    final st = widget.state;
    final s = _sentence;
    final track = widget.lesson.track(s.speakerId);
    final unit = widget.controller.unit;
    final unitWords = widget.controller.wordsOf(unit);
    final overlay = st.concealed ? null : TakeOverlay.of(widget.take, st.view, unitWords);
    final cue = widget.take?.coaching.primary;
    final focusCue = cue != null && !cue.positive && cue.refEndUs > cue.refStartUs ? cue : null;

    // Emphasis and endings measured on the reference, per group.
    final emphasis = <int>{};
    final endings = <int, double>{};
    for (final g in s.groups) {
      final words = s.words.sublist(g.first, g.end);
      final top = words.length >= 2 ? measuredEmphasis(track, words) : null;
      if (top != null) emphasis.add(g.first + top);
      final d = measuredEnding(track, s.words[g.end - 1]);
      if (d != null) endings[g.end - 1] = d;
    }

    return Listener(
      onPointerSignal: (e) {
        if (e is PointerScrollEvent && HardwareKeyboard.instance.isControlPressed) {
          GestureBinding.instance.pointerSignalResolver.register(e, (e) {
            final dy = (e as PointerScrollEvent).scrollDelta.dy;
            setState(() => _zoom = (_zoom * (dy < 0 ? 1.15 : 1 / 1.15)).clamp(0.6, 4.0));
          });
        }
      },
      child: LayoutBuilder(builder: (context, box) {
        double measure(String t) {
          final tp = TextPainter(text: TextSpan(text: t, style: style.copyWith(fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr, textScaler: scaler)
            ..layout();
          return tp.width;
        }

        final labelH = scaler.scale(style.fontSize ?? 20) * 1.5;
        final layout = StageLayout.compute(
          words: s.words,
          groups: [for (final g in s.groups) (g.first, g.end)],
          width: box.maxWidth,
          labelWidth: measure,
          labelHeight: labelH,
          zoom: _zoom,
        );
        final takeLane = overlay != null && overlay.view == StageView.timing ? labelH * 0.8 + 6 : 0.0;
        final rowHeight = labelH + 10 + graphHeight + stripHeight + takeLane + Space.x5;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var r = 0; r < layout.rows.length; r++)
              SizedBox(
                height: rowHeight,
                child: _row(context, layout, r, labelH, track, overlay, focusCue, emphasis, endings, unit),
              ),
          ],
        );
      }),
    );
  }

  Widget _row(
    BuildContext context,
    StageLayout layout,
    int r,
    double labelH,
    ProsodyTrack track,
    TakeOverlay? overlay,
    Cue? cue,
    Set<int> emphasis,
    Map<int, double> endings,
    PracticeUnit unit,
  ) {
    final echo = context.echo;
    final p = echo.palette;
    final st = widget.state;
    final s = _sentence;
    final row = layout.rows[r];
    final graphTop = labelH + 10;
    final cueWords = cue?.source?.words.map((i) => i + unit.first).toSet() ?? const <int>{};

    int snapStart(int i) => math.max(0, s.words[i].startUs - unitLeadUs);
    int snapEnd(int i) => s.words[i].endUs + unitTailUs;
    int nearestWord(double x) {
      final t = layout.timeAt(r, x);
      var best = row.first;
      for (var i = row.first; i < row.end; i++) {
        if ((s.words[i].startUs + s.words[i].endUs) / 2 <= t || i == row.first) best = i;
      }
      return best;
    }

    return MouseRegion(
      onHover: (e) => setState(() => _hover = (r, e.localPosition.dx)),
      onExit: (_) => setState(() => _hover = null),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (d) {
          _drag = (r, nearestWord(d.localPosition.dx));
          _dragX = d.localPosition.dx;
        },
        onHorizontalDragUpdate: (d) {
          final start = _drag;
          if (start == null || (d.localPosition.dx - _dragX).abs() < loopDragMin) return;
          final i = nearestWord(d.localPosition.dx);
          final (a, b) = i < start.$2 ? (i, start.$2) : (start.$2, i);
          widget.controller.setLoop((snapStart(a), snapEnd(b)));
        },
        onHorizontalDragEnd: (_) => _drag = null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              top: graphTop,
              child: RepaintBoundary(
                child: Semantics(
                  label: _describe(track, endings, emphasis),
                  child: CustomPaint(
                    painter: _GraphPainter(
                      layout: layout,
                      row: r,
                      words: s.words,
                      groups: s.groups,
                      track: track,
                      overlay: overlay,
                      cue: cue,
                      loop: st.loop,
                      endings: endings,
                      showMelody: !st.concealed && (st.hint(Hint.melody) || overlay != null),
                      showStress: !st.concealed && st.hint(Hint.stress),
                      concealed: st.concealed,
                      unit: unit,
                      playhead: widget.playhead,
                      hover: _hover?.$1 == r ? _hover!.$2 : null,
                      palette: p,
                      caption: echo.text.caption,
                      textScaler: MediaQuery.textScalerOf(context),
                    ),
                  ),
                ),
              ),
            ),
            for (final b in layout.words.where((b) => b.row == r))
              Positioned(
                left: b.label.left,
                top: 0,
                width: b.label.width,
                height: labelH,
                child: _WordLabel(
                  text: s.words[b.index].text,
                  concealed: st.concealed,
                  inUnit: b.index >= unit.first && b.index < unit.end,
                  emphasized: st.hint(Hint.stress) && emphasis.contains(b.index),
                  flagged: cueWords.contains(b.index),
                  direction: st.hint(Hint.melody) ? endings[b.index] : null,
                  onTap: () => widget.controller.audition(st.sentence, b.index),
                  onDoubleTap: () => widget.controller.repeatGroup(s.groupOf(b.index)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _describe(ProsodyTrack track, Map<int, double> endings, Set<int> emphasis) {
    final s = _sentence;
    final parts = <String>[];
    for (final e in endings.entries) {
      parts.add('${movementName(e.value) == 'rise' ? 'rises' : movementName(e.value) == 'fall' ? 'falls' : 'stays level'} on ${s.words[e.key].text}');
    }
    for (final i in emphasis) {
      parts.add('stress on ${s.words[i].text}');
    }
    return 'Pitch graph: ${parts.isEmpty ? 'no clear movement' : parts.join(', ')}';
  }
}

class _WordLabel extends StatefulWidget {
  const _WordLabel({
    required this.text,
    required this.concealed,
    required this.inUnit,
    required this.emphasized,
    required this.flagged,
    required this.direction,
    required this.onTap,
    required this.onDoubleTap,
  });

  final String text;
  final bool concealed;
  final bool inUnit;
  final bool emphasized;
  final bool flagged;
  final double? direction;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  @override
  State<_WordLabel> createState() => _WordLabelState();
}

class _WordLabelState extends State<_WordLabel> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final style = echo.text.transcript.copyWith(
      color: widget.inUnit ? p.textPrimary : p.textTertiary,
      fontWeight: widget.emphasized ? FontWeight.w700 : FontWeight.w400,
      decoration: widget.flagged ? TextDecoration.underline : null,
      decorationColor: p.caution,
      decorationThickness: 2.5,
      decorationStyle: TextDecorationStyle.dotted,
    );
    final dir = widget.direction;
    final semantic = [
      widget.text,
      if (widget.emphasized) 'stressed',
      if (dir != null) movementName(dir) == 'rise' ? 'rises' : movementName(dir) == 'fall' ? 'falls' : 'level',
      if (widget.flagged) 'see coach',
    ].join(', ');
    return Semantics(
      button: true,
      label: widget.concealed ? 'Hidden word' : semantic,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          onDoubleTap: widget.onDoubleTap,
          child: widget.concealed
              ? Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.9,
                    heightFactor: 0.34,
                    child: DecoratedBox(decoration: BoxDecoration(color: p.surface2, borderRadius: Radii.pill)),
                  ),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(color: _hover ? p.surface2 : null, borderRadius: Radii.input),
                  child: Center(child: Text(widget.text, style: style, maxLines: 1, softWrap: false, overflow: TextOverflow.visible)),
                ),
        ),
      ),
    );
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter({
    required this.layout,
    required this.row,
    required this.words,
    required this.groups,
    required this.track,
    required this.overlay,
    required this.cue,
    required this.loop,
    required this.endings,
    required this.showMelody,
    required this.showStress,
    required this.concealed,
    required this.unit,
    required this.playhead,
    required this.hover,
    required this.palette,
    required this.caption,
    required this.textScaler,
  }) : super(repaint: playhead);

  final StageLayout layout;
  final int row;
  final List<SpokenWord> words;
  final List<StudioGroup> groups;
  final ProsodyTrack track;
  final TakeOverlay? overlay;
  final Cue? cue;
  final (int, int)? loop;
  final Map<int, double> endings;
  /// The original's line: a hint before a take, always shown after one.
  final bool showMelody;
  final bool showStress;
  final bool concealed;
  final PracticeUnit unit;
  final ValueNotifier<int?> playhead;
  final double? hover;
  final EchoPalette palette;
  final TextStyle caption;
  final TextScaler textScaler;

  StageRow get r => layout.rows[row];
  double x(int us) => layout.xOf(row, us);
  double y(double st) => graphHeight / 2 - (st.clamp(-stageRangeSt, stageRangeSt) / stageRangeSt) * (graphHeight / 2 - 8);

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final left = layout.inset, right = size.width - layout.inset;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, -4, size.width, size.height));

    // Frame and grid.
    // Only this row's stretch of time is drawn.
    final end = math.min(right, x(r.t1));
    final frame = RRect.fromRectAndRadius(Rect.fromLTRB(left - 6, 0, end + 6, graphHeight), const Radius.circular(8));
    canvas.drawRRect(frame, Paint()..color = p.surface1);
    canvas.clipRect(Rect.fromLTRB(left - 6, -4, end + 6, size.height));
    final grid = Paint()
      ..color = p.lineSubtle
      ..strokeWidth = 1;
    for (final st in [-6.0, 6.0]) {
      canvas.drawLine(Offset(left, y(st)), Offset(end, y(st)), grid);
    }
    _dashed(canvas, Offset(left, y(0)), Offset(end, y(0)), grid..color = p.lineStrong);

    // The practiced unit, the loop and the coached span.
    final unitStart = words[unit.first].startUs, unitEnd = words[unit.end - 1].endUs;
    _band(canvas, unitStart, unitEnd, p.referenceSoft.withValues(alpha: 0.18), height: graphHeight);
    if (loop != null) {
      _band(canvas, loop!.$1, loop!.$2, p.reference.withValues(alpha: 0.14), height: graphHeight);
      for (final t in [loop!.$1, loop!.$2]) {
        if (t >= r.t0 && t <= r.t1) {
          canvas.drawLine(Offset(x(t), 0), Offset(x(t), graphHeight), Paint()..color = p.reference..strokeWidth = 2);
        }
      }
    }
    if (cue != null && !concealed) {
      _band(canvas, cue!.refStartUs, cue!.refEndUs, p.caution.withValues(alpha: 0.16), height: graphHeight);
    }

    // Pauses between words: shaded, with their length.
    for (var i = math.max(0, r.first - 1); i < math.min(words.length - 1, r.end); i++) {
      final a = words[i].endUs, b = words[i + 1].startUs;
      if (b - a < 150000 || b < r.t0 || a > r.t1) continue;
      _band(canvas, a, b, p.surface3.withValues(alpha: 0.7), height: graphHeight);
      if (!concealed) _text(canvas, '${((b - a) / 1e6).toStringAsFixed(2)} s', Offset((x(a) + x(b)) / 2, graphHeight - 16), p.textTertiary, center: true);
    }

    if (showMelody) {
      // Reference: solid line; never bridges an unvoiced gap.
      _runs(canvas, track.voicedRuns(r.t0, r.t1), Paint()
        ..color = p.reference
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);
      // Direction marks where the movement was measured.
      for (final e in endings.entries) {
        final w = words[e.key];
        if (w.endUs < r.t0 || w.endUs > r.t1) continue;
        _arrow(canvas, Offset(x(w.endUs) + 10, 18), movementName(e.value), p.reference);
      }
    }
    // The take: dashed learner line, so it differs by more than colour.
    final o = overlay;
    if (o != null) {
      final paint = Paint()
        ..color = p.learner
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final run in o.runs) {
        final pts = [for (final (t, st) in run) if (t >= r.t0 && t <= r.t1) Offset(x(t), y(st))];
        _dashedPath(canvas, pts, paint);
      }
    }

    // Timing strip: syllables (stressed ones taller) under the graph.
    final stripTop = graphHeight + 6;
    for (var i = r.first; i < r.end; i++) {
      for (final syl in words[i].syllablesOrWhole) {
        final stressed = syl.stress == 1 && showStress;
        final h = stressed ? stripHeight - 4 : (stripHeight - 4) * 0.5;
        final rect = Rect.fromLTRB(x(syl.startUs) + 1, stripTop + (stripHeight - 4 - h), math.max(x(syl.startUs) + 3, x(syl.endUs) - 1), stripTop + stripHeight - 4);
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)),
            Paint()..color = (stressed ? p.reference : p.lineStrong));
      }
    }
    if (o != null && o.view == StageView.timing) {
      final laneTop = stripTop + stripHeight + 2;
      for (final (text, a, b) in o.words) {
        if (b < r.t0 || a > r.t1) continue;
        final rect = Rect.fromLTRB(x(a), laneTop, math.max(x(a) + 4, x(b)), laneTop + 3);
        canvas.drawRect(rect, Paint()..color = p.learner);
        _text(canvas, text, Offset((x(a) + x(b)) / 2, laneTop + 5), p.learner, center: true);
      }
    }

    // Playhead.
    final t = playhead.value;
    if (t != null && t >= r.t0 && t <= r.t1) {
      canvas.drawLine(Offset(x(t), -2), Offset(x(t), graphHeight + 2), Paint()
        ..color = p.textPrimary
        ..strokeWidth = 2);
    }

    // Hover readout: time and relative pitch.
    final h = hover;
    if (h != null && h >= left && h <= right && !concealed) {
      final ht = layout.timeAt(row, h);
      final f = track.frameAt(ht);
      final st = track.semitones(f.clamp(0, track.length - 1));
      canvas.drawLine(Offset(h, 0), Offset(h, graphHeight), Paint()..color = p.lineStrong);
      _text(canvas, '${(ht / 1e6).toStringAsFixed(2)} s${st.isNaN ? '' : ' · ${st >= 0 ? '+' : ''}${st.toStringAsFixed(1)} st'}',
          Offset(math.min(h + 6, right - 90), 4), p.textSecondary);
    }
    canvas.restore();
  }

  void _band(Canvas canvas, int a, int b, Color color, {required double height}) {
    final l = math.max(x(a), layout.inset - 6), rr = math.min(x(b), layout.width - layout.inset + 6);
    if (rr <= l) return;
    canvas.drawRect(Rect.fromLTRB(l, 0, rr, height), Paint()..color = color);
  }

  void _runs(Canvas canvas, List<List<(int, double)>> runs, Paint paint) {
    for (final run in runs) {
      final path = Path();
      for (var k = 0; k < run.length; k++) {
        final o = Offset(x(run[k].$1), y(run[k].$2));
        k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      if (run.length == 1) path.lineTo(x(run[0].$1) + 1, y(run[0].$2));
      canvas.drawPath(path, paint);
    }
  }

  void _dashedPath(Canvas canvas, List<Offset> pts, Paint paint) {
    if (pts.length < 2) return;
    const dash = 7.0, gap = 4.0;
    var on = true, left = dash;
    for (var k = 1; k < pts.length; k++) {
      var a = pts[k - 1];
      final b = pts[k];
      var seg = (b - a).distance;
      while (seg > 0) {
        final step = math.min(left, seg);
        final next = a + (b - a) / (b - a).distance * step;
        if (on) canvas.drawLine(a, next, paint);
        a = next;
        seg -= step;
        left -= step;
        if (left <= 0) {
          on = !on;
          left = on ? dash : gap;
        }
      }
    }
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    final len = (b - a).distance;
    for (var d = 0.0; d < len; d += dash * 2) {
      canvas.drawLine(a + (b - a) / len * d, a + (b - a) / len * math.min(len, d + dash), paint);
    }
  }

  void _arrow(Canvas canvas, Offset at, String kind, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final (dx, dy) = switch (kind) { 'rise' => (8.0, -7.0), 'fall' => (8.0, 7.0), _ => (10.0, 0.0) };
    final a = at - Offset(dx / 2, dy / 2), b = at + Offset(dx / 2, dy / 2);
    canvas.drawLine(a, b, paint);
    final dir = (b - a) / (b - a).distance;
    final normal = Offset(-dir.dy, dir.dx);
    canvas.drawLine(b, b - dir * 5 + normal * 3.5, paint);
    canvas.drawLine(b, b - dir * 5 - normal * 3.5, paint);
  }

  void _text(Canvas canvas, String s, Offset at, Color color, {bool center = false}) {
    final tp = TextPainter(text: TextSpan(text: s, style: caption.copyWith(color: color)), textDirection: TextDirection.ltr, textScaler: textScaler)
      ..layout();
    tp.paint(canvas, center ? at - Offset(tp.width / 2, 0) : at);
  }

  @override
  bool shouldRepaint(_GraphPainter old) =>
      old.layout != layout ||
      old.overlay != overlay ||
      old.cue != cue ||
      old.loop != loop ||
      old.showMelody != showMelody ||
      old.showStress != showStress ||
      old.hover != hover ||
      old.unit != unit ||
      old.palette != palette;
}
