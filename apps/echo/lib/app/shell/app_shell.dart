import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../features/new_lesson/file_drop_zone.dart';
import '../../features/new_lesson/new_lesson_dialog.dart';
import '../../design/tokens.dart';
import '../destinations.dart';
import '../preferences.dart';
import '../window_setup.dart';
import 'command_palette.dart';
import 'device_watcher.dart';
import 'mobile_nav.dart';
import 'nav_rail.dart';
import 'title_bar.dart';

/// Window chrome around every screen: Mica background, title bar, rail and
/// an inset content sheet. Owns the global keyboard shortcuts.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final current = Destination.fromPath(location);
    final expanded = MediaQuery.sizeOf(context).width >= Layout.railBreakpoint;

    void go(Destination d) => context.go(d.path);

    void newLesson([String? file]) {
      if (current != Destination.library) go(Destination.library);
      showNewLessonDialog(context, file: file);
    }

    Future<void> openPalette() => showCommandPalette(context, [
      for (final (i, d) in Destination.primary.indexed)
        PaletteCommand(
          title: d.label,
          subtitle: d.description,
          icon: d.icon,
          shortcut: 'Ctrl ${i + 1}',
          run: () => go(d),
        ),
      PaletteCommand(
        title: 'New lesson',
        subtitle: 'Import an audio or video file',
        icon: LucideIcons.plus,
        shortcut: 'Ctrl N',
        run: newLesson,
      ),
      PaletteCommand(
        title: Destination.link.label,
        subtitle: Destination.link.description,
        icon: Destination.link.icon,
        run: () => go(Destination.link),
      ),
      PaletteCommand(
        title: 'Settings',
        subtitle: Destination.settings.description,
        icon: Destination.settings.icon,
        shortcut: 'Ctrl ,',
        run: () => go(Destination.settings),
      ),
      for (final d in Destination.lab)
        PaletteCommand(
          title: d.label,
          subtitle: d.description,
          icon: d.icon,
          group: 'Lab',
          run: () => go(d),
        ),
      for (final t in ThemePreference.values)
        PaletteCommand(
          title: 'Theme: ${t.name[0].toUpperCase()}${t.name.substring(1)}',
          icon: switch (t) {
            ThemePreference.system => LucideIcons.monitor,
            ThemePreference.dark => LucideIcons.moon,
            ThemePreference.light => LucideIcons.sun,
          },
          group: 'Appearance',
          run: () => ref.read(appearanceProvider.notifier).setTheme(t),
        ),
    ]);

    if (context.compact) {
      // A phone: the page fills the screen above the tab bar. Practice
      // (the Studio) and the editor take the whole screen.
      final immersive = current == Destination.studio || location.endsWith('/edit');
      return DeviceWatcher(
        child: Material(
          type: MaterialType.transparency,
          child: ColoredBox(
            color: p.bgRaised,
            child: Column(children: [
              Expanded(child: SafeArea(bottom: immersive, child: child)),
              if (!immersive) MobileNavBar(current: current, onSelect: go),
            ]),
          ),
        ),
      );
    }

    return DeviceWatcher(
      child: FileDropZone(
      onFile: newLesson,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true):
              openPalette,
          const SingleActivator(LogicalKeyboardKey.keyN, control: true): newLesson,
          const SingleActivator(LogicalKeyboardKey.comma, control: true): () =>
              go(Destination.settings),
          for (final (i, d) in Destination.primary.indexed)
            SingleActivator(
              LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
              control: true,
            ): () =>
                go(d),
        },
        child: Focus(
          autofocus: true,
          child: Material(
            type: MaterialType.transparency,
            child: ColoredBox(
              // Over Mica the base is slightly translucent so the wallpaper tint
              // shows through; otherwise fully opaque.
              color: EchoWindow.micaEnabled
                  ? p.bgBase.withValues(alpha: p.isDark ? 0.78 : 0.70)
                  : p.bgBase,
              child: Column(
                children: [
                  // Window chrome keeps its geometry: the 40 px title bar scales text
                  // up to 125 %, the nav rail up to 150 %. Page content scales fully.
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.25,
                    child: EchoTitleBar(
                      current: current,
                      onOpenPalette: openPalette,
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.5,
                          child: NavRail(
                            current: current,
                            onSelect: go,
                            expanded: expanded,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(
                              right: Space.x2,
                              bottom: Space.x2,
                            ),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: p.bgRaised,
                              borderRadius: Radii.dialog,
                              border: Border.all(color: p.lineSubtle),
                            ),
                            child: child,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
