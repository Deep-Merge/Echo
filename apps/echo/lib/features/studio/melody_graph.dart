// The sentence graph: the whole sentence on real time, wrapped into rows
// like lines of text (stage_layout.dart), each row with the original's
// pitch line over its words and, after a take, the learner's line mapped
// onto the same words. Short words get short stretches of line; their
// labels stay readable because the layout never lets labels overlap and
// keeps each one over its own word.

import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../practice/coach.dart';
import '../../practice/prosody.dart';
import 'coach_panel.dart';
import 'sentence_marks.dart';
import 'stage_layout.dart';
import 'studio_controller.dart';
import 'studio_data.dart';
import 'take_overlay.dart';

/// Height of one row's pitch plot: one row gets more room than several.
double rowPlotHeight(int rows) => rows == 1 ? 210 : 150;

class MelodyGraph extends StatefulWidget {
  const MelodyGraph({
    super.key,
    required this.lesson,
    required this.state,
    required this.controller,
    required this.unit,
    required this.take,
    required this.playhead,
    this.header,
    this.plotScale = 1.0,
  });

  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final PracticeUnit unit;
  final TakeResult? take;
  final ValueNotifier<int?> playhead;

  /// Shown at the right of the title (legend).
  final Widget? header;

  /// The plot's height against the desktop's (a phone draws it shorter).
  final double plotScale;

  @override
  State<MelodyGraph> createState() => _MelodyGraphState();
}

class _MelodyGraphState extends State<MelodyGraph> {
  (int, int)? _drag; // row, word where a loop drag started
  double _dragX = 0;
  int? _hoverWord;

