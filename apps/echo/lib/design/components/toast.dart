import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../theme.dart';
import '../tokens.dart';
import 'indicators.dart';

/// Transient notice at the bottom of the window (device changes, saved
/// items). One at a time; a new toast replaces the current one. Announced
/// to screen readers.
abstract final class EchoToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(
    BuildContext context,
    String message, {
    IconData? icon,
    Tone tone = Tone.neutral,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    dismiss();
    final key = GlobalKey<_ToastState>();
    _entry = OverlayEntry(
      builder: (_) => _Toast(key: key, message: message, icon: icon, tone: tone),
    );
    overlay.insert(_entry!);
    SemanticsService.sendAnnouncement(View.of(context), message, Directionality.of(context));
    _timer = Timer(duration, () async {
      await key.currentState?.hide();
      dismiss();
    });
  }

  static void dismiss() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

class _Toast extends StatefulWidget {
  const _Toast({super.key, required this.message, required this.icon, required this.tone});
  final String message;
  final IconData? icon;
  final Tone tone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Motion.slow);

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  Future<void> hide() => _c.reverse();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final (fg, _) = widget.tone.colors(context);
    final t = CurvedAnimation(parent: _c, curve: Motion.standard);
    return Positioned(
      left: 0,
      right: 0,
      bottom: Space.x6,
      child: Center(
        child: FadeTransition(
          opacity: t,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(t),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
                decoration: BoxDecoration(
                  color: p.bgRaised,
                  borderRadius: Radii.card,
                  border: Border.all(color: p.lineStrong),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: p.isDark ? 0.45 : 0.15),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 18, color: widget.tone == Tone.neutral ? p.textSecondary : fg),
                      const SizedBox(width: Space.x3),
                    ],
                    Flexible(child: Text(widget.message, style: echo.text.body)),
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
