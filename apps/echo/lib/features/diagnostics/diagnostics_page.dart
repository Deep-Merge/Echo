import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../platform/engine_events.dart';
import '../../platform/engine_provider.dart';
import 'spike_page.dart';

/// Developer audio lab: the D0 spike (record, play, pitch overlay) kept as a
/// diagnostics tool for engine work.
class DiagnosticsPage extends ConsumerWidget {
  const DiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PageScaffold(
      overline: 'Lab',
      title: 'Audio lab',
      subtitle:
          'Engine diagnostics: record, play, loop, slow down and compare pitch, syllables and quality.',
      maxContentWidth: 1400,
      child: Theme(
        // The lab is dark-only by design; keep the Echo theme extension.
        data: buildEchoThemeData(
          EchoPalette.dark,
          reduceMotion: context.echo.reduceMotion,
        ),
        child: SpikePage(
          engineError: ref.watch(engineErrorProvider),
          events: ref.watch(engineEventsProvider),
        ),
      ),
    );
  }
}
