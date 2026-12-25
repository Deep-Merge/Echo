import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';
import 'indicators.dart';
import 'pressable.dart';

enum EchoButtonVariant { primary, learner, secondary, ghost, record }

enum EchoButtonSize { small, medium, large }

/// The single button component. Variants map to meaning: primary (reference
/// lavender), learner (peach, for "my take" actions), secondary, ghost and
/// record (red, only while capturing).
class EchoButton extends StatelessWidget {
  const EchoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = EchoButtonVariant.secondary,
    this.size = EchoButtonSize.medium,
    this.shortcut,
    this.expand = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final EchoButtonVariant variant;
  final EchoButtonSize size;

  /// Keyboard hint rendered as a keycap, e.g. "R".
  final String? shortcut;
  final bool expand;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final (height, hPad, iconSize, textStyle) = switch (size) {
      EchoButtonSize.small => (28.0, 10.0, 15.0, echo.text.caption),
      EchoButtonSize.medium => (36.0, 14.0, 17.0, echo.text.label),
      EchoButtonSize.large => (44.0, 20.0, 19.0, echo.text.heading),
    };
    return Pressable(
      onPressed: onPressed,
      semanticLabel: label,
      tooltip: tooltip,
      builder: (context, s) {
        final (bg, fg, border) = switch (variant) {
          EchoButtonVariant.primary => (
            s.pressed
                ? Color.lerp(p.reference, p.bgBase, 0.12)!
                : s.hovered
                ? Color.lerp(p.reference, p.textPrimary, 0.12)!
                : p.reference,
            p.onAccent,
            null,
          ),
          EchoButtonVariant.learner => (
            s.pressed
                ? Color.lerp(p.learner, p.bgBase, 0.12)!
                : s.hovered
                ? Color.lerp(p.learner, p.textPrimary, 0.12)!
                : p.learner,
            p.onAccent,
            null,
          ),
          EchoButtonVariant.record => (
            s.hovered ? Color.lerp(p.record, p.textPrimary, 0.12)! : p.record,
            p.isDark ? p.bgBase : p.onAccent,
            null,
          ),
          EchoButtonVariant.secondary => (
            s.pressed
                ? p.surface3
                : s.hovered
                ? p.surface3
                : p.surface2,
            p.textPrimary,
            p.lineSubtle,
          ),
          EchoButtonVariant.ghost => (
            s.pressed
                ? p.surface3
                : s.hovered
                ? p.surface2
                : Colors.transparent,
            p.textPrimary,
            null,
          ),
        };
        return AnimatedContainer(
          duration: echo.motion(Motion.fast),
          curve: Motion.standard,
          height: context.scaled(height),
          padding: EdgeInsets.symmetric(horizontal: hPad),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: Radii.input,
            border: border == null ? null : Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: iconSize, color: fg),
                const SizedBox(width: Space.x2),
              ],
              Text(
                label,
                style: textStyle.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: Space.x2),
                Icon(trailingIcon, size: iconSize, color: fg),
              ],
              if (shortcut != null && !context.compact) ...[
                const SizedBox(width: Space.x2),
                Keycap(
                  shortcut!,
                  onAccent:
                      variant != EchoButtonVariant.secondary &&
                      variant != EchoButtonVariant.ghost,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Square icon-only button with a required tooltip for accessibility.
class EchoIconButton extends StatelessWidget {
  const EchoIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 32,
    this.iconSize = 18,
    this.selected = false,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final bool selected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onPressed,
      tooltip: tooltip,
      semanticLabel: tooltip,
      isToggled: selected ? true : null,
      pressScale: 0.94,
      builder: (context, s) => AnimatedContainer(
        duration: echo.motion(Motion.fast),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: selected
              ? p.referenceSoft
              : s.pressed
              ? p.surface3
              : s.hovered
              ? p.surface2
              : Colors.transparent,
          borderRadius: Radii.input,
        ),
        child: Icon(
          icon,
          size: iconSize,
          color:
              color ??
              (selected
                  ? p.reference
                  : (s.hovered ? p.textPrimary : p.textSecondary)),
        ),
      ),
    );
  }
}
