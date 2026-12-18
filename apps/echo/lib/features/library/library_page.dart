import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/tokens.dart';

enum _Filter { all, starter, imported, script, favorites }

/// Library — empty state until lesson import arrives (D3).
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Library',
      subtitle: 'Your lessons, imports and the starter pack.',
      actions: const [
        SizedBox(
          width: 280,
          child: EchoTextField(
            hint: 'Search titles or words',
            icon: LucideIcons.search,
          ),
        ),
        EchoButton(
          label: 'New lesson',
          icon: LucideIcons.plus,
          variant: EchoButtonVariant.primary,
          onPressed: null,
          tooltip: 'Lesson import arrives in milestone D3',
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedControl<_Filter>(
            segments: _Filter.values,
            value: _filter,
            onChanged: (f) => setState(() => _filter = f),
            labelBuilder: (f) => switch (f) {
              _Filter.all => 'All',
              _Filter.starter => 'Starter pack',
              _Filter.imported => 'Imported',
              _Filter.script => 'Script',
              _Filter.favorites => 'Favorites',
            },
          ),
          const SizedBox(height: Space.x5),
          const Expanded(
            child: EmptyState(
              icon: LucideIcons.libraryBig,
              title: 'No lessons yet',
              message:
                  'Import an audio or video clip, paste a script, or record a phrase. '
                  'Echo transcribes it, finds the speaking groups and maps the melody.',
            ),
          ),
        ],
      ),
    );
  }
}
