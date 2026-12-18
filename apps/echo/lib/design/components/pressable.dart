import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../tokens.dart';

/// Visual state passed to [Pressable.builder].
class PressState {
  const PressState({
    required this.hovered,
    required this.pressed,
    required this.focused,
    required this.enabled,
  });
  final bool hovered;
  final bool pressed;
  final bool focused;
  final bool enabled;
}

/// Shared interaction base for every clickable Echo control: hover, press,
/// keyboard focus (Enter/Space), focus ring, disabled state and a subtle
/// press scale. Keeps all controls feeling identical.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.builder,
    this.onPressed,
    this.semanticLabel,
    this.tooltip,
    this.borderRadius = Radii.input,
    this.pressScale = 0.98,
    this.cursor = SystemMouseCursors.click,
    this.autofocus = false,
    this.focusNode,
    this.isToggled,
  });

  final Widget Function(BuildContext context, PressState state) builder;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final String? tooltip;
  final BorderRadius borderRadius;
  final double pressScale;
  final MouseCursor cursor;
  final bool autofocus;
  final FocusNode? focusNode;

  /// Non-null for toggle buttons; exposed to screen readers.
  final bool? isToggled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _activate() {
    if (!_enabled) return;
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final state = PressState(
      hovered: _hovered && _enabled,
      pressed: _pressed && _enabled,
      focused: _focused,
      enabled: _enabled,
    );
    Widget child = FocusableActionDetector(
      enabled: _enabled,
      autofocus: widget.autofocus,
      focusNode: widget.focusNode,
      mouseCursor: _enabled ? widget.cursor : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _activate();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: _enabled ? _activate : null,
        child: AnimatedScale(
          scale: state.pressed ? widget.pressScale : 1,
          duration: echo.motion(Motion.fast),
          curve: Motion.standard,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              border: _focused
                  ? Border.all(color: echo.palette.focusRing, width: 2)
                  : null,
            ),
            child: Opacity(
              opacity: _enabled ? 1 : 0.42,
              child: widget.builder(context, state),
            ),
          ),
        ),
      ),
    );
    child = Semantics(
      button: true,
      enabled: _enabled,
      toggled: widget.isToggled,
      label: widget.semanticLabel,
      child: child,
    );
    if (widget.tooltip != null) {
      child = Tooltip(message: widget.tooltip!, child: child);
    }
    return child;
  }
}
