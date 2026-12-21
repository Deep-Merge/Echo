// An idiom set: phrases for an interview, each with its meaning and the
// sentences you will say it in. Echo voices them in an American English
// voice (offline, on the PC) and makes them a lesson. Typed card by card,
// or pasted as text: Echo writes a prompt for ChatGPT or Claude, and reads
// the answer back into the cards. The draft is kept until the lesson is
// made. The same page edits a lesson made this way, which is then voiced
// again.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/destinations.dart';
import '../../app/preferences.dart';
import '../../data/database_provider.dart';
import '../../data/jobs/job_runner.dart';
import '../../data/lessons/idiom_prompt.dart';
import '../../data/lessons/idiom_set.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../link/phone_link.dart';
import '../../platform/device.dart';

const idiomSetPath = '/library/idioms/new';
String idiomEditPath(String lessonId) => '/library/$lessonId/idioms';

/// The fields of one idiom card.
class _Card {
  _Card([Idiom? i])
      : phrase = TextEditingController(text: i?.phrase),
        meaning = TextEditingController(text: i?.meaning),
        examples = TextEditingController(text: i?.examples.join('\n'));

  final TextEditingController phrase, meaning, examples;
  final key = UniqueKey();

  Idiom get idiom => Idiom(phrase: phrase.text, meaning: meaning.text, examples: examples.text.split('\n'));

  void dispose() {
    phrase.dispose();
    meaning.dispose();
    examples.dispose();
  }
}

class IdiomSetPage extends ConsumerStatefulWidget {
  const IdiomSetPage({super.key, this.lessonId});

  /// Edit this lesson's idioms; null makes a new lesson.
  final String? lessonId;

  @override
  ConsumerState<IdiomSetPage> createState() => _IdiomSetPageState();
}

class _IdiomSetPageState extends ConsumerState<IdiomSetPage> {
  final _title = TextEditingController();
  final _cards = <_Card>[];
  String _voice = ttsVoices.first.id;
  double _speed = 1.0;
  bool _starting = false;
  Timer? _save;

  /// Editing: the set as the lesson has it (to tell whether anything changed);
  /// null until it has loaded.
  IdiomSet? _original;
  bool get _editing => widget.lessonId != null;
  bool get _loading => _editing && _original == null;
  String? _loadError;

  String get _draftKey => _editing ? 'idioms.edit.${widget.lessonId}' : 'idioms.draft';

  @override
  void initState() {
    super.initState();
    _title.addListener(_changed);
    final draft = _readDraft();
    if (!_editing) {
      _fill(draft);
    } else {
      // The lesson as it is, unless an unsaved edit of it is waiting.
      unawaited(idiomSetOf(ref.read(databaseProvider), widget.lessonId!).then((set) {
        if (!mounted) return;
        if (set == null) return setState(() => _loadError = 'This lesson was not made from idioms.');
        setState(() => _original = set);
        _fill(draft ?? set);
      }));
    }
  }

  IdiomSet? _readDraft() {
    final draft = ref.read(sharedPreferencesProvider).getString(_draftKey);
    try {
      return draft == null ? null : IdiomSet.fromJson((jsonDecode(draft) as Map).cast<String, dynamic>());
    } on Object {
      return null;
    }
  }

  void _fill(IdiomSet? set) {
    _title.text = set?.title ?? '';
    _voice = voiceById(set?.voice).id;
    _speed = set?.speed ?? 1.0;
    for (final c in _cards) {
      c.dispose();
    }
    _cards
      ..clear()
      ..addAll([for (final i in set?.idioms ?? const <Idiom>[]) _Card(i)]);
    if (_cards.isEmpty) _cards.add(_Card());
    for (final c in _cards) {
      _listen(c);
    }
    if (mounted) setState(() {});
  }

  /// Editing: anything different from the lesson as it is.
  bool get _changedFromLesson => !_editing || jsonEncode(_set.tidy().toJson()) != jsonEncode(_original?.tidy().toJson());

  @override
  void dispose() {
    _save?.cancel();
    _title.dispose();
    for (final c in _cards) {
      c.dispose();
    }
    super.dispose();
  }

  void _listen(_Card c) {
    c.phrase.addListener(_changed);
    c.meaning.addListener(_changed);
    c.examples.addListener(_changed);
  }

  IdiomSet get _set => IdiomSet(title: _title.text, voice: _voice, speed: _speed, idioms: [for (final c in _cards) c.idiom]);

