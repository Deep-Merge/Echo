import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:echo_native/echo_native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/destinations.dart';
import '../new_lesson/new_lesson_dialog.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../platform/reference_slot.dart';
import 'spike_colors.dart';
import 'contour_painter.dart';

/// M0 feasibility screen (Windows desktop): one real phrase, a shared
/// timebase and a pitch prototype. Record, play, extract and plot.
/// No scores and no placeholder data.
/// What the lab's engine (miniaudio) decodes itself.
const labExtensions = {'wav', 'mp3', 'flac'};

class SpikePage extends StatefulWidget {
  const SpikePage({
    super.key,
    required this.engineError,
    this.events = const Stream.empty(),
  });

  /// Non-null when the audio engine failed to start.
  final String? engineError;

  /// Engine events (auto stop, speech start/end, playback finished).
  final Stream<EngineEvent> events;

  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SlotState {
  PitchTrack? track;
  SlotAnalysis? analysis;
  QualityReport? quality;
  int prerollUs = 0;
  int durationUs = 0;
  int? analysisMs;
  String? savedPath;
  String? source;

  /// The file this audio came from, when it was loaded rather than recorded.
  String? filePath;
}

/// A long-running step on one slot, shown with live progress.
class _Task {
  _Task(this.slot, this.label);
  final Slot slot;
  String label;

  /// null: not started; -1: running, length unknown; else 0..1.
  double? fraction;
  final watch = Stopwatch()..start();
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
  _Task? _task;
  Timer? _taskTimer;

