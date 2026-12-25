import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as paths;

import '../../app/destinations.dart';
import '../../data/database_provider.dart';
import '../../data/jobs/job_runner.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../platform/worker/worker_client.dart';
import '../../platform/worker/worker_provider.dart';
import '../library/library_page.dart' show editorPath;
import '../studio/studio_page.dart' show studioPath;
import 'conversation_page.dart' show conversationPath;
import 'idiom_set_page.dart' show idiomSetPath;

/// Extensions the importer accepts (anything FFmpeg decodes with an audio track).
const importExtensions = <String>['wav', 'mp3', 'm4a', 'aac', 'flac', 'ogg', 'opus', 'wma', 'mp4', 'm4v', 'mov', 'mkv', 'webm', 'avi'];

bool isImportable(String path) => importExtensions.contains(paths.extension(path).replaceFirst('.', '').toLowerCase());

/// Opens the New lesson dialog. [file] preselects a file (drag-and-drop).
/// Returns the new lesson id when an import was started.
Future<String?> showNewLessonDialog(BuildContext context, {String? file}) {
  final echo = context.echo;
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close new lesson',
    barrierColor: echo.palette.scrim,
    transitionDuration: echo.motion(Motion.medium),
    pageBuilder: (context, _, _) => NewLessonDialog(initialFile: file),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Motion.standard);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(curved), child: child),
      );
    },
  );
}

enum NewLessonTab { file, script, record, pack }

/// What the worker found in a chosen file.
class ProbedFile {
  const ProbedFile({required this.path, required this.bytes, this.duration, this.format, this.codec, this.hasVideo = false, this.sampleRate, this.channels, this.audioBitRate});

  factory ProbedFile.fromJson(String path, int bytes, Map<String, dynamic> j) => ProbedFile(
    path: path,
    bytes: bytes,
    duration: (j['duration'] as num?)?.toDouble(),
    format: j['format'] as String?,
    codec: j['codec'] as String?,
    hasVideo: j['has_video'] == true,
    sampleRate: (j['sample_rate'] as num?)?.toInt(),
    channels: (j['channels'] as num?)?.toInt(),
    audioBitRate: (j['audio_bit_rate'] as num?)?.toInt(),
  );

  final String path;
  final int bytes;
  final double? duration;
  final String? format;
  final String? codec;
  final bool hasVideo;
  final int? sampleRate;
  final int? channels;

  /// Bits per second of the audio track, when the file says.
  final int? audioBitRate;

  /// What Echo keeps of the file: all of an audio file, only the audio
  /// track of a video.
  int get storedBytes {
    final rate = audioBitRate, d = duration;
    if (!hasVideo || rate == null || rate <= 0 || d == null) return bytes;
    return (rate / 8 * d).round().clamp(0, bytes);
  }

  /// The stored copy, the 16 kHz mono working audio and the pitch track.
  int get storageBytes => storedBytes + ((duration ?? 0) * (32000 + 2000)).round();
}

class NewLessonDialog extends ConsumerStatefulWidget {
  const NewLessonDialog({super.key, this.initialFile});
  final String? initialFile;

  @override
  ConsumerState<NewLessonDialog> createState() => _NewLessonDialogState();
}

class _NewLessonDialogState extends ConsumerState<NewLessonDialog> {
  NewLessonTab _tab = NewLessonTab.file;
  final _title = TextEditingController();
  String? _path;
  ProbedFile? _probe;
  WorkerException? _error;

