import 'package:echo_native/echo_native.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/preferences.dart';
import '../../assist/example_writer.dart';
import '../../platform/device.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../platform/audio_backend.dart';
import '../../platform/audio_devices.dart';
import '../../platform/engine_provider.dart';
import '../../platform/worker/worker_client.dart';
import '../../platform/worker/worker_models.dart';
import '../new_lesson/new_lesson_dialog.dart' show formatBytes;

part 'models_section.dart';
part 'writing_section.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final engineError = ref.watch(engineErrorProvider);

    return PageScaffold(
      title: 'Settings',
      subtitle: 'Audio, appearance, processing, writing help and your data.',
      scrollable: true,
      maxContentWidth: 860,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Section(
            title: 'Appearance',
            rows: [
              _Row(
                icon: LucideIcons.palette,
                label: 'Theme',
                description:
                    'Dark is tuned for long sessions; light for bright rooms.',
                trailing: SegmentedControl<ThemePreference>(
                  segments: ThemePreference.values,
                  value: appearance.theme,
                  onChanged: notifier.setTheme,
                  labelBuilder: (t) => switch (t) {
                    ThemePreference.system => 'System',
                    ThemePreference.dark => 'Dark',
                    ThemePreference.light => 'Light',
                  },
                ),
              ),
              _Row(
                icon: LucideIcons.footprints,
                label: 'Reduce motion',
                description:
                    'Replaces transitions with instant changes. Also follows the Windows setting.',
                trailing: EchoSwitch(
                  label: 'Reduce motion',
                  value: appearance.reduceMotion,
                  onChanged: notifier.setReduceMotion,
                ),
              ),
            ],
          ),
          _AudioSection(engineError: engineError),
          const _ModelsSection(),
          const _WritingSection(),
          _Section(
            title: 'About',
            rows: [
              const _Row(
                icon: LucideIcons.info,
                label: 'Echo',
                description: 'Version 0.1.0 · milestone D3',
              ),
              _Row(
                icon: LucideIcons.scroll,
                label: 'Open-source licenses',
                description: 'Fonts, audio engine and packages used by Echo.',
                trailing: EchoButton(
                  label: 'View',
                  size: EchoButtonSize.small,
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'Echo',
                    applicationVersion: '0.1.0',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});
  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final p = context.echo.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, r) in rows.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: p.lineSubtle,
                      indent: Space.x4 + 36,
                    ),
                  r,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.description,
    this.trailing,
    this.note,
    this.noteTone = Tone.caution,
    this.below,
  });

  final IconData icon;
  final String label;
  final String description;
  final Widget? trailing;

  /// Highlighted line under the description (fallbacks, warnings).
  final String? note;
  final Tone noteTone;

  /// Full-width content under the row (meters, results).
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final (noteColor, _) = noteTone.colors(context);
    // Phone: a switch stays beside the text; any other control goes under it.
    final under = context.compact && trailing != null && trailing is! EchoSwitch;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: p.textSecondary),
              const SizedBox(width: Space.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: echo.text.label),
                    const SizedBox(height: 2),
                    Text(description, style: echo.text.caption),
                    if (note != null) ...[
                      const SizedBox(height: 4),
                      Text(note!, style: echo.text.caption.copyWith(color: noteColor)),
                    ],
                  ],
                ),
              ),
              if (trailing != null && !under) ...[const SizedBox(width: Space.x4), trailing!],
            ],
          ),
          if (under)
            Padding(
              padding: const EdgeInsets.only(left: 20 + Space.x4, top: Space.x3),
              child: Align(alignment: Alignment.centerLeft, child: trailing!),
            ),
          if (below != null)
            Padding(
              padding: const EdgeInsets.only(left: 20 + Space.x4, top: Space.x3),
              child: below!,
            ),
        ],
      ),
    );
  }
}

class _AudioSection extends ConsumerWidget {
  const _AudioSection({required this.engineError});
  final String? engineError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioDevicesProvider);
    final notifier = ref.read(audioDevicesProvider.notifier);
    if (!audio.available) {
      return _Section(
        title: 'Audio',
        rows: [
          _Row(
            icon: LucideIcons.volume2,
            label: 'Audio engine',
            description: engineError ?? 'The audio engine is not running.',
            trailing: const Pill('Unavailable', tone: Tone.record, dot: true),
          ),
        ],
      );
    }

    List<SelectOption<String?>> options(List<AudioDevice> devices, IconData icon) {
      final def = devices.where((d) => d.isDefault).firstOrNull;
      return [
        SelectOption<String?>(null, 'Windows default', detail: def?.name, icon: icon),
        for (final d in devices) SelectOption<String?>(d.id, d.name, icon: icon),
      ];
    }

    return _Section(
      title: 'Audio',
      rows: [
        _Row(
          icon: LucideIcons.headphones,
          label: 'Speakers or headphones',
          description: 'Playing: ${audio.outputName}',
          note: audio.outputFallback ? 'Your chosen device is not connected. Using the Windows default until it is back.' : null,
          trailing: EchoSelect<String?>(
            semanticLabel: 'Output device',
            options: options(audio.outputs, LucideIcons.headphones),
            value: audio.preferredOutputId,
            onChanged: (id) => notifier.select(DeviceKind.output, id),
          ),
        ),
        _Row(
          icon: LucideIcons.mic,
          label: 'Microphone',
          description: 'Recording: ${audio.inputName}',
          note: audio.inputFallback
              ? 'Your chosen microphone is not connected. Using the Windows default until it is back.'
              : audio.inputLooksLikeBluetoothHeadset
              ? 'Bluetooth headset microphones switch your headphones to phone-call sound. A separate or USB microphone sounds much better.'
              : null,
          trailing: EchoSelect<String?>(
            semanticLabel: 'Microphone',
            options: options(audio.inputs, LucideIcons.mic),
            value: audio.preferredInputId,
            onChanged: (id) => notifier.select(DeviceKind.input, id),
          ),
        ),
        const _MicCheckRow(),
        _LatencyRow(audio: audio),
      ],
    );
  }
}

