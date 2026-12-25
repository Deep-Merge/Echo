import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/lessons/lesson_document.dart';
import '../../design/theme.dart';
import 'waveform.dart';

/// What a drag on the waveform holds.
sealed class _Grip {
  const _Grip();
}

class _BoundaryGrip extends _Grip {
  const _BoundaryGrip(this.group);
  final int group; // boundary between [group] and [group]+1

  @override
  bool operator ==(Object other) => other is _BoundaryGrip && other.group == group;
  @override
  int get hashCode => group;
}

class _TrimGrip extends _Grip {
  const _TrimGrip(this.start);
  final bool start;

  @override
  bool operator ==(Object other) => other is _TrimGrip && other.start == start;
  @override
  int get hashCode => start ? -1 : -2;
}

/// One sentence of a lesson over its waveform: thought groups as bands,
/// draggable group boundaries (snapping to the gaps between words), trim
/// handles on the sentence edges, word labels and the playhead.
class WaveformEditor extends StatefulWidget {
  const WaveformEditor({
    super.key,
    required this.doc,
    required this.sentence,
    required this.waveform,
    this.selectedWord,
    this.playheadUs,
    this.cutUs,
    required this.onMoveBoundary,
    required this.onTrim,
    required this.onSelectWord,
    required this.onPlay,
  });

  final LessonDocument doc;
  final int sentence;
  final Waveform? waveform;
  final (int, int)? selectedWord;
  final int? playheadUs;

  /// The last edited boundary, marked so "Preview cut" is clear.
  final int? cutUs;

  /// Group [group] should now hold [count] words.
  final void Function(int group, int count) onMoveBoundary;
  final void Function(bool start, int tUs) onTrim;
  final void Function(int group, int word) onSelectWord;
  final void Function(int startUs, int endUs) onPlay;

  static const padUs = 600000;

  /// Two rows of word labels: a word whose full text doesn't fit on the
  /// first row drops to the second, so short, fast words keep their spelling.
  static const labelLane = 44.0;
  static const labelRow = 21.0;

  @override
  State<WaveformEditor> createState() => _WaveformEditorState();
}

class _WaveformEditorState extends State<WaveformEditor> {
  _Grip? _grip;
  _Grip? _hover;
  double? _dragX;

  EditSentence get _sent => widget.doc.sentences[widget.sentence];

  (int, int) get _view {
    final s = _sent;
    final dur = widget.waveform?.durationUs ?? (s.endUs + WaveformEditor.padUs);
    return (math.max(0, s.startUs - WaveformEditor.padUs), math.min(math.max(dur, s.endUs), s.endUs + WaveformEditor.padUs));
  }

  double _x(int us, double width) {
    final (a, b) = _view;
    return (us - a) / math.max(1, b - a) * width;
  }

  int _t(double x, double width) {
    final (a, b) = _view;
    return a + (x / width * (b - a)).round();
  }

  /// Time of the gap before word [k] of the combined list.
  static int _gapUs(List<EditWord> words, int k) => (words[k - 1].endUs + words[k].startUs) ~/ 2;

  _Grip? _hit(double x, double width) {
    const slop = 7.0;
    final s = _sent;
    for (var g = 0; g + 1 < s.groups.length; g++) {
      final bx = _x(_gapUs([s.groups[g].last, s.groups[g + 1].first], 1), width);
      if ((x - bx).abs() <= slop) return _BoundaryGrip(g);
    }
    if ((x - _x(s.startUs, width)).abs() <= slop) return const _TrimGrip(true);
    if ((x - _x(s.endUs, width)).abs() <= slop) return const _TrimGrip(false);
    return null;
  }