  /// Runs [body] while showing [label] and the engine's progress for [slot].
  Future<T> _withProgress<T>(Slot slot, String label, double? Function() poll, Future<T> Function() body) async {
    final task = _task ??= _Task(slot, label);
    task.label = label;
    task.fraction = null;
    _taskTimer ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
      final t = _task;
      if (t == null || !mounted) return;
      final f = poll();
      if (f != null && f != t.fraction) setState(() => t.fraction = f);
    });
    setState(() {});
    try {
      return await body();
    } finally {
      task.fraction = 1;
    }
  }

  void _endTask() {
    _taskTimer?.cancel();
    _taskTimer = null;
    if (mounted) setState(() => _task = null);
  }

  // D2 transport.
  double _speed = 1.0;
  bool _loop = false;
  bool _autoStop = true;
  String? _captureStatus;
  StreamSubscription<EngineEvent>? _events;

  bool get _ready => widget.engineError == null;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _message = widget.engineError;
    _events = widget.events.listen(_onEvent);
    if (_ready) _speed = _engine.speed;
  }

  @override
  void dispose() {
    _taskTimer?.cancel();
    _events?.cancel();
    _ticker.dispose();
    if (_ready) _engine.speed = 1.0;
    super.dispose();
  }

  void _onEvent(EngineEvent e) {
    if (!mounted) return;
    switch (e.type) {
      case EngineEventType.speechStart when _recording != null:
        setState(() => _captureStatus = 'Hearing you');
      case EngineEventType.speechEnd when _recording != null:
        setState(() => _captureStatus = 'Finished speaking');
      case EngineEventType.captureAutoStopped || EngineEventType.captureLimit
          when _recording != null:
        _toggleRecord(_recording!);
      case EngineEventType.deviceLost
          when e.kind == DeviceKind.input && _recording != null:
        _toggleRecord(_recording!);
      default:
        break;
    }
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
    final position = _engine.position();
    final pos = position.positionUs;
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
      _cursorSlot = position.slot;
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
    final SlotAnalysis analysis;
    try {
      analysis = await _withProgress(slot, 'Analyzing pitch and rhythm', () => _engine.analysisProgress(slot), () => _engine.analyzeFull(slot));
    } finally {
      _endTask();
    }
    final track = analysis.pitch;
    sw.stop();
    setState(() {
      s.track = track;
      s.analysis = analysis;
      s.quality = _engine.quality(slot);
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
    const group = XTypeGroup(label: 'Audio and video', extensions: importExtensions);
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;
    // The lab's engine reads WAV, MP3 and FLAC only; anything else (MP4,
    // M4A, ...) goes to the lesson import, which decodes it in the worker.
    if (!labExtensions.contains(p.extension(file.path).toLowerCase().replaceFirst('.', ''))) {
      if (mounted) await showNewLessonDialog(context, file: file.path);
      return;
    }
    try {
      ReferenceSlot.forget(); // the lab's file replaces any lesson's
      await _withProgress(Slot.reference, 'Decoding ${file.name}', () => _engine.loadProgress(Slot.reference),
          () => _engine.loadFileAsync(Slot.reference, file.path));
    } catch (_) {
      _endTask();
      rethrow;
    }
    _slots[Slot.reference]!
      ..source = file.name
      ..filePath = file.path
      ..savedPath = null;
    await _analyze(Slot.reference);
  });

  Future<void> _toggleRecord(Slot slot) => _guard(() async {
    if (_recording == slot) {
      _recording = null;
      final prerollUs = _engine.capturePrerollUs;
      _engine.stopCapture();
      _slots[slot]!.prerollUs = prerollUs;
      setState(() => _captureStatus = null);
      _ticker.stop();
      setState(() => _level = 0);
      final s = _slots[slot]!
        ..source = 'Microphone'
        ..filePath = null;
      s.savedPath = await _save(slot);
      await _analyze(slot);
      return;
    }
    if (_recording != null) return;
    _engine.startCapture(slot, autoStop: _autoStop);
    setState(() {
      _captureStatus = _autoStop ? 'Waiting for speech' : null;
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
      if (_loop) {
        _engine.loop(slot, startUs, _slots[slot]!.durationUs, gapUs: 300000);
      } else {
        _engine.play(slot, startUs: startUs);
      }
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
              _transport(),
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
      referenceNuclei: _slots[Slot.reference]!.analysis?.nuclei ?? const [],
      takeNuclei: _slots[Slot.take]!.analysis?.nuclei ?? const [],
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
                  : 'Dots are syllables (large = stressed) · Click the graph to play from that point · '
                        'Space play/stop · R record mine · Esc stop',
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
                if (isRec && _captureStatus != null)
                  Pill(_captureStatus!, tone: Tone.learner, dot: true),
                OutlinedButton.icon(
                  onPressed: _ready && _recording == null && s.durationUs > 0
                      ? () => _play(slot)
                      : null,
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Play'),
                ),
                if (s.filePath != null && !_busy)
                  OutlinedButton.icon(
                    onPressed: () => _makeLesson(s.filePath!),
                    icon: const Icon(Icons.format_list_bulleted, size: 18),
                    label: const Text('Make a lesson from this file'),
                  ),
              ],
            ),
            if (_task case final task? when task.slot == slot) ...[
              const SizedBox(height: 12),
              _taskProgress(task, color),
            ],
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
                    if (s.analysis != null) Text(_prosodyLine(s.analysis!)),
                    if (s.prerollUs > 0)
                      Text(
                        'Includes ${s.prerollUs ~/ 1000} ms pre-roll before you pressed Record',
                      ),
                    if (s.quality != null) ...[
                      const SizedBox(height: 6),
                      _qualityLine(s.quality!),
                    ],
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

  /// The Audio lab only measures pitch. Cutting a recording into sentences
  /// (transcribe, align, group) is the lesson import, so hand the file there.
  void _makeLesson(String path) {
    _engine.stop();
    context.go(Destination.library.path);
    showNewLessonDialog(context, file: path);
  }

  Widget _taskProgress(_Task task, Color color) {
    final f = task.fraction;
    final known = f != null && f >= 0;
    final secs = (task.watch.elapsedMilliseconds / 1000).toStringAsFixed(0);
    return Semantics(
      label: task.label,
      value: known ? '${(f * 100).round()} percent' : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(task.label, overflow: TextOverflow.ellipsis)),
              Text(
                known ? '${(f * 100).floor()} %  ·  $secs s' : '$secs s',
                style: const TextStyle(color: EchoColors.muted, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: known ? f : null,
            color: color,
            backgroundColor: EchoColors.grid,
          ),
        ],
      ),
    );
  }

  String _prosodyLine(SlotAnalysis a) {
    final stressed = a.nuclei.where((n) => n.prominent).length;
    final pauses = a.pauses.isEmpty
        ? 'no pauses'
        : '${a.pauses.length} pause${a.pauses.length == 1 ? '' : 's'} '
              '(${a.pauses.map((p) => '${p.durationUs ~/ 1000} ms').join(', ')})';
    return '${a.nuclei.length} syllables, $stressed stressed · $pauses · '
        '${a.speakingRate.toStringAsFixed(1)} syl/s · range ${a.pitchRangeSt.toStringAsFixed(1)} st';
  }

  Widget _qualityLine(QualityReport q) {
    final detail =
        'peak ${q.peakDbfs.toStringAsFixed(0)} dBFS · speech ${q.speechLevelDb.toStringAsFixed(0)} dB · '
        'room ${q.noiseFloorDb.toStringAsFixed(0)} dB · SNR ${q.snrDb.toStringAsFixed(0)} dB';
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (q.passes)
          const Pill('Quality OK', tone: Tone.success, dot: true)
        else
          for (final f in q.flags) Pill(f.label, tone: Tone.caution, dot: true),
        Text(detail),
      ],
    );
  }

  Widget _transport() {
    final hasRef = _slots[Slot.reference]!.durationUs > 0;
    final hasTake = _slots[Slot.take]!.durationUs > 0;
    final echo = context.echo;
    Widget labelled(String label, Widget child) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: echo.text.label),
        const SizedBox(width: 10),
        child,
      ],
    );
    return Panel(
      child: Wrap(
        spacing: 28,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          labelled(
            'Speed',
            SegmentedControl<double>(
              segments: const [0.5, 0.75, 1.0, 1.25],
              value: _speed,
              labelBuilder: (v) => '${v == 1.0 ? '1' : v}×',
              onChanged: _ready
                  ? (v) {
                      _engine.speed = v;
                      setState(() => _speed = v);
                    }
                  : null,
            ),
          ),
          labelled(
            'Loop',
            EchoSwitch(
              label: 'Loop playback',
              value: _loop,
              onChanged: (v) => setState(() => _loop = v),
            ),
          ),
          labelled(
            'Auto-stop after speech',
            EchoSwitch(
              label: 'Auto-stop recording',
              value: _autoStop,
              onChanged: (v) => setState(() => _autoStop = v),
            ),
          ),
          EchoButton(
            label: 'Alternate original and mine',
            icon: Icons.compare_arrows,
            size: EchoButtonSize.small,
            onPressed: _ready && hasRef && hasTake && _recording == null
                ? () {
                    try {
                      _engine.playPlan(
                        [
                          const PlayItem(Slot.reference),
                          const PlayItem(Slot.take),
                        ],
                        repeats: _loop ? 0 : 2,
                        gapUs: 400000,
                      );
                      _startTicker();
                    } on EchoException catch (e) {
                      setState(() => _message = e.message);
                    }
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _diagnostics() {
    final latency = _ready
        ? '${(_engine.outputLatencyUs / 1000).toStringAsFixed(1)} ms'
        : '—';
    return Text(
      'Engine: 48 kHz mono playback/capture · 16 kHz analysis · 300 ms pre-roll · '
      'output latency $latency in the cursor (measure it in Settings → Audio).',
      style: const TextStyle(color: EchoColors.muted, fontSize: 12),
    );
  }
}