  /// Something was typed: redraw the summary, and keep the draft shortly after.
  void _changed() {
    if (!mounted) return;
    setState(() {});
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 400), _keepDraft);
  }

  void _keepDraft() {
    if (_loading) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final set = _set;
    if ((set.title.trim().isEmpty && set.idioms.every((i) => i.isEmpty)) || !_changedFromLesson) {
      prefs.remove(_draftKey);
    } else {
      prefs.setString(_draftKey, jsonEncode(set.toJson()));
    }
  }

  void _add([Idiom? idiom]) {
    final c = _Card(idiom);
    _listen(c);
    setState(() => _cards.add(c));
  }

  void _remove(_Card c) {
    setState(() => _cards.remove(c));
    c.dispose();
    if (_cards.isEmpty) _add();
    _changed();
  }

  /// Pasted idioms into the cards. [withPrompt] opens with the prompt for
  /// ChatGPT or Claude, whose answer is then pasted.
  Future<void> _paste({bool withPrompt = false}) async {
    final current = [for (final c in _cards) c.idiom.trimmed()];
    final text = await showEchoSheet<String>(
      context,
      title: withPrompt ? 'Write with ChatGPT or Claude' : 'Paste idioms',
      builder: (_) => _PasteSheet(set: withPrompt ? _set : null, current: current),
    );
    if (text == null || !mounted) return;
    final pasted = parseIdioms(text);
    if (pasted.isEmpty) return;
    final merged = mergeIdioms(current, pasted);
    for (final c in _cards) {
      c.dispose();
    }
    _cards
      ..clear()
      ..addAll([for (final i in merged.idioms) _Card(i)]);
    if (_cards.isEmpty) _cards.add(_Card());
    for (final c in _cards) {
      _listen(c);
    }
    _changed();
    EchoToast.show(context, mergeSummary(merged.added, merged.examples), icon: LucideIcons.clipboardCheck);
  }

  Future<void> _make() async {
    final set = _set;
    if (set.problem != null || _starting || _loading || !_changedFromLesson) return;
    setState(() => _starting = true);
    final router = GoRouter.of(context);
    try {
      if (ref.read(isPhoneProvider)) {
        // The phone has no voice of its own: the PC makes the lesson.
        await ref.read(phoneLinkProvider.notifier).sendScript(set.tidy(), lessonId: widget.lessonId);
      } else if (_editing) {
        await ref.read(jobRunnerProvider.notifier).revoice(widget.lessonId!, set);
      } else {
        await ref.read(jobRunnerProvider.notifier).startScript(set);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _starting = false);
        EchoToast.show(context, '$e', icon: LucideIcons.circleAlert, tone: Tone.record);
      }
      return;
    }
    _save?.cancel();
    await ref.read(sharedPreferencesProvider).remove(_draftKey);
    if (!mounted) return;
    final name = set.tidy().title.isEmpty ? 'your idioms' : set.tidy().title;
    EchoToast.show(context, _editing ? 'Voicing “$name” again. Your earlier practice is kept.' : 'Voicing “$name”. It appears in the Library.',
        icon: LucideIcons.audioLines);
    router.go(Destination.library.path);
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final set = _set;
    final tidy = set.tidy();
    final problem = set.problem;
    final phone = ref.watch(isPhoneProvider);
    final linked = !phone || ref.watch(phoneLinkProvider).pc != null;
    final canMake = problem == null && linked && !_starting && !_loading && _changedFromLesson;
    if (_loadError != null) {
      return PageScaffold(title: 'Edit idioms', child: EmptyState(icon: LucideIcons.circleAlert, title: _loadError!, message: 'Open it in the Editor instead.'));
    }
    if (_loading) return const PageScaffold(title: 'Edit idioms', child: SizedBox.shrink());
    final make = EchoButton(
      label: _starting ? 'Starting…' : (_editing ? 'Save and re-voice' : 'Make lesson'),
      icon: LucideIcons.audioLines,
      variant: EchoButtonVariant.primary,
      shortcut: 'Ctrl Enter',
      onPressed: canMake ? _make : null,
    );

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): _make},
      child: PageScaffold(
        overline: _editing ? 'IDIOM LESSON' : 'NEW LESSON',
        title: _editing ? 'Edit idioms' : 'Idiom set',
        subtitle: _editing
            ? 'Change, add or remove idioms and examples. Echo voices the lesson again; your earlier practice stays in its history.'
            : 'Phrases you want to use, each with its meaning and sentences you would say it in. '
                'Echo voices them in an American English voice and makes them a lesson. Five or six idioms a lesson works well.',
        scrollable: true,
        maxContentWidth: 860,
        actions: [
          EchoButton(label: 'Write with AI', icon: LucideIcons.sparkles, onPressed: () => _paste(withPrompt: true)),
          EchoButton(label: 'Paste text', icon: LucideIcons.clipboardPaste, onPressed: _paste),
          if (!context.compact) make,
        ],
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          EchoTextField(controller: _title, hint: 'Title, e.g. Interview: teamwork', icon: LucideIcons.type),
          const SizedBox(height: Space.x5),
          _Label('VOICE'),
          const SizedBox(height: Space.x2),
          LayoutBuilder(builder: (context, box) {
            // An even grid: three across, two on a phone.
            final across = context.compact ? 2 : 3;
            final width = (box.maxWidth - (across - 1) * Space.x2) / across;
            return Wrap(spacing: Space.x2, runSpacing: Space.x2, children: [
              for (final v in ttsVoices)
                SizedBox(
                  width: width,
                  child: _VoiceChip(
                    voice: v,
                    selected: v.id == _voice,
                    onPressed: () {
                      setState(() => _voice = v.id);
                      _changed();
                    },
                  ),
                ),
            ]);
          }),
          const SizedBox(height: Space.x4),
          Row(children: [
            _Label('SPEED'),
            const SizedBox(width: Space.x3),
            SegmentedControl<double>(
              segments: [for (final (_, s) in ttsSpeeds) s],
              value: _speed,
              onChanged: (s) {
                setState(() => _speed = s);
                _changed();
              },
              labelBuilder: (s) => ttsSpeeds.firstWhere((e) => e.$2 == s).$1,
            ),
          ]),
          const SizedBox(height: Space.x6),
          Row(children: [
            _Label('IDIOMS'),
            const Spacer(),
            Text(
              '${tidy.idioms.length} ${tidy.idioms.length == 1 ? 'idiom' : 'idioms'} · ${tidy.lineCount} ${tidy.lineCount == 1 ? 'line' : 'lines'} to practise',
              style: echo.text.caption.copyWith(color: p.textSecondary),
            ),
          ]),
          const SizedBox(height: Space.x2),
          for (var k = 0; k < _cards.length; k++) ...[
            _IdiomCard(key: _cards[k].key, number: k + 1, card: _cards[k], onRemove: () => _remove(_cards[k])),
            const SizedBox(height: Space.x3),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: EchoButton(label: 'Add idiom', icon: LucideIcons.plus, variant: EchoButtonVariant.ghost, onPressed: () => _add()),
          ),
          const SizedBox(height: Space.x5),
          _Note(
            icon: LucideIcons.info,
            text: 'Synthetic voice: natural, but a model’s reading, not a person’s. Each line gets one neutral delivery. '
                'Lessons made from it are labelled as such.',
          ),
          if (!linked) ...[
            const SizedBox(height: Space.x3),
            _Note(icon: LucideIcons.monitorSmartphone, text: 'The voice runs on your PC. Pair with Echo on your PC in Phone & PC first.', tone: p.caution),
          ] else if (problem != null && !set.idioms.every((i) => i.isEmpty)) ...[
            const SizedBox(height: Space.x3),
            _Note(icon: LucideIcons.circleAlert, text: problem, tone: p.caution),
          ],
          if (context.compact) ...[
            const SizedBox(height: Space.x4),
            SizedBox(height: 48, child: make),
          ],
          const SizedBox(height: Space.x6),
        ]),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: context.echo.text.overline.copyWith(color: context.echo.palette.textTertiary));
}

