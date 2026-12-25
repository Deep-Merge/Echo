import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import '../tokens.dart';
import 'pressable.dart';

class SelectOption<T> {
  const SelectOption(this.value, this.label, {this.detail, this.icon});
  final T value;
  final String label;

  /// Secondary text shown after the label in the menu (e.g. "Windows default").
  final String? detail;
  final IconData? icon;
}

/// Dropdown in the Quiet Studio style: field like a text input, menu on a
/// raised surface, check mark on the current value. Keyboard: Enter/Space
/// opens, arrows move, Enter picks, Esc closes.
class EchoSelect<T> extends StatefulWidget {
  const EchoSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.width = 280,
  });

  final List<SelectOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final String semanticLabel;
  final double width;

  @override
  State<EchoSelect<T>> createState() => _EchoSelectState<T>();
}

class _EchoSelectState<T> extends State<EchoSelect<T>> {
  final _controller = MenuController();

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final current = widget.options.where((o) => o.value == widget.value).firstOrNull;
    final enabled = widget.onChanged != null && widget.options.isNotEmpty;

    return MenuAnchor(
      controller: _controller,
      alignmentOffset: const Offset(0, 4),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.bgRaised),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(4),
        shadowColor: WidgetStatePropertyAll(Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.12)),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
        minimumSize: WidgetStatePropertyAll(Size(widget.width, 0)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: Radii.card, side: BorderSide(color: p.lineSubtle)),
        ),
      ),
      menuChildren: [
        for (final o in widget.options)
          MenuItemButton(
            onPressed: () => widget.onChanged?.call(o.value),
            style: ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size(widget.width - 8, context.scaled(34))),
              maximumSize: WidgetStatePropertyAll(Size(widget.width + 160, double.infinity)),
              padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 10)),
              shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: Radii.input)),
              backgroundColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.hovered) || s.contains(WidgetState.focused) ? p.surface2 : Colors.transparent,
              ),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              foregroundColor: WidgetStatePropertyAll(p.textPrimary),
            ),
            leadingIcon: SizedBox(
              width: 16,
              child: o.value == widget.value ? Icon(LucideIcons.check, size: 15, color: p.reference) : null,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.width + 100),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: o.label, style: echo.text.body),
                    if (o.detail != null)
                      TextSpan(text: '  ${o.detail}', style: echo.text.caption),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
      builder: (context, controller, _) => Pressable(
        onPressed: enabled ? () => controller.isOpen ? controller.close() : controller.open() : null,
        semanticLabel: '${widget.semanticLabel}: ${current?.label ?? 'none'}',
        pressScale: 1,
        builder: (context, s) => AnimatedContainer(
          duration: echo.motion(Motion.fast),
          width: widget.width,
          height: context.scaled(36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: s.hovered && enabled ? p.surface3 : p.surface2,
            borderRadius: Radii.input,
            border: Border.all(color: controller.isOpen ? p.focusRing : p.lineSubtle, width: controller.isOpen ? 1.5 : 1),
          ),
          child: Row(
            children: [
              if (current?.icon != null) ...[
                Icon(current!.icon, size: 16, color: p.textSecondary),
                const SizedBox(width: Space.x2),
              ],
              Expanded(
                child: Text(
                  current?.label ?? '—',
                  style: echo.text.body.copyWith(color: enabled ? p.textPrimary : p.textTertiary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: Space.x2),
              AnimatedRotation(
                turns: controller.isOpen ? 0.5 : 0,
                duration: echo.motion(Motion.medium),
                child: Icon(LucideIcons.chevronDown, size: 16, color: p.textTertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
