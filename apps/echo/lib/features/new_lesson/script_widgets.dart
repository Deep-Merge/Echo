// Pieces shared by the pages that write a script lesson (idioms, a
// conversation): section labels, voice choice, text fields and notes.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/lessons/idiom_set.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

class ScriptLabel extends StatelessWidget {
  const ScriptLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: context.echo.text.overline.copyWith(color: context.echo.palette.textTertiary));
}

class VoiceChip extends StatelessWidget {
  const VoiceChip({super.key, required this.voice, required this.selected, required this.onPressed});
  final TtsVoice voice;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onPressed,
      isToggled: selected,
      semanticLabel: 'Voice ${voice.name}, ${voice.description}',
      builder: (context, s) => AnimatedContainer(
        duration: echo.motion(Motion.fast),
        padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
        decoration: BoxDecoration(
          color: selected ? p.referenceSoft : (s.hovered ? p.surface2 : p.surface1),
          borderRadius: Radii.input,
          border: Border.all(color: selected ? p.reference : p.lineSubtle, width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(selected ? LucideIcons.circleCheck : LucideIcons.audioLines, size: 16, color: selected ? p.reference : p.textTertiary),
            const SizedBox(width: Space.x2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(voice.name, style: echo.text.label.copyWith(color: selected ? p.reference : p.textPrimary)),
                  Text(
                    voice.description,
                    style: echo.text.caption.copyWith(color: p.textSecondary, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A text field in Echo's style that can grow to several lines.
class ScriptField extends StatelessWidget {
  const ScriptField({super.key, required this.controller, required this.hint, required this.label, this.lines = 1, this.strong = false});
  final TextEditingController controller;
  final String hint;
  final String label;
  final int lines;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: Radii.input,
      borderSide: BorderSide(color: c, width: w),
    );
    final style = strong ? echo.text.body.copyWith(fontWeight: FontWeight.w600) : echo.text.body;
    return Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        minLines: lines,
        maxLines: lines == 1 ? 1 : null,
        keyboardType: lines == 1 ? TextInputType.text : TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        style: style,
        cursorWidth: 1.5,
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintMaxLines: lines,
          hintStyle: echo.text.body.copyWith(color: p.textTertiary),
          filled: true,
          fillColor: p.surface2,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: border(p.lineSubtle),
          enabledBorder: border(p.lineSubtle),
          focusedBorder: border(p.focusRing, 1.5),
        ),
      ),
    );
  }
}

class ScriptNote extends StatelessWidget {
  const ScriptNote({super.key, required this.icon, required this.text, this.tone});
  final IconData icon;
  final String text;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final c = tone ?? p.textTertiary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 14, color: c),
        ),
        const SizedBox(width: Space.x2),
        Expanded(
          child: Text(text, style: echo.text.caption.copyWith(color: tone ?? p.textSecondary)),
        ),
      ],
    );
  }
}
