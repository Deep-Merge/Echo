import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../destinations.dart';
import '../router.dart' show shellNavigatorKey;

/// A phone: the page fills the screen above the tab bar; only the editor
/// takes the whole screen. Owns Android's back button.
class MobileShell extends StatefulWidget {
  const MobileShell({super.key, required this.location, required this.current, required this.onSelect, required this.child});

  final String location;
  final Destination current;
  final ValueChanged<Destination> onSelect;
  final Widget child;

  /// A second back press within this exits.
  static const exitWindow = Duration(seconds: 2);

  @override
  State<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends State<MobileShell> {
  DateTime? _lastBack;

  /// Back closes a sheet or dialog first, then steps back through the app:
  /// a lesson (Studio or editor) to the Library, any other place to Today.
  /// On Today the first press says how to leave; the second leaves.
  Future<bool> _back() async {
    final router = GoRouter.of(context);
    // A sheet, dialog or menu on top closes first. (Not the router's own pop:
    // a lesson's address sits under /studio, which would reopen the lesson.)
    for (final nav in [router.routerDelegate.navigatorKey.currentState, shellNavigatorKey.currentState]) {
      if (nav != null && _popupOnTop(nav)) {
        nav.pop();
        return true;
      }
    }
    final loc = widget.location;
    final inLesson = loc.startsWith('${Destination.library.path}/') || RegExp(r'^/studio/[^/]+').hasMatch(loc);
    if (inLesson) {
      router.go(Destination.library.path);
      return true;
    }
    if (widget.current != Destination.today) {
      router.go(Destination.today.path);
      return true;
    }
    final now = DateTime.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < MobileShell.exitWindow) {
      await SystemNavigator.pop();
      return true;
    }
    _lastBack = now;
    EchoToast.show(context, 'Press back again to exit', duration: MobileShell.exitWindow);
    return true;
  }

  static bool _popupOnTop(NavigatorState nav) {
    var popup = false;
    // The predicate sees the top route first; returning true stops there
    // without popping anything.
    nav.popUntil((route) {
      popup = route is PopupRoute;
      return true;
    });
    return popup;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.echo.palette;
    final immersive = widget.location.endsWith('/edit');
    return BackButtonListener(
      onBackButtonPressed: _back,
      child: Material(
        type: MaterialType.transparency,
        child: ColoredBox(
          color: p.bgRaised,
          child: Column(
            children: [
              Expanded(
                child: SafeArea(bottom: immersive, child: widget.child),
              ),
              if (!immersive) MobileNavBar(current: widget.current, onSelect: widget.onSelect),
            ],
          ),
        ),
      ),
    );
  }
}

/// The phone's tab bar: four places and More (Progress, Phone & PC, Settings).
class MobileNavBar extends StatelessWidget {
  const MobileNavBar({super.key, required this.current, required this.onSelect});

  final Destination current;
  final ValueChanged<Destination> onSelect;

  static const tabs = [Destination.today, Destination.library, Destination.studio, Destination.review];
  static const more = [Destination.progress, Destination.link, Destination.settings];

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final inMore = more.contains(current);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.bgBase,
        border: Border(top: BorderSide(color: p.lineSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: Layout.mobileNavHeight,
          child: Row(
            children: [
              for (final d in tabs)
                Expanded(
                  child: _Tab(label: d.label, icon: d.icon, activeIcon: d.activeIcon, selected: d == current, onTap: () => onSelect(d)),
                ),
              Expanded(
                child: _Tab(
                  label: 'More',
                  icon: LucideIcons.ellipsis,
                  activeIcon: LucideIcons.ellipsis,
                  selected: inMore,
                  onTap: () => showEchoSheet<void>(
                    context,
                    builder: (sheet) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final d in more)
                          _MoreRow(
                            destination: d,
                            selected: d == current,
                            onTap: () {
                              Navigator.of(sheet).pop();
                              onSelect(d);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.icon, required this.activeIcon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onTap,
      semanticLabel: label,
      isToggled: selected,
      pressScale: 0.94,
      builder: (context, s) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: echo.motion(Motion.fast),
            curve: Motion.standard,
            width: 56,
            height: 30,
            decoration: BoxDecoration(color: selected ? p.referenceSoft : null, borderRadius: Radii.pill),
            child: Icon(selected ? activeIcon : icon, size: 20, color: selected ? p.reference : p.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: echo.text.caption.copyWith(fontSize: 11.5, color: selected ? p.textPrimary : p.textSecondary, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({required this.destination, required this.selected, required this.onTap});
  final Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onTap,
      semanticLabel: destination.label,
      builder: (context, s) => Container(
        margin: const EdgeInsets.only(bottom: Space.x1),
        padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x3),
        decoration: BoxDecoration(color: selected || s.hovered ? p.surface2 : null, borderRadius: Radii.card),
        child: Row(
          children: [
            Icon(destination.icon, size: 20, color: selected ? p.reference : p.textSecondary),
            const SizedBox(width: Space.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(destination.label, style: echo.text.label),
                  Text(destination.description, style: echo.text.caption.copyWith(color: p.textSecondary)),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 18, color: p.textTertiary),
          ],
        ),
      ),
    );
  }
}
