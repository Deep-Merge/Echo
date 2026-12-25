import 'package:flutter/material.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../destinations.dart';

/// Left navigation rail. Expanded with labels above 1280 px, icons only
/// below; the width change animates.
class NavRail extends StatelessWidget {
  const NavRail({
    super.key,
    required this.current,
    required this.onSelect,
    required this.expanded,
  });

  final Destination current;
  final ValueChanged<Destination> onSelect;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return AnimatedContainer(
      duration: echo.motion(Motion.slow),
      curve: Motion.standard,
      width: expanded ? Layout.railExpanded : Layout.railCollapsed,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.x3,
        vertical: Space.x3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, d) in Destination.primary.indexed)
            _RailItem(
              d,
              selected: d == current,
              expanded: expanded,
              shortcut: 'Ctrl ${i + 1}',
              onTap: () => onSelect(d),
            ),
          const Spacer(),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(left: 10, bottom: 6),
              child: Text('LAB', style: echo.text.overline),
            )
          else
            Divider(color: p.lineSubtle, height: 17, indent: 8, endIndent: 8),
          for (final d in Destination.lab)
            _RailItem(
              d,
              selected: d == current,
              expanded: expanded,
              onTap: () => onSelect(d),
              subtle: true,
            ),
          const SizedBox(height: Space.x2),
          _RailItem(
            Destination.link,
            selected: current == Destination.link,
            expanded: expanded,
            onTap: () => onSelect(Destination.link),
          ),
          _RailItem(
            Destination.settings,
            selected: current == Destination.settings,
            expanded: expanded,
            shortcut: 'Ctrl ,',
            onTap: () => onSelect(Destination.settings),
          ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem(
    this.destination, {
    required this.selected,
    required this.expanded,
    required this.onTap,
    this.shortcut,
    this.subtle = false,
  });

  final Destination destination;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;
  final String? shortcut;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Pressable(
        onPressed: onTap,
        semanticLabel: destination.label,
        isToggled: selected,
        tooltip: expanded ? null : destination.label,
        pressScale: 0.98,
        builder: (context, s) {
          final fg = selected
              ? p.textPrimary
              : (s.hovered
                    ? p.textPrimary
                    : (subtle ? p.textTertiary : p.textSecondary));
          return AnimatedContainer(
            duration: echo.motion(Motion.fast),
            height: 38,
            decoration: BoxDecoration(
              color: selected
                  ? p.surface2
                  : (s.hovered ? p.surface1 : Colors.transparent),
              borderRadius: Radii.input,
            ),
            child: Stack(
              children: [
                // Active indicator: a small lavender dot on the leading edge.
                AnimatedPositioned(
                  duration: echo.motion(Motion.medium),
                  curve: Motion.standard,
                  left: selected ? 4 : -8,
                  top: 16, // (38 - 6) / 2
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: p.reference,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 13, right: 8),
                    child: Row(
                      children: [
                        Icon(
                          selected ? destination.activeIcon : destination.icon,
                          size: 18,
                          color: selected ? p.reference : fg,
                        ),
                        if (expanded) ...[
                          const SizedBox(width: Space.x3),
                          Expanded(
                            child: Text(
                              destination.label,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: echo.text.label.copyWith(
                                color: fg,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (shortcut != null && s.hovered) Keycap(shortcut!),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
