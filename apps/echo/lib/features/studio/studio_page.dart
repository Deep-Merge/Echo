import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/destinations.dart';
import '../../design/components/components.dart';

/// Studio — opens a lesson for practice (built in D4).
class StudioPage extends StatelessWidget {
  const StudioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Studio',
      subtitle: 'Listen, imitate and compare, one speaking group at a time.',
      child: EmptyState(
        icon: LucideIcons.audioWaveform,
        title: 'Open a lesson to practice',
        message:
            'Choose a lesson from the Library. Each phrase appears with its pitch curve '
            'directly under the words, so you can see and hear the melody together.',
        actions: [
          EchoButton(
            label: 'Go to Library',
            icon: LucideIcons.libraryBig,
            variant: EchoButtonVariant.primary,
            onPressed: () => context.go(Destination.library.path),
          ),
          EchoButton(
            label: 'Audio lab',
            icon: LucideIcons.flaskConical,
            onPressed: () => context.go(Destination.diagnostics.path),
          ),
        ],
      ),
    );
  }
}
