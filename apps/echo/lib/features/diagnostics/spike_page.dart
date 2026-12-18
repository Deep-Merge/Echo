import 'dart:io';
import 'dart:math' as math;

import 'package:echo_native/echo_native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'spike_colors.dart';
import 'contour_painter.dart';

/// M0 feasibility screen (Windows desktop): one real phrase, a shared
/// timebase and a pitch prototype. Record, play, extract and plot.
/// No scores and no placeholder data.
class SpikePage extends StatefulWidget {
  const SpikePage({super.key, required this.engineError});

  /// Non-null when the audio engine failed to start.
  final String? engineError;

  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SlotState {
  PitchTrack? track;
  int durationUs = 0;
  int? analysisMs;
  String? savedPath;
  String? source;
}

class _SpikePageState extends State<SpikePage>
    with SingleTickerProviderStateMixin {
  final _engine = EchoEngine.instance;
  final _slots = {Slot.reference: _SlotState(), Slot.take: _SlotState()};
  late final Ticker _ticker;

  Slot? _recording;
  double _level = 0;
  int _recordedUs = 0;
  int? _cursorUs;
  Slot? _cursorSlot;
  String? _message;
  bool _busy = false;

  bool get _ready => widget.engineError == null;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _message = widget.engineError;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // Follows the native clock once per frame while audio is active.
  void _onTick(Duration _) {
    if (_recording != null) {
      setState(() {
        _level = math.max(_engine.takeCapturePeak(), _level * 0.85);
        _recordedUs = _engine.captureElapsedUs;
      });
      return;
    }
    final pos = _engine.positionUs;
    if (pos == null) {
      _ticker.stop();
      setState(() {
        _cursorUs = null;
        _cursorSlot = null;
      });
      return;
    }
    setState(() {
      _cursorUs = pos;
      _cursorSlot = _engine.playingSlot;
    });
  }

  void _startTicker() {
    if (!_ticker.isActive) _ticker.start();
  }

  Future<void> _guard(Future<void> Function() body) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await body();
    } on EchoException catch (e) {
      setState(() => _message = e.message);
    } catch (e) {
      setState(() => _message = 'Unexpected error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _analyze(Slot slot) async {
    final s = _slots[slot]!;
    final sw = Stopwatch()..start();
    final track = await _engine.analyze(slot);
    sw.stop();
    setState(() {
      s.track = track;
      s.durationUs = _engine.durationUs(slot);
      s.analysisMs = sw.elapsedMilliseconds;
      if (track.voicedFraction == 0) {
        _message =
            'No voiced speech was found in this recording. '
            'Check the microphone level and try again.';
      }
    });
  }

  Future<void> _loadReference() => _guard(() async {
    const group = XTypeGroup(
      label: 'Audio',
      extensions: ['wav', 'mp3', 'flac'],
    );
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;
    _engine.loadFile(Slot.reference, file.path);
    _slots[Slot.reference]!
      ..source = file.name
      ..savedPath = null;
    await _analyze(Slot.reference);
  });

  Future<void> _toggleRecord(Slot slot) => _guard(() async {
    if (_recording == slot) {
      _recording = null;
      _engine.stopCapture();
      _ticker.stop();
      setState(() => _level = 0);
      final s = _slots[slot]!..source = 'Microphone';
      s.savedPath = await _save(slot);
      await _analyze(slot);
      return;
    }
    if (_recording != null) return;
    _engine.startCapture(slot);
    setState(() {
      _recording = slot;
      _recordedUs = 0;
      _cursorUs = null;
    });
    _startTicker();
  });

  // Attempts are kept locally: %APPDATA%\dev.echo\echo\takes\*.wav
  Future<String> _save(Slot slot) async {
    final sep = Platform.pathSeparator;
    final dir = Directory(
      '${(await getApplicationSupportDirectory()).path}${sep}takes',
    );
    await dir.create(recursive: true);
    final stamp = DateTime.now().toIso8601String().replaceAll(
      RegExp(r'[:.]'),
      '-',
    );
    final path = '${dir.path}$sep${slot.name}_$stamp.wav';
    _engine.saveWav(slot, path);
    return path;
  }

  void _play(Slot slot, {int startUs = 0}) {
    try {
      _engine.play(slot, startUs: startUs);
      _startTicker();
    } on EchoException catch (e) {
      setState(() => _message = e.message);
    }
  }

  void _onSpace() {
    if (!_ready || _recording != null) return;
    if (_engine.isPlaying) {
      _engine.stop();
      return;
    }
    final slot = _slots[Slot.reference]!.durationUs > 0
        ? Slot.reference
        : (_slots[Slot.take]!.durationUs > 0 ? Slot.take : null);
    if (slot != null) _play(slot);
  }

  int get _spanUs => math.max(
    _slots[Slot.reference]!.durationUs,
    math.max(_slots[Slot.take]!.durationUs, 1000000),
  );

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): _onSpace,
        const SingleActivator(LogicalKeyboardKey.keyR): () {
          if (_ready && !_busy) _toggleRecord(Slot.take);
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_engine.isPlaying) _engine.stop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              _graphCard(),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _slotPanel(
                      Slot.reference,
                      'Reference',
                      EchoColors.reference,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _slotPanel(Slot.take, 'Mine', EchoColors.learner),
                  ),
                ],
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  style: const TextStyle(color: EchoColors.learner),
                ),
              ],
              const SizedBox(height: 12),
              _diagnostics(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _graphCard() {
    final ref = _slots[Slot.reference]!.track;
    final take = _slots[Slot.take]!.track;
    final painter = ContourPainter(
      reference: ref,
      take: take,
      spanUs: _spanUs,
      cursorUs: _cursorUs,
      cursorSlot: _cursorSlot,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Timing view',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                const Text(
                  "actual seconds · semitones relative to each voice's own median",
                  style: TextStyle(color: EchoColors.muted, fontSize: 12),
                ),
                const Spacer(),
                _legend('Reference', EchoColors.reference, dashed: false),
                const SizedBox(width: 16),
                _legend('Mine', EchoColors.learner, dashed: true),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 260,
              child: LayoutBuilder(
                builder: (context, c) => GestureDetector(
                  onTapUp: (d) {
                    final slot = ref != null
                        ? Slot.reference
                        : (take != null ? Slot.take : null);
                    if (slot == null || _recording != null) return;
                    final t = painter
                        .axisFor(c.biggest)
                        .timeAt(d.localPosition.dx);
                    _play(slot, startUs: t.clamp(0, _slots[slot]!.durationUs));
                  },
                  child: CustomPaint(size: c.biggest, painter: painter),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ref == null && take == null
                  ? 'Load or record a reference phrase (2–6 seconds), then record yourself saying it.'
                  : 'Click the graph to play from that point · Space play/stop · R record mine · Esc stop',
              style: const TextStyle(color: EchoColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(String label, Color color, {required bool dashed}) => Row(
    children: [
      SizedBox(
        width: 22,
        child: dashed
            ? Row(
                children: [
                  Container(width: 8, height: 3, color: color),
                  const SizedBox(width: 4),
                  Container(width: 8, height: 3, color: color),
                ],
              )
            : Container(height: 3, color: color),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );

  Widget _slotPanel(Slot slot, String title, Color color) {
    final s = _slots[slot]!;
    final isRec = _recording == slot;
    final canAct = _ready && !_busy && (_recording == null || isRec);
    final t = s.track;
    String fmtUs(int us) => '${(us / 1e6).toStringAsFixed(2)} s';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                if (s.source != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.source!,
                      style: const TextStyle(color: EchoColors.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (slot == Slot.reference)
                  OutlinedButton.icon(
                    onPressed: canAct && !isRec ? _loadReference : null,
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: const Text('Load file'),
                  ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: isRec ? EchoColors.recording : color,
                    foregroundColor: EchoColors.background,
                  ),
                  onPressed: canAct ? () => _toggleRecord(slot) : null,
                  icon: Icon(isRec ? Icons.stop : Icons.mic, size: 18),
                  label: Text(isRec ? 'Stop  ${fmtUs(_recordedUs)}' : 'Record'),
                ),
                OutlinedButton.icon(
                  onPressed: _ready && _recording == null && s.durationUs > 0
                      ? () => _play(slot)
                      : null,
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Play'),
                ),
              ],
            ),
            if (isRec) ...[
              const SizedBox(height: 10),
              Semantics(
                label: 'Input level',
                value: '${(_level * 100).round()} percent',
                child: LinearProgressIndicator(
                  value: _level.clamp(0, 1),
                  color: _level > 0.98 ? EchoColors.recording : color,
                  backgroundColor: EchoColors.grid,
                ),
              ),
              if (_level > 0.98)
                const Text(
                  'Clipping: move back from the microphone.',
                  style: TextStyle(color: EchoColors.recording, fontSize: 12),
                ),
            ],
            const SizedBox(height: 12),
            if (t != null)
              DefaultTextStyle(
                style: const TextStyle(
                  color: EchoColors.muted,
                  fontSize: 13,
                  height: 1.5,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Duration ${fmtUs(s.durationUs)}'),
                    Text(
                      t.medianHz > 0
                          ? 'Median pitch ${t.medianHz.toStringAsFixed(1)} Hz (0 st on the graph)'
                          : 'Median pitch: not enough voiced speech',
                    ),
                    Text(
                      'Voiced ${(t.voicedFraction * 100).toStringAsFixed(0)}% of frames · '
                      '${t.length} frames @ ${t.hopUs ~/ 1000} ms',
                    ),
                    Text('Analysis ${s.analysisMs} ms'),
                    if (s.savedPath != null)
                      SelectableText('Saved ${s.savedPath}'),
                  ],
                ),
              )
            else
              const Text(
                'No audio yet',
                style: TextStyle(color: EchoColors.muted),
              ),
          ],
        ),
      ),
    );
  }

  Widget _diagnostics() {
    final latency = _ready
        ? '${(_engine.outputLatencyUs / 1000).toStringAsFixed(1)} ms'
        : '—';
    return Text(
      'Engine: 48 kHz mono playback/capture · 16 kHz analysis · output buffer latency '
      'estimate $latency (compensated in the cursor; true end-to-end latency still needs '
      'a loopback measurement).',
      style: const TextStyle(color: EchoColors.muted, fontSize: 12),
    );
  }
}
