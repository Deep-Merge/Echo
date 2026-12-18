import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/components/components.dart';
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
          'Engine diagnostics: record, play and compare raw pitch. For development.',
      maxContentWidth: 1400,
      child: Theme(
        // The spike UI is dark-only by design.
        data: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          fontFamily: 'Inter',
        ),
        child: SpikePage(engineError: ref.watch(engineErrorProvider)),
      ),
    );
  }
}