  /// A lesson already made from the chosen file.
  ({String id, String title, bool needsReview})? _existing;
  bool _probing = false;
  bool _starting = false;
  int _probeToken = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialFile != null) unawaited(_choose(widget.initialFile!));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await openFile(
      acceptedTypeGroups: const [XTypeGroup(label: 'Audio and video', extensions: importExtensions)],
    );
    if (file != null) await _choose(file.path);
  }

  Future<void> _choose(String path) async {
    final token = ++_probeToken;
    setState(() {
      _path = path;
      _probe = null;
      _error = null;
      _existing = null;
      _probing = true;
      if (_title.text.trim().isEmpty || _title.text == _defaultTitle(_previousPath)) _title.text = _defaultTitle(path);
      _previousPath = path;
    });
    try {
      if (!isImportable(path)) {
        throw WorkerException(
          'decode_failed',
          'Echo can\'t open ${paths.extension(path).isEmpty ? 'this file' : '${paths.extension(path)} files'}.',
          'Choose an audio or video file: ${importExtensions.take(8).join(', ')}…',
        );
      }
      final bytes = await File(path).length();
      final worker = ref.read(workerClientProvider);
      if (worker == null) {
        throw const WorkerException('worker_unavailable', 'Echo\'s speech worker isn\'t installed.', 'Reinstall Echo, or set up workers/echo_worker/.venv for development.');
      }
      final info = await worker.call('media.probe', {'path': path});
      if (!mounted || token != _probeToken) return;
      final existing = await lessonFromSource(ref.read(databaseProvider), path);
      if (!mounted || token != _probeToken) return;
      setState(() {
        _probe = ProbedFile.fromJson(path, bytes, info);
        _existing = existing;
      });
    } on WorkerException catch (e) {
      if (mounted && token == _probeToken) setState(() => _error = e);
    } on FileSystemException catch (e) {
      if (mounted && token == _probeToken) setState(() => _error = WorkerException('decode_failed', 'Echo can\'t read this file.', e.osError?.message ?? e.message));
    } finally {
      if (mounted && token == _probeToken) setState(() => _probing = false);
    }
  }

  String? _previousPath;

  static String _defaultTitle(String? path) {
    if (path == null) return '';
    final stem = paths.basenameWithoutExtension(path).replaceAll(RegExp(r'[_\-.]+'), ' ').trim();
    return stem.isEmpty ? 'New lesson' : stem[0].toUpperCase() + stem.substring(1);
  }

  Future<void> _start() async {
    final probe = _probe;
    if (probe == null || _starting) return;
    setState(() => _starting = true);
    final title = _title.text.trim().isEmpty ? _defaultTitle(probe.path) : _title.text.trim();
    final id = await ref.read(jobRunnerProvider.notifier).startImport(probe.path, title: title, sourceType: probe.hasVideo ? 'video' : 'audio');
    if (!mounted) return;
    // The import's progress is on its Library card: go there, from wherever
    // the dialog was opened (the Audio lab, a file dropped on the window...).
    final router = GoRouter.of(context);
    Navigator.of(context).pop(id);
    if (router.routerDelegate.currentConfiguration.uri.path != Destination.library.path) router.go(Destination.library.path);
  }

  void _openExisting() {
    final e = _existing;
    if (e == null) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(e.needsReview ? editorPath(e.id) : studioPath(e.id));
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(), const SingleActivator(LogicalKeyboardKey.enter, control: true): _start},
      child: Center(
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            width: 620,
            constraints: const BoxConstraints(maxHeight: 640),
            decoration: BoxDecoration(
              color: p.bgRaised,
              borderRadius: Radii.dialog,
              border: Border.all(color: p.lineStrong),
              boxShadow: [BoxShadow(color: p.scrim, blurRadius: 40, offset: const Offset(0, 16))],
            ),
            padding: const EdgeInsets.all(Space.x5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('New lesson', style: echo.text.title)),
                    EchoIconButton(icon: LucideIcons.x, tooltip: 'Close', onPressed: () => Navigator.of(context).maybePop()),
                  ],
                ),
                const SizedBox(height: Space.x4),
                SegmentedControl<NewLessonTab>(
                  segments: NewLessonTab.values,
                  value: _tab,
                  onChanged: (t) => setState(() => _tab = t),
                  labelBuilder: (t) => switch (t) {
                    NewLessonTab.file => 'Audio/Video file',
                    NewLessonTab.script => 'Script',
                    NewLessonTab.record => 'Record reference',
                    NewLessonTab.pack => 'Open .echo pack',
                  },
                ),
                const SizedBox(height: Space.x5),
                Flexible(
                  child: AnimatedSwitcher(
                    duration: echo.motion(Motion.medium),
                    child: KeyedSubtree(
                      key: ValueKey(_tab),
                      child: switch (_tab) {
                        NewLessonTab.file => _fileTab(context),
                        NewLessonTab.script => _scriptTab(context),
                        NewLessonTab.record => const _Later(icon: LucideIcons.mic, title: 'Recording a reference arrives in D4', message: 'For now, record with any app and import the file here.'),
                        NewLessonTab.pack => const _Later(
                          icon: LucideIcons.package,
                          title: '.echo packs arrive in D8',
                          message: 'Exported lessons will open here with their audio, transcript and your takes.',
                        ),
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scriptTab(BuildContext context) {
    void go(String path) {
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.go(path);
    }

    return SizedBox(
      height: 240,
      child: EmptyState(
        icon: LucideIcons.quote,
        title: 'Idioms or a conversation',
        message:
            'An idiom set: phrases with their meaning and example sentences. A conversation: lines to role-play, '
            'each person in their own voice. Echo voices them offline in American English and makes them a lesson.',
        actions: [
          EchoButton(label: 'Make an idiom set', icon: LucideIcons.quote, variant: EchoButtonVariant.primary, onPressed: () => go(idiomSetPath)),
          EchoButton(label: 'Write a conversation', icon: LucideIcons.messagesSquare, onPressed: () => go(conversationPath)),
        ],
      ),
    );
  }

  Widget _fileTab(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final speed = ref.watch(importSpeedProvider).value ?? defaultImportSpeed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Pressable(
          onPressed: _pick,
          semanticLabel: _path == null ? 'Choose an audio or video file' : 'Choose a different file',
          borderRadius: Radii.card,
          pressScale: 0.995,
          builder: (context, s) => AnimatedContainer(
            duration: echo.motion(Motion.fast),
            padding: const EdgeInsets.all(Space.x5),
            decoration: BoxDecoration(
              color: s.hovered ? p.surface2 : p.surface1,
              borderRadius: Radii.card,
              border: Border.all(color: s.focused ? p.focusRing : p.lineStrong, width: s.focused ? 2 : 1),
            ),
            child: Row(
              children: [
                Icon(
                  _path == null
                      ? LucideIcons.fileAudio
                      : (_probe?.hasVideo ?? false)
                      ? LucideIcons.fileVideo
                      : LucideIcons.fileAudio,
                  size: 28,
                  color: p.reference,
                ),
                const SizedBox(width: Space.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_path == null ? 'Choose an audio or video file' : paths.basename(_path!), style: echo.text.heading, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        _path == null ? 'Or drop it anywhere on the window. Up to 30 minutes works best.' : 'Click to choose a different file.',
                        style: echo.text.caption.copyWith(color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_path != null) ...[
          const SizedBox(height: Space.x4),
          if (_probing)
            Row(
              children: [
                SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: p.reference)),
                const SizedBox(width: Space.x2),
                Text('Reading the file…', style: echo.text.caption.copyWith(color: p.textSecondary)),
              ],
            )
          else if (_error != null)
            _ErrorNote(error: _error!)
          else if (_probe != null) ...[
            if (_existing != null) ...[_AlreadyImported(title: _existing!.title, onOpen: _openExisting), const SizedBox(height: Space.x3)],
            _Facts(probe: _probe!, speed: speed),
            const SizedBox(height: Space.x4),
            EchoTextField(controller: _title, hint: 'Lesson title', icon: LucideIcons.type),
          ],
        ],
        const SizedBox(height: Space.x5),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            EchoButton(label: 'Cancel', variant: EchoButtonVariant.ghost, onPressed: () => Navigator.of(context).maybePop()),
            const SizedBox(width: Space.x2),
            EchoButton(
              label: _existing != null ? 'Import again' : 'Prepare lesson',
              icon: LucideIcons.sparkles,
              variant: EchoButtonVariant.primary,
              shortcut: 'Ctrl Enter',
              onPressed: _probe != null && !_starting ? _start : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.probe, required this.speed});
  final ProbedFile probe;
  final double speed;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final pal = echo.palette;
    final d = probe.duration;
    final facts = <(String, String)>[
      ('Length', d == null ? 'Unknown' : formatDuration(d)),
      (
        'Format',
        [
          paths.extension(probe.path).replaceFirst('.', '').toUpperCase(),
          if (probe.codec != null) probe.codec!.toUpperCase(),
          if (probe.hasVideo) 'video: only the sound is kept',
        ].where((s) => s.isNotEmpty).join(' · '),
      ),
      ('Preparing takes', d == null ? 'Unknown' : 'about ${formatDuration(estimateSeconds(d, speed), rough: true)} on this PC'),
      ('Storage needed', formatBytes(probe.storageBytes)),
    ];
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
      child: Column(
        children: [
          for (final (k, v) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 140,
                    child: Text(k, style: echo.text.caption.copyWith(color: pal.textSecondary)),
                  ),
                  Expanded(child: Text(v, style: echo.text.body)),
                ],
              ),
            ),
          if (d != null && d > 30 * 60)
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: Row(
                children: [
                  Icon(LucideIcons.triangleAlert, size: 14, color: pal.caution),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: Text('Long recordings work, but practice is easier with clips under 30 minutes.', style: echo.text.caption.copyWith(color: pal.caution)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Wall-clock estimate for preparing [seconds] of audio at [speed]
/// (work seconds per audio second), plus model start-up.
double estimateSeconds(double seconds, double speed) => 8 + seconds * speed;

String formatDuration(double seconds, {bool rough = false}) {
  if (rough) {
    if (seconds < 60) return '${(seconds / 10).ceil() * 10} s';
    final min = (seconds / 60).ceil();
    return min == 1 ? '1 minute' : '$min minutes';
  }
  final s = seconds.round();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, r = s % 60;
  if (h > 0) return '$h h ${m.toString().padLeft(2, '0')} min';
  if (m > 0) return '$m min ${r.toString().padLeft(2, '0')} s';
  return '$r s';
}

String formatBytes(int bytes) {
  if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
  if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.error});
  final WorkerException error;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Panel(
      tone: p.surface1,
      padding: const EdgeInsets.all(Space.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.circleAlert, size: 16, color: p.record),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(error.message, style: echo.text.body),
                if (error.hint != null) Text(error.hint!, style: echo.text.caption.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Later extends StatelessWidget {
  const _Later({required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 220,
    child: EmptyState(icon: icon, title: title, message: message),
  );
}

/// The chosen file already made a lesson: open that one instead.
class _AlreadyImported extends StatelessWidget {
  const _AlreadyImported({required this.title, required this.onOpen});
  final String title;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
      decoration: BoxDecoration(
        color: p.caution.withValues(alpha: 0.12),
        borderRadius: Radii.input,
        border: Border.all(color: p.caution.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.copy, size: 16, color: p.caution),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text('This file is already in your Library as \u201c$title\u201d.', style: echo.text.body.copyWith(color: p.textPrimary)),
          ),
          const SizedBox(width: Space.x2),
          EchoButton(label: 'Open it', onPressed: onOpen),
        ],
      ),
    );
  }
}