class _VoiceChip extends StatelessWidget {
  const _VoiceChip({required this.voice, required this.selected, required this.onPressed});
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
        child: Row(children: [
          Icon(selected ? LucideIcons.circleCheck : LucideIcons.audioLines, size: 16, color: selected ? p.reference : p.textTertiary),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(voice.name, style: echo.text.label.copyWith(color: selected ? p.reference : p.textPrimary)),
              Text(voice.description, style: echo.text.caption.copyWith(color: p.textSecondary, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _IdiomCard extends StatelessWidget {
  const _IdiomCard({super.key, required this.number, required this.card, required this.onRemove});
  final int number;
  final _Card card;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x3, Space.x4),
      decoration: BoxDecoration(color: p.surface1, borderRadius: Radii.card, border: Border.all(color: p.lineSubtle)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.referenceSoft, shape: BoxShape.circle),
            child: Text('$number', style: echo.text.caption.copyWith(color: p.reference, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: Space.x2),
          Text('Idiom $number', style: echo.text.label),
          const Spacer(),
          EchoIconButton(icon: LucideIcons.x, tooltip: 'Remove idiom $number', size: 32, iconSize: 16, onPressed: onRemove),
        ]),
        const SizedBox(height: Space.x3),
        _Field(controller: card.phrase, hint: 'Phrase, e.g. touch base', label: 'Phrase of idiom $number', strong: true),
        const SizedBox(height: Space.x2),
        _Field(controller: card.meaning, hint: 'Meaning, e.g. make brief contact', label: 'Meaning of idiom $number'),
        const SizedBox(height: Space.x2),
        _Field(
          controller: card.examples,
          hint: 'Example sentences, one per line\ne.g. I just wanted to touch base about the timeline.',
          label: 'Examples for idiom $number',
          lines: 3,
        ),
      ]),
    );
  }
}

