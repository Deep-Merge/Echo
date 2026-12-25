import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';
import 'buttons.dart';
import 'inputs.dart';

/// Small modal asking for one line of text.
Future<String?> showTextPrompt(BuildContext context, {required String title, required String initial, required String action}) =>
    _modal<String>(
      context,
      title: title,
      body: (ctx) => _TextPrompt(initial: initial, action: action),
      actions: (ctx) => const [],
    );

/// Owns its controller, so it lives exactly as long as the dialog (including
/// the exit animation, which still builds the field).
class _TextPrompt extends StatefulWidget {
  const _TextPrompt({required this.initial, required this.action});
  final String initial;
  final String action;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EchoTextField(controller: _controller, autofocus: true, onSubmitted: (v) => Navigator.of(context).pop(v)),
          const SizedBox(height: Space.x5),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              EchoButton(label: 'Cancel', variant: EchoButtonVariant.ghost, onPressed: () => Navigator.of(context).pop()),
              const SizedBox(width: Space.x2),
              EchoButton(label: widget.action, variant: EchoButtonVariant.primary, onPressed: () => Navigator.of(context).pop(_controller.text)),
            ],
          ),
        ],
      );
}

Future<bool?> showConfirm(BuildContext context, {required String title, required String message, required String action}) => _modal<bool>(
      context,
      title: title,
      body: (ctx) => Text(message, style: ctx.echo.text.body.copyWith(color: ctx.echo.palette.textSecondary)),
      actions: (ctx) => [
        EchoButton(label: 'Cancel', variant: EchoButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
        EchoButton(label: action, variant: EchoButtonVariant.record, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );

Future<T?> _modal<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext) body,
  required List<Widget> Function(BuildContext) actions,
}) {
  final echo = context.echo;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: echo.palette.scrim,
    transitionDuration: echo.motion(Motion.fast),
    pageBuilder: (ctx, _, _) => Center(
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          width: 440,
          padding: const EdgeInsets.all(Space.x5),
          decoration: BoxDecoration(
            color: echo.palette.bgRaised,
            borderRadius: Radii.dialog,
            border: Border.all(color: echo.palette.lineStrong),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: echo.text.heading),
              const SizedBox(height: Space.x3),
              body(ctx),
              if (actions(ctx) case final row when row.isNotEmpty) ...[
                const SizedBox(height: Space.x5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [for (final (i, a) in row.indexed) ...[if (i > 0) const SizedBox(width: Space.x2), a]],
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, child) => FadeTransition(opacity: anim, child: child),
  );
}
