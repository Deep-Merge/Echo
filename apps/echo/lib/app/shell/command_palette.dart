import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

class PaletteCommand {
  const PaletteCommand({
    required this.title,
    required this.icon,
    required this.run,
    this.subtitle,
    this.group = 'Go to',
    this.shortcut,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final String group;
  final String? shortcut;
  final VoidCallback run;
}

/// Ctrl+K command palette: fuzzy filter, arrow-key selection, Enter to run.
Future<void> showCommandPalette(
  BuildContext context,
  List<PaletteCommand> commands,
) {
  final echo = context.echo;
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close command palette',
    barrierColor: echo.palette.scrim,
    transitionDuration: echo.motion(Motion.medium),
    pageBuilder: (context, _, _) => _CommandPalette(commands: commands),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Motion.standard);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 0.98, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _CommandPalette extends StatefulWidget {
  const _CommandPalette({required this.commands});
  final List<PaletteCommand> commands;

  @override
  State<_CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<_CommandPalette> {
  final _query = TextEditingController();
  int _selected = 0;

  List<PaletteCommand> get _results {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return widget.commands;
    final scored = <(int, PaletteCommand)>[];
    for (final c in widget.commands) {
      final s = _score('${c.title} ${c.subtitle ?? ''}'.toLowerCase(), q);
      if (s > 0) scored.add((s, c));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final s in scored) s.$2];
  }

  /// Prefix > word start > substring > ordered subsequence.
  static int _score(String text, String q) {
    if (text.startsWith(q)) return 100;
    if (text.contains(' $q')) return 80;
    if (text.contains(q)) return 60;
    var i = 0;
    for (final ch in text.runes) {
      if (i < q.length && ch == q.codeUnitAt(i)) i++;
    }
    return i == q.length ? 20 : 0;
  }

  void _run(PaletteCommand c) {
    Navigator.of(context).pop();
    c.run();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final results = _results;
    _selected = _selected.clamp(0, results.isEmpty ? 0 : results.length - 1);

    return Align(
      alignment: const Alignment(0, -0.55),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => setState(
            () => _selected = (_selected + 1).clamp(0, results.length - 1),
          ),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => setState(
            () => _selected = (_selected - 1).clamp(0, results.length - 1),
          ),
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).pop(),
        },
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            width: 580,
            constraints: const BoxConstraints(maxHeight: 440),
            decoration: BoxDecoration(
              color: p.bgRaised,
              borderRadius: Radii.dialog,
              border: Border.all(color: p.lineStrong),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.isDark ? 0.5 : 0.15),
                  blurRadius: 40,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(Space.x3),
                  child: EchoTextField(
                    controller: _query,
                    autofocus: true,
                    hint: 'Search lessons, screens and actions',
                    icon: LucideIcons.search,
                    trailing: const Keycap('Esc'),
                    onChanged: (_) => setState(() => _selected = 0),
                    onSubmitted: (_) {
                      if (results.isNotEmpty) _run(results[_selected]);
                    },
                  ),
                ),
                Divider(height: 1, color: p.lineSubtle),
                Flexible(
                  child: results.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(Space.x6),
                          child: Text(
                            'No matches',
                            style: echo.text.bodySecondary,
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(Space.x2),
                          itemCount: results.length,
                          itemBuilder: (context, i) {
                            final c = results[i];
                            final showGroup =
                                i == 0 || results[i - 1].group != c.group;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (showGroup)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      10,
                                      8,
                                      10,
                                      4,
                                    ),
                                    child: Text(
                                      c.group.toUpperCase(),
                                      style: echo.text.overline,
                                    ),
                                  ),
                                _PaletteRow(
                                  command: c,
                                  selected: i == _selected,
                                  onHover: () => setState(() => _selected = i),
                                  onTap: () => _run(c),
                                ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
    required this.command,
    required this.selected,
    required this.onHover,
    required this.onTap,
  });

  final PaletteCommand command;
  final bool selected;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return MouseRegion(
      onEnter: (_) => onHover(),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: echo.motion(Motion.fast),
          height: context.scaled(44),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? p.surface2 : Colors.transparent,
            borderRadius: Radii.input,
          ),
          child: Row(
            children: [
              Icon(
                command.icon,
                size: 18,
                color: selected ? p.reference : p.textSecondary,
              ),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(command.title, style: echo.text.label),
                    if (command.subtitle != null)
                      Text(
                        command.subtitle!,
                        style: echo.text.caption.copyWith(
                          color: p.textTertiary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (command.shortcut != null) Keycap(command.shortcut!),
              if (selected) ...[
                const SizedBox(width: Space.x2),
                Icon(
                  LucideIcons.cornerDownLeft,
                  size: 14,
                  color: p.textTertiary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
