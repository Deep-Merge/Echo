import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:window_manager/window_manager.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../destinations.dart';
import '../window_setup.dart';

/// Custom 40 px title bar: wordmark, breadcrumb, command palette trigger and
/// Windows caption buttons. Empty areas drag the window; double-click
/// maximizes.
class EchoTitleBar extends StatelessWidget {
  const EchoTitleBar({
    super.key,
    required this.current,
    required this.onOpenPalette,
  });

  final Destination current;
  final VoidCallback onOpenPalette;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return SizedBox(
      height: Layout.titleBarHeight,
      child: Stack(
        children: [
          if (EchoWindow.chromeEnabled)
            const Positioned.fill(
              child: DragToMoveArea(child: SizedBox.expand()),
            ),
          Positioned.fill(
            child: Row(
              children: [
                const SizedBox(width: Space.x4),
                const _Wordmark(),
                const SizedBox(width: Space.x3),
                Icon(LucideIcons.chevronRight, size: 12, color: p.textTertiary),
                const SizedBox(width: Space.x2),
                IgnorePointer(
                  child: Text(current.label, style: echo.text.caption),
                ),
                const Spacer(),
                _PaletteTrigger(onPressed: onOpenPalette),
                const Spacer(),
                if (EchoWindow.chromeEnabled) const _CaptionButtons(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return IgnorePointer(
      child: Semantics(
        label: 'Echo',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'echo',
              style: echo.text.heading.copyWith(
                fontFamily: 'Fraunces',
                fontSize: 17,
                height: 1,
                letterSpacing: 0.2,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 2),
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: p.reference,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteTrigger extends StatelessWidget {
  const _PaletteTrigger({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: 'Search or jump to',
      pressScale: 0.99,
      builder: (context, s) => AnimatedContainer(
        duration: echo.motion(Motion.fast),
        width: 340,
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: s.hovered ? p.surface2 : p.surface1.withValues(alpha: 0.6),
          borderRadius: Radii.input,
          border: Border.all(color: p.lineSubtle),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.search, size: 14, color: p.textTertiary),
            const SizedBox(width: Space.x2),
            Expanded(
              child: Text(
                'Search lessons or jump to…',
                style: echo.text.caption.copyWith(color: p.textTertiary),
              ),
            ),
            const Keycap('Ctrl K'),
          ],
        ),
      ),
    );
  }
}

class _CaptionButtons extends StatefulWidget {
  const _CaptionButtons();

  @override
  State<_CaptionButtons> createState() => _CaptionButtonsState();
}

class _CaptionButtonsState extends State<_CaptionButtons> with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    windowManager.isMaximized().then(
      (v) => mounted ? setState(() => _maximized = v) : null,
    );
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);
  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _CaptionButton(
          icon: LucideIcons.minus,
          label: 'Minimize',
          onPressed: windowManager.minimize,
        ),
        _CaptionButton(
          icon: _maximized ? LucideIcons.copy : LucideIcons.square,
          label: _maximized ? 'Restore' : 'Maximize',
          onPressed: () => _maximized
              ? windowManager.unmaximize()
              : windowManager.maximize(),
        ),
        _CaptionButton(
          icon: LucideIcons.x,
          label: 'Close',
          onPressed: windowManager.close,
          danger: true,
        ),
      ],
    );
  }
}

class _CaptionButton extends StatelessWidget {
  const _CaptionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: label,
      pressScale: 1,
      borderRadius: BorderRadius.zero,
      cursor: SystemMouseCursors.basic,
      builder: (context, s) => AnimatedContainer(
        duration: echo.motion(Motion.fast),
        width: 46,
        height: Layout.titleBarHeight,
        color: s.hovered
            ? (danger ? const Color(0xFFC42B1C) : p.surface2)
            : Colors.transparent,
        child: Icon(
          icon,
          size: 14,
          color: s.hovered && danger ? Colors.white : p.textSecondary,
        ),
      ),
    );
  }
}