/// Live microphone level and room noise; the microphone is only open while testing.
class _MicCheckRow extends ConsumerStatefulWidget {
  const _MicCheckRow();

  @override
  ConsumerState<_MicCheckRow> createState() => _MicCheckRowState();
}

class _MicCheckRowState extends ConsumerState<_MicCheckRow> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  AudioBackend? _backend;
  bool _testing = false;
  String? _error;
  double _levelDb = -120;
  double _floorDb = -120;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _sample());
  }

  void _sample() {
    final b = _backend;
    if (b == null) return;
    setState(() {
      _levelDb = b.inputLevelDb;
      _floorDb = b.inputNoiseFloorDb;
    });
  }

  void _toggle() {
    final b = ref.read(audioBackendProvider);
    if (b == null) return;
    if (_testing) {
      _stop();
      return;
    }
    try {
      b.openInput();
      _backend = b;
      _ticker.start();
      setState(() {
        _testing = true;
        _error = null;
      });
    } on EchoException catch (e) {
      setState(() => _error = e.message);
    }
  }

  void _stop() {
    _ticker.stop();
    _backend?.closeInput();
    _backend = null;
    if (mounted) setState(() => _testing = false);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _backend?.closeInput();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    // Re-open on the new device when the microphone choice changes.
    ref.listen(audioDevicesProvider.select((s) => s.inputName), (_, _) {
      if (_testing) {
        _stop();
        _toggle();
      }
    });
    final (verdict, tone) = switch (_floorDb) {
      < -60 => ('Quiet room', Tone.success),
      < -45 => ('Some background noise', Tone.caution),
      _ => ('Noisy room: feedback may be less reliable', Tone.record),
    };
    return _Row(
      icon: LucideIcons.audioLines,
      label: 'Microphone check',
      description: _testing
          ? 'Speak normally. The bar should reach the middle without turning red.'
          : 'Shows your input level and how quiet the room is.',
      note: _error,
      noteTone: Tone.record,
      trailing: EchoButton(
        label: _testing ? 'Stop' : 'Test',
        icon: _testing ? LucideIcons.square : LucideIcons.mic,
        size: EchoButtonSize.small,
        variant: _testing ? EchoButtonVariant.learner : EchoButtonVariant.secondary,
        onPressed: _toggle,
      ),
      below: !_testing
          ? null
          : Row(
              children: [
                Expanded(child: LevelMeter(level: ((_levelDb + 60) / 60).clamp(0.0, 1.0), height: 8)),
                const SizedBox(width: Space.x4),
                SizedBox(
                  width: 72,
                  child: Text('${_levelDb.clamp(-99, 0).toStringAsFixed(0)} dB',
                      style: echo.text.mono, textAlign: TextAlign.right),
                ),
                const SizedBox(width: Space.x4),
                Pill('$verdict · ${_floorDb.toStringAsFixed(0)} dB', tone: tone, dot: true),
              ],
            ),
    );
  }
}

class _LatencyRow extends ConsumerWidget {
  const _LatencyRow({required this.audio});
  final AudioDevicesState audio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final notifier = ref.read(audioDevicesProvider.notifier);
    final cal = audio.calibration;
    final running = audio.calibrationStatus == CalibrationStatus.running;
    final description = running
        ? 'Listening for test clicks. Keep the room quiet for a few seconds.'
        : cal != null
        ? 'Measured ${cal.roundTripMs.toStringAsFixed(0)} ms from speakers to microphone. '
              '${cal.usable ? 'The playback cursor allows ${cal.outputMs.toStringAsFixed(0)} ms for output.' : 'Too unsteady to use.'}'
        : 'Estimated ${audio.estimatedLatencyMs.toStringAsFixed(0)} ms from the audio buffer. '
              'Measuring catches extra delay, such as the 150 to 250 ms Bluetooth adds.';
    return _Row(
      icon: LucideIcons.timer,
      label: 'Latency',
      description: description,
      note: audio.calibrationMessage ??
          (cal == null && !running ? 'Needs speakers: the microphone has to hear the clicks.' : null),
      noteTone: audio.calibrationStatus == CalibrationStatus.failed ? Tone.record : Tone.neutral,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (cal != null && !running) ...[
            Text('${cal.outputMs.toStringAsFixed(0)} ms', style: echo.text.mono),
            const SizedBox(width: Space.x3),
          ],
          EchoButton(
            label: running ? 'Measuring' : (cal == null ? 'Measure' : 'Measure again'),
            icon: LucideIcons.activity,
            size: EchoButtonSize.small,
            onPressed: running ? null : notifier.calibrate,
          ),
        ],
      ),
    );
  }
}
