import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';

/// Review — scheduled recall of saved difficult moments (built in D6).
class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Review',
      subtitle:
          'Return to the moments that were hard, until you can say them on your own.',
      child: EmptyState(
        icon: LucideIcons.refreshCw,
        title: 'Nothing due today',
        message:
            'When you save a difficult group in the Studio, it comes back here after '
            '1, 3, 7, 14 and 30 days. It moves forward only when you recall it without hints.',
      ),
    );
  }
}
