import 'package:echo_native/echo_native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/preferences.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../platform/engine_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final engineError = ref.watch(engineErrorProvider);
    final latencyMs = engineError == null
        ? EchoEngine.instance.outputLatencyUs / 1000
        : null;

    return PageScaffold(
      title: 'Settings',
      subtitle: 'Audio, appearance, processing and your data.',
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
          _Section(
            title: 'Audio',
            rows: [
              _Row(
                icon: LucideIcons.volume2,
                label: 'Audio engine',
                description:
                    engineError ??
                    '48 kHz playback and capture through the Windows default devices.',
                trailing: engineError == null
                    ? const Pill('Ready', tone: Tone.success, dot: true)
                    : const Pill('Unavailable', tone: Tone.record, dot: true),
              ),
              if (latencyMs != null)
                _Row(
                  icon: LucideIcons.timer,
                  label: 'Output latency',
                  description:
                      'Buffer estimate used to align the playback cursor. Full calibration arrives in D2.',
                  trailing: Text(
                    '${latencyMs.toStringAsFixed(1)} ms',
                    style: context.echo.text.mono,
                  ),
                ),
              const _Row(
                icon: LucideIcons.mic,
                label: 'Input and output devices',
                description:
                    'Device choice, level check and latency calibration arrive in D2.',
                trailing: Pill('Coming soon'),
              ),
            ],
          ),
          _Section(
            title: 'About',
            rows: [
              const _Row(
                icon: LucideIcons.info,
                label: 'Echo',
                description: 'Version 0.1.0 · milestone D1',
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
  });

  final IconData icon;
  final String label;
  final String description;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 14),
      child: Row(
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
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: Space.x4), trailing!],
        ],
      ),
    );
  }
}
