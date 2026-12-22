import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_600.dart';

/// Top-level destinations in the navigation rail and command palette.
enum Destination {
  today('/today', 'Today', 'Your plan for today'),
  library('/library', 'Library', 'Lessons, imports and the starter pack'),
  studio('/studio', 'Studio', 'Listen, imitate and compare'),
  review('/review', 'Review', 'Your saved sentences, practised every day'),
  progress('/progress', 'Progress', 'How your speaking is changing'),
  link('/link', 'Phone & PC', 'Practise on your phone with this PC’s lessons'),
  settings('/settings', 'Settings', 'Audio, appearance, processing and data'),
  gallery('/lab/gallery', 'Design gallery', 'Component library (developer)'),
  diagnostics(
    '/lab/diagnostics',
    'Audio lab',
    'Engine diagnostics (developer)',
  );

  const Destination(this.path, this.label, this.description);

  final String path;
  final String label;
  final String description;

  IconData get icon => switch (this) {
    Destination.today => LucideIcons.sunrise,
    Destination.library => LucideIcons.libraryBig,
    Destination.studio => LucideIcons.audioWaveform,
    Destination.review => LucideIcons.refreshCw,
    Destination.progress => LucideIcons.trendingUp,
    Destination.link => LucideIcons.monitorSmartphone,
    Destination.settings => LucideIcons.settings,
    Destination.gallery => LucideIcons.swatchBook,
    Destination.diagnostics => LucideIcons.flaskConical,
  };

  IconData get activeIcon => switch (this) {
    Destination.today => LucideIcons600.sunrise,
    Destination.library => LucideIcons600.libraryBig,
    Destination.studio => LucideIcons600.audioWaveform,
    Destination.review => LucideIcons600.refreshCw,
    Destination.progress => LucideIcons600.trendingUp,
    Destination.link => LucideIcons600.monitorSmartphone,
    Destination.settings => LucideIcons600.settings,
    Destination.gallery => LucideIcons600.swatchBook,
    Destination.diagnostics => LucideIcons600.flaskConical,
  };

  static const primary = [today, library, studio, review, progress];
  static const lab = [gallery, diagnostics];

  static Destination fromPath(String path) =>
      values.firstWhere((d) => path.startsWith(d.path), orElse: () => today);
}
