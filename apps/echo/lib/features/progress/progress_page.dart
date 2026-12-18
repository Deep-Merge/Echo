import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';

/// Progress — long-term trends from comparable practice (built in D6).
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Progress',
      subtitle: 'Your speaking over time, compared on like-for-like tasks.',
      child: EmptyState(
        icon: LucideIcons.trendingUp,
        title: 'Not enough practice yet',
        message:
            'After a few sessions you will see speaking time, independent recalls, '
            'recurring trouble spots and your first and latest recordings side by side.',
      ),
    );
  }
}
