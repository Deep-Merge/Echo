import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// Makes the whole window a drop target for media files. While a drag hovers
/// it shows a quiet overlay; a drop hands the first file to [onFile] (the
/// New lesson dialog decides whether Echo can read it).
class FileDropZone extends StatefulWidget {
  const FileDropZone({super.key, required this.child, required this.onFile});

  final Widget child;
  final void Function(String path) onFile;

  @override
  State<FileDropZone> createState() => _FileDropZoneState();
}

class _FileDropZoneState extends State<FileDropZone> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return DropTarget(
      onDragEntered: (_) => setState(() => _over = true),
      onDragExited: (_) => setState(() => _over = false),
      onDragDone: (details) {
        setState(() => _over = false);
        final paths = [for (final f in details.files) f.path].where((x) => x.isNotEmpty).toList();
        if (paths.isNotEmpty) widget.onFile(paths.first);
      },
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _over ? 1 : 0,
                duration: echo.motion(Motion.fast),
                child: Container(
                  color: p.scrim,
                  alignment: Alignment.center,
                  child: Container(
                    width: 420,
                    padding: const EdgeInsets.all(Space.x6),
                    decoration: BoxDecoration(
                      color: p.bgRaised,
                      borderRadius: Radii.dialog,
                      border: Border.all(color: p.reference, width: 2),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.fileAudio, size: 36, color: p.reference),
                        const SizedBox(height: Space.x3),
                        Text('Drop to make a lesson', style: echo.text.title),
                        const SizedBox(height: Space.x1),
                        Text('Audio or video with speech in it.', style: echo.text.body.copyWith(color: p.textSecondary)),
                        const SizedBox(height: Space.x3),
                        const Pill('Echo keeps its own copy', tone: Tone.reference),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