  /// Where a boundary drag would land: (count of words in the left group, time).
  (int, int) _snap(int group, double x, double width) {
    final both = [..._sent.groups[group], ..._sent.groups[group + 1]];
    final t = _t(x, width);
    var best = 1, bestD = 1 << 62;
    for (var k = 1; k < both.length; k++) {
      final d = (_gapUs(both, k) - t).abs();
      if (d < bestD) {
        bestD = d;
        best = k;
      }
    }
    return (best, _gapUs(both, best));
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        int? ghost;
        final grip = _grip, dx = _dragX;
        if (grip != null && dx != null) {
          ghost = switch (grip) {
            _BoundaryGrip(:final group) => _snap(group, dx, width).$2,
            _TrimGrip() => _t(dx, width),
          };
        }
        final cursor = switch (_grip ?? _hover) {
          null => SystemMouseCursors.click,
          _ => SystemMouseCursors.resizeColumn,
        };
        return Semantics(
          label:
              'Waveform of sentence ${widget.sentence + 1}, ${_sent.groups.length} groups. '
              'Use the transcript below to split or merge groups with the keyboard.',
          child: MouseRegion(
            cursor: cursor,
            onHover: (e) {
              final h = _hit(e.localPosition.dx, width);
              if (h != _hover) setState(() => _hover = h);
            },
            onExit: (_) => setState(() => _hover = null),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) {
                final h = _hit(d.localPosition.dx, width);
                if (h != null) {
                  setState(() {
                    _grip = h;
                    _dragX = d.localPosition.dx;
                  });
                }
              },
              onHorizontalDragUpdate: (d) {
                if (_grip != null) setState(() => _dragX = d.localPosition.dx.clamp(0, width));
              },
              onHorizontalDragEnd: (_) => _commit(width),
              onHorizontalDragCancel: () => setState(_release),
              onTapUp: (d) {
                final t = _t(d.localPosition.dx, width);
                final hit = widget.doc.wordAt(widget.sentence, t);
                if (hit != null) widget.onSelectWord(hit.$1, hit.$2);
              },
              onDoubleTapDown: (d) {
                final t = _t(d.localPosition.dx, width);
                final hit = widget.doc.wordAt(widget.sentence, t);
                if (hit != null) {
                  final w = _sent.groups[hit.$1][hit.$2];
                  widget.onPlay(w.startUs, w.endUs);
                } else {
                  widget.onPlay(t, _sent.endUs);
                }
              },
              child: CustomPaint(
                size: Size(width, c.maxHeight),
                painter: _WaveformPainter(
                  doc: widget.doc,
                  sentence: widget.sentence,
                  waveform: widget.waveform,
                  view: _view,
                  selected: widget.selectedWord,
                  playheadUs: widget.playheadUs,
                  cutUs: widget.cutUs,
                  ghostUs: ghost,
                  activeGrip: _grip ?? _hover,
                  wave: p.textTertiary,
                  waveActive: p.textSecondary,
                  band: p.referenceSoft,
                  bandAlt: p.surface2,
                  line: p.reference,
                  trim: p.learner,
                  caution: p.caution,
                  text: p.textPrimary,
                  textDim: p.textTertiary,
                  lane: p.surface1,
                  labelStyle: echo.text.caption,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _release() {
    _grip = null;
    _dragX = null;
  }

  void _commit(double width) {
    final grip = _grip, dx = _dragX;
    setState(_release);
    if (grip == null || dx == null) return;
    switch (grip) {
      case _BoundaryGrip(:final group):
        final (count, _) = _snap(group, dx, width);
        widget.onMoveBoundary(group, count);
      case _TrimGrip(:final start):
        widget.onTrim(start, _t(dx, width));
    }
    HapticFeedback.selectionClick();
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.doc,
    required this.sentence,
    required this.waveform,
    required this.view,
    required this.selected,
    required this.playheadUs,
    required this.cutUs,
    required this.ghostUs,
    required this.activeGrip,
    required this.wave,
    required this.waveActive,
    required this.band,
    required this.bandAlt,
    required this.line,
    required this.trim,
    required this.caution,
    required this.text,
    required this.textDim,
    required this.lane,
    required this.labelStyle,
  });

  final LessonDocument doc;
  final int sentence;
  final Waveform? waveform;
  final (int, int) view;
  final (int, int)? selected;
  final int? playheadUs, cutUs, ghostUs;
  final _Grip? activeGrip;
  final Color wave, waveActive, band, bandAlt, line, trim, caution, text, textDim, lane;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final (a, b) = view;
    final span = math.max(1, b - a);
    double x(int us) => (us - a) / span * size.width;
    final waveH = size.height - WaveformEditor.labelLane;
    final mid = waveH / 2;
    final sent = doc.sentences[sentence];

    // Group bands.
    for (var g = 0; g < sent.groups.length; g++) {
      final grp = sent.groups[g];
      canvas.drawRect(Rect.fromLTRB(x(grp.first.startUs), 0, x(grp.last.endUs), waveH), Paint()..color = g.isEven ? band : bandAlt.withValues(alpha: 0.9));
    }

    // Envelope, one column per pixel; brighter inside the sentence.
    final w = waveform;
    if (w != null) {
      final dim = Paint()..color = wave;
      final lit = Paint()..color = waveActive;
      final perPx = span / size.width;
      for (var px = 0.0; px < size.width; px += 1) {
        final t0 = a + (px * perPx).round(), t1 = a + ((px + 1) * perPx).round();
        final i0 = (t0 ~/ w.bucketUs).clamp(0, w.length), i1 = math.max(i0 + 1, (t1 ~/ w.bucketUs)).clamp(0, w.length);
        var lo = 0.0, hi = 0.0;
        for (var i = i0; i < i1; i++) {
          lo = math.min(lo, w.min[i]);
          hi = math.max(hi, w.max[i]);
        }
        final inside = t0 >= sent.startUs && t0 < sent.endUs;
        final top = mid - hi * mid * 0.92, bottom = mid - lo * mid * 0.92;
        canvas.drawRect(Rect.fromLTRB(px, top, px + 1, math.max(bottom, top + 1)), inside ? lit : dim);
      }
    }

    // Word lane.
    canvas.drawRect(Rect.fromLTRB(0, waveH, size.width, size.height), Paint()..color = lane);
    final flat = [for (final grp in sent.groups) ...grp];
    // Where each label row is taken up to, left to right.
    final rowEnd = [double.negativeInfinity, double.negativeInfinity];
    const labelGap = 6.0;
    var k = -1;
    for (var g = 0; g < sent.groups.length; g++) {
      for (var i = 0; i < sent.groups[g].length; i++) {
        final word = sent.groups[g][i];
        k++;
        final l = x(word.startUs), r = x(word.endUs);
        // A label may also use half the silence on each side; neighbouring
        // slots never overlap.
        final slotL = k == 0 ? l : math.min(l, x((flat[k - 1].endUs + word.startUs) ~/ 2));
        final slotR = k == flat.length - 1 ? r : math.max(r, x((word.endUs + flat[k + 1].startUs) ~/ 2));
        final isSel = selected == (g, i);
        if (isSel) {
          canvas.drawRect(Rect.fromLTRB(l, 0, r, size.height), Paint()..color = line.withValues(alpha: 0.12));
          canvas.drawRect(Rect.fromLTRB(l, waveH, r, size.height), Paint()..color = line.withValues(alpha: 0.25));
        }
        canvas.drawLine(Offset(l, waveH + 4), Offset(l, size.height - 4), Paint()..color = textDim.withValues(alpha: 0.4));
        final style = labelStyle.copyWith(color: isSel ? text : text.withValues(alpha: 0.85));
        TextPainter painter(double maxWidth) => TextPainter(
          text: TextSpan(text: word.text, style: style),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: math.max(0, maxWidth));
        // The whole word, centred under it, on the first row it fits on.
        final full = painter(double.infinity);
        final centred = ((l + r - full.width) / 2).clamp(2.0, math.max(2.0, size.width - 2 - full.width)).toDouble();
        var row = rowEnd.indexWhere((end) => centred >= end + labelGap);
        TextPainter? tp = full;
        var tx = centred;
        if (row < 0) {
          // No room on either row: shorten it on the row with more space.
          row = rowEnd[0] <= rowEnd[1] ? 0 : 1;
          final from = math.max(slotL + 2, rowEnd[row] + labelGap);
          tp = painter(slotR - 2 - from);
          tx = from;
          // Even "…" can be wider than the space left (TextPainter keeps one
          // glyph); then show no label rather than overprint the neighbour.
          // The selected word is named under the toolbar.
          if (tp.width > slotR - 2 - from) tp = null;
        }
        final ty = waveH + 2 + row * WaveformEditor.labelRow + (WaveformEditor.labelRow - full.height) / 2;
        if (tp != null) {
          tp.paint(canvas, Offset(tx, ty));
          rowEnd[row] = tx + tp.width;
        }
        // A word to check is underlined where its label is.
        if (word.uncertain) {
          final (ua, ub) = tp == null ? (l + 2, r - 2) : (tx, tx + tp.width);
          _wavy(canvas, ua, ub, ty + full.height + 1, caution);
        }
      }
    }

    // Group boundaries.
    for (var g = 0; g + 1 < sent.groups.length; g++) {
      final t = (sent.groups[g].last.endUs + sent.groups[g + 1].first.startUs) ~/ 2;
      final hot = activeGrip is _BoundaryGrip && (activeGrip as _BoundaryGrip).group == g;
      _handle(canvas, x(t), waveH, line, hot ? 3 : 2, knob: true);
    }
    // Trim edges.
    final hotStart = activeGrip is _TrimGrip && (activeGrip as _TrimGrip).start;
    final hotEnd = activeGrip is _TrimGrip && !(activeGrip as _TrimGrip).start;
    _bracket(canvas, x(sent.startUs), waveH, trim, left: true, hot: hotStart);
    _bracket(canvas, x(sent.endUs), waveH, trim, left: false, hot: hotEnd);

    if (cutUs != null && cutUs! >= a && cutUs! <= b) {
      final cx = x(cutUs!);
      final dash = Paint()
        ..color = line.withValues(alpha: 0.6)
        ..strokeWidth = 1;
      for (var y = 0.0; y < waveH; y += 6) {
        canvas.drawLine(Offset(cx, y), Offset(cx, y + 3), dash);
      }
    }
    if (ghostUs != null) _handle(canvas, x(ghostUs!), size.height, text, 2, knob: false);
    if (playheadUs != null && playheadUs! >= a && playheadUs! <= b) {
      canvas.drawLine(
        Offset(x(playheadUs!), 0),
        Offset(x(playheadUs!), size.height),
        Paint()
          ..color = text
          ..strokeWidth = 1.5,
      );
    }
  }

  void _handle(Canvas canvas, double x, double h, Color c, double width, {required bool knob}) {
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, h),
      Paint()
        ..color = c
        ..strokeWidth = width,
    );
    if (knob) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 9), width: 8, height: 16), const Radius.circular(3)), Paint()..color = c);
    }
  }

  void _bracket(Canvas canvas, double x, double h, Color c, {required bool left, required bool hot}) {
    final paint = Paint()
      ..color = c
      ..strokeWidth = hot ? 3 : 2
      ..style = PaintingStyle.stroke;
    final dir = left ? 1.0 : -1.0;
    canvas.drawPath(
      Path()
        ..moveTo(x + 6 * dir, 1)
        ..lineTo(x, 1)
        ..lineTo(x, h - 1)
        ..lineTo(x + 6 * dir, h - 1),
      paint,
    );
  }

  void _wavy(Canvas canvas, double l, double r, double y, Color c) {
    if (r <= l) return;
    final path = Path()..moveTo(l, y);
    var up = true;
    for (var px = l; px < r; px += 2) {
      path.lineTo(math.min(px + 2, r), y + (up ? -1.2 : 1.2));
      up = !up;
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      !identical(old.doc, doc) ||
      old.sentence != sentence ||
      old.waveform != waveform ||
      old.view != view ||
      old.selected != selected ||
      old.playheadUs != playheadUs ||
      old.cutUs != cutUs ||
      old.ghostUs != ghostUs ||
      old.activeGrip != activeGrip ||
      old.line != line ||
      old.text != text;
}
