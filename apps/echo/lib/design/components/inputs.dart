import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';
import 'pressable.dart';

/// Segmented control with a sliding selection indicator.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.labelBuilder,
  });

  final List<T> segments;
  final T value;
  final ValueChanged<T>? onChanged;
  final String Function(T)? labelBuilder;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final index = segments.indexOf(value);
    return Container(
      height: context.scaled(32),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: p.surface2, borderRadius: Radii.input),
      child: IntrinsicWidth(
        child: Stack(
          children: [
            // Sliding thumb sized to equal segments.
            AnimatedAlign(
              duration: echo.motion(Motion.medium),
              curve: Motion.standard,
              alignment: Alignment(
                segments.length == 1
                    ? 0
                    : -1 + 2 * index / (segments.length - 1),
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / segments.length,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.surface1,
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                    border: Border.all(color: p.lineStrong),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final s in segments)
                  Expanded(
                    child: Pressable(
                      onPressed: onChanged == null ? null : () => onChanged!(s),
                      isToggled: s == value,
                      pressScale: 1,
                      builder: (context, st) => Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          labelBuilder?.call(s) ?? s.toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: echo.text.caption.copyWith(
                            color: s == value || st.hovered
                                ? p.textPrimary
                                : p.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact switch drawn in Echo colors.
class EchoSwitch extends StatelessWidget {
  const EchoSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onChanged == null ? null : () => onChanged!(!value),
      semanticLabel: label,
      isToggled: value,
      borderRadius: Radii.pill,
      pressScale: 1,
      builder: (context, s) => AnimatedContainer(
        duration: echo.motion(Motion.medium),
        curve: Motion.standard,
        width: 34,
        height: 20,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? p.reference : (s.hovered ? p.lineStrong : p.surface3),
          borderRadius: Radii.pill,
        ),
        child: AnimatedAlign(
          duration: echo.motion(Motion.medium),
          curve: Motion.standard,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: value ? p.onAccent : p.textPrimary,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Text field with Echo styling, optional leading icon and trailing widget.
class EchoTextField extends StatelessWidget {
  const EchoTextField({
    super.key,
    this.controller,
    this.hint,
    this.icon,
    this.trailing,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.focusNode,
    this.obscure = false,
  });

  final TextEditingController? controller;

  /// A secret: what is typed is hidden.
  final bool obscure;
  final String? hint;
  final IconData? icon;
  final Widget? trailing;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: Radii.input,
      borderSide: BorderSide(color: c, width: w),
    );
    return TextField(
      obscureText: obscure,
      autocorrect: !obscure,
      enableSuggestions: !obscure,
      controller: controller,
      autofocus: autofocus,
      focusNode: focusNode,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: echo.text.body,
      cursorWidth: 1.5,
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: echo.text.body.copyWith(color: p.textTertiary),
        filled: true,
        fillColor: p.surface2,
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 17, color: p.textTertiary),
        prefixIconConstraints: const BoxConstraints(minWidth: 36),
        suffixIcon: trailing == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(right: 8),
                child: trailing,
              ),
        suffixIconConstraints: const BoxConstraints(minHeight: 18),
        constraints: BoxConstraints.tightFor(height: context.scaled(36)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        border: border(p.lineSubtle),
        enabledBorder: border(p.lineSubtle),
        focusedBorder: border(p.focusRing, 1.5),
      ),
    );
  }
}