/// A text field in Echo's style that can grow to several lines.
class _Field extends StatelessWidget {
  const _Field({required this.controller, required this.hint, required this.label, this.lines = 1, this.strong = false});
  final TextEditingController controller;
  final String hint;
  final String label;
  final int lines;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: Radii.input, borderSide: BorderSide(color: c, width: w));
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

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.tone});
  final IconData icon;
  final String text;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final c = tone ?? p.textTertiary;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 14, color: c)),
      const SizedBox(width: Space.x2),
      Expanded(child: Text(text, style: echo.text.caption.copyWith(color: tone ?? p.textSecondary))),
    ]);
  }
}

/// What a paste did, said in a few words.
String mergeSummary(int idioms, int examples) {
  String n(int k, String one) => '$k ${k == 1 ? one : '${one}s'}';
  if (idioms == 0 && examples == 0) return 'Nothing new: those are all in the set already';
  if (idioms == 0) return '${n(examples, 'example')} added to your idioms';
  return examples == 0 ? '${n(idioms, 'idiom')} added' : '${n(idioms, 'idiom')} and ${n(examples, 'example')} added';
}

const _aboutKey = 'idioms.about';

/// A box to paste a whole set into, with the format shown. Given [set], it
/// opens with the prompt that asks ChatGPT or Claude for that set.
class _PasteSheet extends ConsumerStatefulWidget {
  const _PasteSheet({required this.set, required this.current});

  /// The set as it is, for the prompt; null pastes only.
  final IdiomSet? set;

  /// The cards already filled, to tell what a paste adds.
  final List<Idiom> current;

  @override
  ConsumerState<_PasteSheet> createState() => _PasteSheetState();
}

class _PasteSheetState extends ConsumerState<_PasteSheet> {
  final _text = TextEditingController();
  final _about = TextEditingController();
  int _examples = 3;
  int _idioms = 5;
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void initState() {
    super.initState();
    _about.text = ref.read(sharedPreferencesProvider).getString(_aboutKey) ?? '';
    _text.addListener(() => setState(() {}));
    _about.addListener(() {
      setState(() => _copied = false);
      ref.read(sharedPreferencesProvider).setString(_aboutKey, _about.text.trim());
    });
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    _text.dispose();
    _about.dispose();
    super.dispose();
  }