  Cue? get _cue {
    final c = widget.take?.coaching.primary;
    return c != null && !c.positive && c.refEndUs > c.refStartUs ? c : null;
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final scaler = MediaQuery.textScalerOf(context);
    final st = widget.state;
    final s = widget.lesson.sentences[st.sentence];
    final marks = SentenceMarks.of(widget.lesson, st.sentence);
    final zoom = st.graphZoom;
    final labelStyle = echo.text.body.copyWith(fontSize: math.max(10.0, 15 * zoom));
    final track = widget.lesson.track(s.speakerId);

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        double measure(String text) => (TextPainter(
          text: TextSpan(
            text: text,
            style: labelStyle.copyWith(fontWeight: FontWeight.w700),
          ),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout()).width;
        final labelH = scaler.scale(24 * math.max(0.7, zoom));
        final layout = StageLayout.compute(words: s.words, groups: [for (final g in s.groups) (g.first, g.end)], width: width, labelWidth: measure, labelHeight: labelH, zoom: zoom, inset: 8);
        final plotTop = scaler.scale(22);
        final plotH = rowPlotHeight(layout.rows.length) * zoom * widget.plotScale;
        final rowH = plotTop + plotH + labelH + 10;
        const rowGap = Space.x4;
        final overlay = st.concealed ? null : TakeOverlay.of(widget.take, widget.controller.wordsOf(widget.unit));
        final melodyShown = !st.concealed && (st.hint(Hint.melody) || overlay != null);
        final range = _pitchRange(track, s.words.first.startUs - StageLayout.leadUs, s.words.last.endUs + StageLayout.leadUs, overlay);
        final cue = _cue;
        final unitWords = widget.controller.wordsOf(widget.unit);
        final unitSpan = (unitWords.first.startUs - unitLeadUs, unitWords.last.endUs + unitTailUs);

        // Only when practice is narrowed to part of the sentence.
        String title() {
          final u = widget.unit;
          final ga = s.groupOf(u.first), gb = s.groupOf(u.end - 1);
          if (u.first == 0 && u.end == s.words.length) return '';
          if (ga == gb) return 'Thought group ${ga + 1} of ${s.groups.length}';
          return 'Thought groups ${ga + 1}–${gb + 1} of ${s.groups.length}';
        }

        int rowAt(double y) => (y / (rowH + rowGap)).floor().clamp(0, layout.rows.length - 1);
        int wordAt(int r, double x) {
          final t = layout.timeAt(r, x);
          final row = layout.rows[r];
          var best = row.first;
          for (var i = row.first; i < row.end; i++) {
            if ((s.words[i].startUs + s.words[i].endUs) / 2 <= t) best = i;
          }
          return best;
        }

        return Listener(
          // Ctrl + mouse wheel zooms, as in a browser.
          onPointerSignal: (e) {
            if (e is PointerScrollEvent && HardwareKeyboard.instance.isControlPressed && e.scrollDelta.dy != 0) {
              widget.controller.zoomGraph(e.scrollDelta.dy < 0 ? 1 : -1);
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(title(), style: echo.text.label.copyWith(color: p.textSecondary)),
                  const Spacer(),
                  ?widget.header,
                ],
              ),
              const SizedBox(height: Space.x2),
              ValueListenableBuilder<int?>(
                valueListenable: widget.playhead,
                builder: (context, t, _) => SizedBox(
                  height: layout.rows.length * rowH + (layout.rows.length - 1) * rowGap,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (d) {
                      final r = rowAt(d.localPosition.dy);
                      _drag = (r, wordAt(r, d.localPosition.dx));
                      _dragX = d.localPosition.dx;
                    },
                    onHorizontalDragUpdate: (d) {
                      final from = _drag;
                      // A click that wobbled is not a loop.
                      if (from == null || ((d.localPosition.dx - _dragX).abs() < loopDragMin && rowAt(d.localPosition.dy) == from.$1)) return;
                      final i = wordAt(rowAt(d.localPosition.dy), d.localPosition.dx);
                      final (a, b) = i < from.$2 ? (i, from.$2) : (from.$2, i);
                      widget.controller.setLoop((math.max(0, s.words[a].startUs - unitLeadUs), s.words[b].endUs + unitTailUs));
                    },
                    onHorizontalDragEnd: (_) => _drag = null,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var r = 0; r < layout.rows.length; r++)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: r * (rowH + rowGap),
                            height: rowH,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: RepaintBoundary(
                                    child: CustomPaint(
                                      painter: _MelodyPainter(
                                        layout: layout,
                                        row: r,
                                        words: s.words,
                                        track: track,
                                        marks: marks,
                                        state: st,
                                        overlay: overlay,
                                        melodyShown: melodyShown,
                                        cue: cue,
                                        playhead: t,
                                        hoverWord: _hoverWord,
                                        plotTop: plotTop,
                                        plotHeight: plotH,
                                        range: range,
                                        unitStartUs: unitSpan.$1,
                                        unitEndUs: unitSpan.$2,
                                        palette: p,
                                        caption: echo.text.caption.copyWith(color: p.textTertiary),
                                        textScaler: scaler,
                                      ),
                                    ),
                                  ),
                                ),
                                for (final b in layout.words.where((b) => b.row == r)) _label(context, s, marks, b, plotTop + plotH + 6, labelH, labelStyle, t),
                              ],
                            ),
                          ),
                        if (!melodyShown)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: plotTop + plotH / 2 - 12,
                            child: Text(
                              st.concealed ? 'Say it from memory. Words and melody appear after your take.' : 'Melody hidden. Record, then compare with the original.',
                              textAlign: TextAlign.center,
                              style: echo.text.bodySecondary.copyWith(color: p.textTertiary),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// One pitch scale for the whole sentence, so rows compare.
  static (double, double) _pitchRange(ProsodyTrack track, int t0, int t1, TakeOverlay? overlay) {
    final values = [
      for (final r in track.voicedRuns(t0, t1).where((r) => r.length >= 3)) ...r.map((e) => e.$2),
      for (final r in overlay?.runs ?? const <List<(int, double)>>[])
        for (final e in r)
          if (e.$1 >= t0 && e.$1 <= t1) e.$2,
    ];
    var lo = values.isEmpty ? -4.5 : values.reduce(math.min) - 1.5;
    var hi = values.isEmpty ? 4.5 : values.reduce(math.max) + 1.5;
    lo = math.min(lo, -1.5);
    hi = math.max(hi, 1.5);
    if (hi - lo < 9) {
      final m = (hi + lo) / 2;
      lo = m - 4.5;
      hi = m + 4.5;
    }
    return (lo, hi);
  }

  Widget _label(BuildContext context, StudioSentence s, SentenceMarks marks, WordBox b, double top, double height, TextStyle style, int? t) {
    final p = context.echo.palette;
    final st = widget.state;
    final word = b.index;
    final w = s.words[word];
    final inUnit = word >= widget.unit.first && word < widget.unit.end;
    final stressed = !st.concealed && st.hint(Hint.stress) && marks.emphasis.contains(word);
    final heard = t != null && st.playing && t >= w.startUs && t < w.endUs + 60000;
    final cueWords = _cue?.source?.words.map((k) => k + widget.unit.first).toSet() ?? const <int>{};
    final flagged = cueWords.contains(word);
    return Positioned(
      left: b.label.left,
      width: b.label.width,
      top: top,
      height: height,
      child: Semantics(
        button: true,
        label: st.concealed ? 'Hidden word' : [w.text, if (stressed) 'stressed', if (flagged) 'see coach'].join(', '),
        excludeSemantics: true,
        onTap: () => widget.controller.audition(st.sentence, word),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hoverWord = word),
          onExit: (_) => setState(() => _hoverWord = null),
          child: GestureDetector(
            onTap: () => widget.controller.audition(st.sentence, word),
            onDoubleTap: () => widget.controller.repeatGroup(s.groupOf(word)),
            child: Center(
              child: Text(
                st.concealed ? '' : w.text,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: style.copyWith(
                  color: heard || _hoverWord == word || (stressed && inUnit) ? p.textPrimary : (inUnit ? p.textSecondary : p.textTertiary),
                  fontWeight: stressed ? FontWeight.w700 : FontWeight.w500,
                  decoration: flagged ? TextDecoration.underline : null,
                  decorationColor: p.caution,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationThickness: 2.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One row: its stretch of the original's time.
class _MelodyPainter extends CustomPainter {
  _MelodyPainter({
    required this.layout,
    required this.row,
    required this.words,
    required this.track,
    required this.marks,
    required this.state,
    required this.overlay,
    required this.melodyShown,
    required this.cue,
    required this.playhead,
    required this.hoverWord,
    required this.plotTop,
    required this.plotHeight,
    required this.range,
    required this.unitStartUs,
    required this.unitEndUs,
    required this.palette,
    required this.caption,
    required this.textScaler,
  });

  final StageLayout layout;
  final int row;
  final List<SpokenWord> words;
  final ProsodyTrack track;
  final SentenceMarks marks;
  final StudioState state;
  final TakeOverlay? overlay;
  final bool melodyShown;
  final Cue? cue;
  final int? playhead;
  final int? hoverWord;
  final double plotTop;
  final double plotHeight;
  final (double, double) range;
  final int unitStartUs;
  final int unitEndUs;
  final EchoPalette palette;
  final TextStyle caption;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final top = plotTop, bottom = plotTop + plotHeight;
    final r = layout.rows[row];
    final t0 = r.t0, t1 = r.t1;
    double x(int us) => layout.xOf(row, us);
    final (lo, hi) = range;
    double y(double st) => bottom - 6 - (st - lo) / (hi - lo) * (bottom - 6 - top);
    final left = layout.inset, right = size.width - layout.inset;

    final ref = track.voicedRuns(t0, t1).where((r) => r.length >= 3).toList();
    final take = [
      for (final r in overlay?.runs ?? const <List<(int, double)>>[])
        [
          for (final e in r)
            if (e.$1 >= t0 && e.$1 <= t1) e,
        ],
    ].where((r) => r.length >= 2).toList();

    // Bands: emphasized words, pauses, the loop, the coached span.
    for (var i = r.first; i < r.end; i++) {
      final l = x(words[i].startUs), rr = x(words[i].endUs);
      if (!state.concealed && state.hint(Hint.stress) && marks.emphasis.contains(i)) {
        canvas.drawRRect(RRect.fromLTRBR(l - 2, top - 8, rr + 2, size.height, const Radius.circular(8)), Paint()..color = p.reference.withValues(alpha: 0.08));
      } else if (hoverWord == i) {
        canvas.drawRRect(RRect.fromLTRBR(l - 2, top - 8, rr + 2, size.height, const Radius.circular(8)), Paint()..color = p.surface2);
      }
      if (!state.concealed && state.hint(Hint.pauses) && marks.pausesAfter.contains(i) && i + 1 < words.length) {
        final a = x(words[i].endUs), b = math.min(x(words[i + 1].startUs), right);
        if (b - a > 4) {
          canvas.drawRect(Rect.fromLTRB(a, top, b, bottom), Paint()..color = p.surface3.withValues(alpha: 0.5));
          for (final dx in [-2.5, 2.5]) {
            final cx = (a + b) / 2 + dx;
            canvas.drawLine(
              Offset(cx, bottom - 16),
              Offset(cx, bottom - 4),
              Paint()
                ..color = p.textTertiary
                ..strokeWidth = 1.6,
            );
          }
        }
      }
    }
    final loop = state.loop;
    if (loop != null && loop.$2 > t0 && loop.$1 < t1) {
      final a = math.max(left, x(loop.$1)), b = math.min(right, x(loop.$2));
      if (b > a) {
        canvas.drawRect(Rect.fromLTRB(a, top - 8, b, bottom), Paint()..color = p.reference.withValues(alpha: 0.12));
        for (final (e, edge) in [(a, loop.$1 >= t0), (b, loop.$2 <= t1)]) {
          if (edge)
            canvas.drawLine(
              Offset(e, top - 8),
              Offset(e, bottom),
              Paint()
                ..color = p.reference
                ..strokeWidth = 2,
            );
        }
      }
    }
    final c = cue;
    if (c != null && c.refEndUs > t0 && c.refStartUs < t1) {
      // The part of the line the coach's tip is about, labelled with the tip.
      // A tip on most of the line (range, pace) is only outlined.
      final rect = RRect.fromLTRBR(math.max(0, x(c.refStartUs) - 6), top - 10, math.min(size.width, x(c.refEndUs) + 6), bottom + 2, const Radius.circular(10));
      final broad = rect.width > size.width * 0.5;
      canvas.drawRRect(rect, Paint()..color = p.caution.withValues(alpha: broad ? 0.04 : 0.10));
      canvas.drawRRect(
        rect,
        Paint()
          ..color = p.caution.withValues(alpha: broad ? 0.35 : 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      if (c.refStartUs >= t0) {
        final tag = TextPainter(
          text: TextSpan(
            text: 'Tip · ${cueLabel(c.category)}',
            style: caption.copyWith(fontSize: 11, color: p.caution, fontWeight: FontWeight.w600),
          ),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout();
        final tl = math.min(rect.left + 10, size.width - tag.width - 14);
        final tagRect = RRect.fromLTRBR(tl, rect.top - tag.height / 2 - 2, tl + tag.width + 12, rect.top + tag.height / 2 + 2, const Radius.circular(6));
        canvas.drawRRect(tagRect, Paint()..color = p.surface1);
        canvas.drawRRect(
          tagRect,
          Paint()
            ..color = p.caution.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        tag.paint(canvas, Offset(tagRect.left + 6, tagRect.top + 2));
      }
    }

    // The speaker's usual pitch.
    final base = Paint()
      ..color = p.lineStrong.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var dx = left; dx < right; dx += 8) {
      canvas.drawLine(Offset(dx, y(0)), Offset(math.min(right, dx + 3), y(0)), base);
    }
    if (melodyShown && row == 0) {
      final tp = TextPainter(
        text: TextSpan(text: 'usual pitch', style: caption.copyWith(fontSize: 11)),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();
      tp.paint(canvas, Offset(left, y(0) - tp.height - 2));
    }

    if (melodyShown) {
      final split = playhead ?? t1;
      _reference(canvas, ref, x, y, split);
      for (final r in take) {
        _dashed(
          canvas,
          _smooth([for (final e in _soft(r)) Offset(x(e.$1), y(e.$2))]),
          Paint()
            ..color = p.learner
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Playhead.
    final ph = playhead;
    if (ph != null && ph >= t0 && ph <= t1) {
      final px = x(ph);
      canvas.drawLine(
        Offset(px, top - 14),
        Offset(px, bottom),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.textPrimary.withValues(alpha: 0), p.textPrimary.withValues(alpha: 0.85)],
          ).createShader(Rect.fromLTRB(px - 1, top - 14, px + 1, bottom))
          ..strokeWidth = 1.6,
      );
      canvas.drawCircle(Offset(px, bottom), 3.5, Paint()..color = p.textPrimary);
    }
  }

  /// The original: one melody line, bright where already heard.
  void _reference(Canvas canvas, List<List<(int, double)>> runs, double Function(int) x, double Function(double) y, int split) {
    bool outside(int t) => t < unitStartUs || t > unitEndUs;
    final p = palette;
    final soft = [for (final r in runs) _soft(r)];
    // Short unvoiced gaps (consonants): a faint bridge keeps one line.
    for (var k = 0; k + 1 < soft.length; k++) {
      final a = soft[k].last, b = soft[k + 1].first;
      if (b.$1 - a.$1 > 300000) continue;
      final heard = b.$1 <= split && !outside(b.$1);
      final pa = Offset(x(a.$1), y(a.$2)), pb = Offset(x(b.$1), y(b.$2));
      final paint = Paint()
        ..color = p.reference.withValues(alpha: heard ? 0.35 : 0.16)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      final n = math.max(1, ((pb - pa).distance / 7).floor());
      for (var i = 0; i < n; i += 2) {
        canvas.drawLine(Offset.lerp(pa, pb, i / n)!, Offset.lerp(pa, pb, math.min(1, (i + 1) / n))!, paint);
      }
    }
    for (final r in soft) {
      for (final (heard, practised) in [(true, true), (false, true), (false, false)]) {
        final seg = [
          for (final e in r)
            if (practised == !outside(e.$1) && (!practised || (heard ? e.$1 <= split : e.$1 >= split))) e,
        ];
        if (seg.length < 2) continue;
        final path = _smooth([for (final e in seg) Offset(x(e.$1), y(e.$2))]);
        if (!practised) {
          canvas.drawPath(
            path,
            Paint()
              ..color = p.reference.withValues(alpha: 0.2)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
          continue;
        }
        if (heard) {
          canvas.drawPath(
            path,
            Paint()
              ..color = p.reference.withValues(alpha: 0.3)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..strokeCap = StrokeCap.round
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
          );
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = heard ? p.reference : p.reference.withValues(alpha: 0.38)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
  }

  /// A 5-frame moving average: the drawn line, not the measurement.
  static List<(int, double)> _soft(List<(int, double)> r) => [
    for (var i = 0; i < r.length; i++)
      (
        r[i].$1,
        () {
          final a = math.max(0, i - 2), b = math.min(r.length - 1, i + 2);
          var sum = 0.0;
          for (var k = a; k <= b; k++) {
            sum += r[k].$2;
          }
          return sum / (b - a + 1);
        }(),
      ),
  ];

  static Path _smooth(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length - 1; i++) {
      final m = Offset((pts[i].dx + pts[i + 1].dx) / 2, (pts[i].dy + pts[i + 1].dy) / 2);
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, m.dx, m.dy);
    }
    if (pts.length > 1) path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  static void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 11) {
        canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MelodyPainter old) =>
      old.layout != layout ||
      old.row != row ||
      old.playhead != playhead ||
      old.state != state ||
      old.overlay != overlay ||
      old.melodyShown != melodyShown ||
      old.cue != cue ||
      old.hoverWord != hoverWord ||
      old.range != range ||
      old.palette != palette;
}

/// The legend for the graph: original, and the take once there is one.
class MelodyLegend extends StatelessWidget {
  const MelodyLegend({super.key, required this.showTake});
  final bool showTake;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    Widget key(Color c, String t, {bool dashed = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dashed)
          Row(
            children: [for (var i = 0; i < 3; i++) Container(margin: const EdgeInsets.only(right: 3), width: 5, height: 2.5, color: c)],
          )
        else
          Container(
            width: 21,
            height: 3,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
          ),
        const SizedBox(width: Space.x2),
        Text(t, style: echo.text.caption.copyWith(color: p.textSecondary)),
      ],
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        key(p.reference, 'Original'),
        if (showTake) ...[const SizedBox(width: Space.x4), key(p.learner, 'You', dashed: true)],
      ],
    );
  }
}

/// Zoom for the melody graph: smaller to see more of a sentence at once.
class GraphZoom extends StatelessWidget {
  const GraphZoom({super.key, required this.zoom, required this.onZoom, required this.onReset});
  final double zoom;
  final void Function(int delta) onZoom;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EchoIconButton(icon: LucideIcons.zoomOut, tooltip: 'Zoom out: more of the sentence (Ctrl −)', size: 28, iconSize: 16, onPressed: zoom > graphZooms.first ? () => onZoom(-1) : null),
        Tooltip(
          message: 'Back to 100% (Ctrl 0)',
          child: TextButton(
            onPressed: zoom == 1.0 ? null : onReset,
            style: TextButton.styleFrom(minimumSize: const Size(44, 28), padding: const EdgeInsets.symmetric(horizontal: 4)),
            child: Text('${(zoom * 100).round()}%', style: echo.text.mono.copyWith(fontSize: 12, color: zoom == 1.0 ? p.textTertiary : p.textPrimary)),
          ),
        ),
        EchoIconButton(icon: LucideIcons.zoomIn, tooltip: 'Zoom in (Ctrl +)', size: 28, iconSize: 16, onPressed: zoom < graphZooms.last ? () => onZoom(1) : null),
      ],
    );
  }
}
