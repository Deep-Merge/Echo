import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';

/// Standard screen layout inside the content sheet: display title,
/// optional subtitle, trailing actions, then content.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.overline,
    this.actions = const [],
    this.scrollable = false,
    this.maxContentWidth = 1200,
  });

  final String title;
  final String? subtitle;
  final String? overline;
  final List<Widget> actions;
  final Widget child;
  final bool scrollable;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    if (context.compact) return _compact(context);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.x6,
        Space.x6,
        Space.x6,
        Space.x5,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overline != null) ...[
                  Text(overline!.toUpperCase(), style: echo.text.overline),
                  const SizedBox(height: Space.x1),
                ],
                Semantics(
                  header: true,
                  child: Text(title, style: echo.text.displaySmall),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: Space.x1),
                  Text(subtitle!, style: echo.text.bodySecondary),
                ],
              ],
            ),
          ),
          for (final (i, a) in actions.indexed) ...[
            if (i > 0) const SizedBox(width: Space.x2),
            a,
          ],
        ],
      ),
    );
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(Space.x6, 0, Space.x6, Space.x6),
      child: child,
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: scrollable
            ? ListView(padding: EdgeInsets.zero, children: [header, body])
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(child: body),
                ],
              ),
      ),
    );
  }

  /// Phone: a tighter frame; the actions go under the title.
  Widget _compact(BuildContext context) {
    final echo = context.echo;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x5, Space.x4, Space.x4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (overline != null) ...[
          Text(overline!.toUpperCase(), style: echo.text.overline),
          const SizedBox(height: Space.x1),
        ],
        Semantics(header: true, child: Text(title, style: echo.text.displaySmall.copyWith(fontSize: 28, height: 1.15))),
        if (subtitle != null) ...[
          const SizedBox(height: Space.x1),
          Text(subtitle!, style: echo.text.bodySecondary),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: Space.x3),
          Wrap(spacing: Space.x2, runSpacing: Space.x2, children: actions),
        ],
      ]),
    );
    final body = Padding(padding: const EdgeInsets.fromLTRB(Space.x4, 0, Space.x4, Space.x5), child: child);
    return scrollable
        ? ListView(padding: EdgeInsets.zero, children: [header, body])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header, Expanded(child: body)]);
  }
}
