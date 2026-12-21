import 'package:flutter/material.dart';

import '../theme.dart';
import '../tokens.dart';

/// A sheet from the bottom of the screen (phones): a handle, an optional
/// title, then [builder]'s content, scrolling when it is tall.
/// [scrollable] false: the content scrolls by itself (a list); give it [expand].
Future<T?> showEchoSheet<T>(BuildContext context, {String? title, required WidgetBuilder builder, bool expand = false, bool scrollable = true}) {
  final echo = context.echo;
  final p = echo.palette;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: p.surface1,
    barrierColor: p.scrim,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    clipBehavior: Clip.antiAlias,
    builder: (context) {
      final content = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: Space.x2, bottom: Space.x3),
            width: 36,
            height: 4,
            decoration: BoxDecoration(color: p.lineStrong, borderRadius: Radii.pill),
          ),
        ),
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x5, 0, Space.x5, Space.x3),
            child: Text(title, style: echo.text.heading),
          ),
        Flexible(
          child: scrollable
              ? SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(Space.x5, 0, Space.x5, Space.x5 + MediaQuery.paddingOf(context).bottom),
                  child: builder(context),
                )
              : builder(context),
        ),
      ]);
      return expand ? FractionallySizedBox(heightFactor: 0.92, child: content) : content;
    },
  );
}