  String get _prompt => idiomPrompt(widget.set!, examples: _examples, idioms: _idioms, about: _about.text);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _prompt));
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _pasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && mounted) _text.text = data!.text!;
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final found = parseIdioms(_text.text);
    final merged = mergeIdioms(widget.current, found);
    final set = widget.set;
    final phrases = [for (final i in widget.current) if (i.phrase.isNotEmpty) i.phrase];

    Widget step(int n, String title, String hint) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.referenceSoft, shape: BoxShape.circle),
            child: Text('$n', style: echo.text.caption.copyWith(color: p.reference, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: echo.text.label),
              const SizedBox(height: 2),
              Text(hint, style: echo.text.caption.copyWith(color: p.textSecondary)),
            ]),
          ),
        ]);
    Widget option(String label, Widget control) => Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.x2, runSpacing: Space.x1, children: [
          Text(label.toUpperCase(), style: echo.text.overline.copyWith(color: p.textTertiary)),
          control,
        ]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (set != null) ...[
        step(
          1,
          'Copy the prompt',
          phrases.isEmpty
              ? 'No idioms yet: the AI chooses them${set.title.trim().isEmpty ? '' : ' for “${set.title.trim()}”'}. Paste the prompt into ChatGPT or Claude.'
              : 'It asks for ${phrases.length == 1 ? '“${phrases.single}”' : 'your ${phrases.length} idioms'}, in the format Echo reads. Paste it into ChatGPT or Claude.',
        ),
        const SizedBox(height: Space.x3),
        Padding(
          padding: const EdgeInsets.only(left: 22 + Space.x3),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: Space.x5, runSpacing: Space.x2, children: [
              option(
                'Examples each',
                SegmentedControl<int>(
                  segments: promptExampleChoices,
                  value: _examples,
                  onChanged: (v) => setState(() {
                    _examples = v;
                    _copied = false;
                  }),
                ),
              ),
              if (phrases.isEmpty)
                option(
                  'Idioms',
                  SegmentedControl<int>(
                    segments: promptIdiomChoices,
                    value: _idioms,
                    onChanged: (v) => setState(() {
                      _idioms = v;
                      _copied = false;
                    }),
                  ),
                ),
            ]),
            const SizedBox(height: Space.x3),
            EchoTextField(controller: _about, icon: LucideIcons.user, hint: 'About you, e.g. senior designer'),
            const SizedBox(height: Space.x3),
            Container(
              constraints: const BoxConstraints(maxHeight: 150),
              decoration: BoxDecoration(color: p.surface2, borderRadius: Radii.input, border: Border.all(color: p.lineSubtle)),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.x3),
                child: Text(_prompt, style: echo.text.mono.copyWith(color: p.textSecondary, fontSize: 11.5, height: 1.45)),
              ),
            ),
            const SizedBox(height: Space.x3),
            Align(
              alignment: Alignment.centerLeft,
              child: EchoButton(
                label: _copied ? 'Copied' : 'Copy prompt',
                icon: _copied ? LucideIcons.check : LucideIcons.copy,
                variant: EchoButtonVariant.secondary,
                onPressed: _copy,
              ),
            ),
          ]),
        ),
        const SizedBox(height: Space.x5),
        step(2, 'Paste the answer', 'Copy the whole answer (in ChatGPT, Copy code) and paste it below. Idioms you already have get the new examples.'),
        const SizedBox(height: Space.x3),
      ] else ...[
        Text('One idiom per block, a blank line between them. The first line is the phrase, with its meaning after “=”; '
            'the lines under it are example sentences.',
            style: echo.text.bodySecondary),
        const SizedBox(height: Space.x2),
        Container(
          padding: const EdgeInsets.all(Space.x3),
          decoration: BoxDecoration(color: p.surface2, borderRadius: Radii.input),
          child: Text(
            'touch base = make brief contact\nI just wanted to touch base about the timeline.\nLet’s touch base next week.\n\n'
            'hit the ground running = start fast and well\nI’m ready to hit the ground running.',
            style: echo.text.mono.copyWith(color: p.textSecondary, fontSize: 12),
          ),
        ),
        const SizedBox(height: Space.x3),
      ],
      Padding(
        padding: EdgeInsets.only(left: set != null ? 22 + Space.x3 : 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Field(controller: _text, hint: 'Paste here', label: 'Idioms as text', lines: set != null ? 6 : 8),
          const SizedBox(height: Space.x3),
          Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.x2, runSpacing: Space.x2, children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 200),
              child: Text(
                _text.text.trim().isEmpty
                    ? 'Nothing pasted yet.'
                    : found.isEmpty
                        ? 'No idioms found. Each needs a line like “phrase = meaning”.'
                        : mergeSummary(merged.added, merged.examples).replaceFirst(' added', ' to add'),
                style: echo.text.caption.copyWith(color: found.isEmpty && _text.text.trim().isNotEmpty ? p.caution : p.textSecondary),
              ),
            ),
            if (_text.text.trim().isEmpty) EchoButton(label: 'Paste', icon: LucideIcons.clipboardPaste, variant: EchoButtonVariant.ghost, onPressed: _pasteClipboard),
            EchoButton(label: 'Cancel', variant: EchoButtonVariant.ghost, onPressed: () => Navigator.of(context).pop()),
            EchoButton(
              label: 'Add to the set',
              icon: LucideIcons.plus,
              variant: EchoButtonVariant.primary,
              onPressed: found.isEmpty ? null : () => Navigator.of(context).pop(_text.text),
            ),
          ]),
        ]),
      ),
    ]);
  }
}
