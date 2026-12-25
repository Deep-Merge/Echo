// A conversation to role-play: lines that start with who says them
// ("Interviewer: …", "You: …"), each person in their own voice, and the
// idioms it practises. Pasted or typed, or written by ChatGPT or Claude from
// Echo's prompt. Echo voices it on the PC; in the Studio the learner's lines
// are practised and the others' lines are heard before them. The same page
// edits a lesson made this way, which is then voiced again.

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
import '../../data/lessons/conversation.dart';
import '../../data/lessons/conversation_prompt.dart';
import '../../data/lessons/idiom_set.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../link/phone_link.dart';
import '../../platform/device.dart';
import 'script_widgets.dart';

const conversationPath = '/library/conversation/new';
String conversationEditPath(String lessonId) => '/library/$lessonId/conversation';

class ConversationPage extends ConsumerStatefulWidget {
  const ConversationPage({super.key, this.lessonId});

  /// Edit this lesson's conversation; null makes a new lesson.
  final String? lessonId;

  @override
  ConsumerState<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends ConsumerState<ConversationPage> {
  final _title = TextEditingController();
  final _script = TextEditingController();
  final _idioms = TextEditingController();
  double _speed = defaultTtsSpeed;

  /// Voice and role chosen per person, by name (lower case).
  final _choices = <String, ConversationSpeaker>{};

  /// The conversation as lines, one card per turn; or, to paste or type a
  /// whole conversation, as text.
  bool _asText = true;
  final _lines = <_Line>[];
  bool _starting = false;
  Timer? _save;

  Conversation? _original;
  bool get _editing => widget.lessonId != null;
  bool get _loading => _editing && _original == null;
  String? _loadError;

  String get _draftKey => _editing ? 'conversation.edit.${widget.lessonId}' : 'conversation.draft';

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _script, _idioms]) {
      c.addListener(_changed);
    }
    final draft = _readDraft();
    if (!_editing) {
      _fill(draft);
    } else {
      unawaited(conversationOf(ref.read(databaseProvider), widget.lessonId!).then((c) {
        if (!mounted) return;
        if (c == null) return setState(() => _loadError = 'This lesson was not made from a conversation.');
        setState(() => _original = c);
        _fill(draft ?? c);
      }));
    }
  }

  Conversation? _readDraft() {
    final draft = ref.read(sharedPreferencesProvider).getString(_draftKey);
    try {
      return draft == null ? null : Conversation.fromJson((jsonDecode(draft) as Map).cast<String, dynamic>());
    } on Object {
      return null;
    }
  }

  void _fill(Conversation? c) {
    _title.text = c?.title ?? '';
    _speed = ttsSpeedOf(c?.speed);
    _choices
      ..clear()
      ..addAll({for (final s in c?.speakers ?? const <ConversationSpeaker>[]) s.name.toLowerCase(): s});
    _script.text = c == null ? '' : [for (final t in c.turns) '${c.speakers[t.speaker].name}: ${t.text}'].join('\n');
    _idioms.text = c == null ? '' : _idiomText(c.idioms);
    if (c != null && c.turns.isNotEmpty) {
      _showLines([for (final t in c.turns) (c.speakers[t.speaker].name, t.text)]);
    } else {
      _clearLines();
      _asText = true;
    }
    if (mounted) setState(() {});
  }

  void _clearLines() {
    final gone = [..._lines];
    _lines.clear();
    // Their fields let go of them in the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final l in gone) {
        l.dispose();
      }
    });
  }

  void _showLines(List<(String, String)> turns) {
    _clearLines();
    _lines.addAll([for (final (who, said) in turns) _line(who, said)]);
    _asText = false;
  }

  _Line _line(String who, String text) => _Line(who, text)..text.addListener(_changed);

  static String _said(_Line l) => l.text.text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');

  /// Lines or text: both are the same conversation.
  void _view(bool asText) {
    if (asText == _asText) return;
    if (asText) {
      _script.text = [
        for (final l in _lines)
          if (_said(l).isNotEmpty) '${l.who}: ${_said(l)}',
      ].join('\n');
      _clearLines();
      _asText = true;
    } else {
      final pasted = parseConversation(_script.text);
      _addIdioms(pasted.idioms);
      _showLines(pasted.turns);
    }
    setState(() {});
  }

  void _insert(int at, String who) {
    final l = _line(who, '');
    setState(() => _lines.insert(at, l));
    WidgetsBinding.instance.addPostFrameCallback((_) => l.focus.requestFocus());
    _changed();
  }

  void _remove(_Line l) {
    setState(() => _lines.remove(l));
    WidgetsBinding.instance.addPostFrameCallback((_) => l.dispose());
    _changed();
  }

  void _addIdioms(List<Idiom> idioms) {
    final have = _listedIdioms(_idioms.text);
    final keys = {for (final i in have) idiomKey(i.phrase)};
    final added = [for (final i in idioms) if (keys.add(idiomKey(i.phrase))) i];
    if (added.isNotEmpty) _idioms.text = _idiomText([...have, ...added]);
  }

  static String _idiomText(List<Idiom> idioms) =>
      [for (final i in idioms) i.meaning.isEmpty ? i.phrase : '${i.phrase} = ${i.meaning}'].join('\n');

  @override
  void dispose() {
    _save?.cancel();
    _title.dispose();
    _script.dispose();
    _idioms.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// The conversation as the page has it.
  Conversation get _conversation {
    final pasted = _asText
        ? parseConversation(_script.text)
        : (
            turns: [
              for (final l in _lines)
                if (_said(l).isNotEmpty) (l.who, _said(l)),
            ],
            idioms: const <Idiom>[],
          );
    final listed = <Idiom>[];
    final seen = <String>{};
    for (final i in [..._listedIdioms(_idioms.text), ...pasted.idioms]) {
      if (seen.add(idiomKey(i.phrase))) listed.add(i);
    }
    final previous = Conversation(title: '', speakers: _choices.values.toList(), turns: const []);
    final c = conversationFrom((turns: pasted.turns, idioms: listed), previous: previous, title: _title.text, speed: _speed);
    return c;
  }

  /// "phrase = meaning" per line; a bare phrase is fine.
  static List<Idiom> _listedIdioms(String text) => [
        for (final raw in text.split('\n'))
          if (tidyPastedLine(raw) case final l? when !l.endsWith(':'))
            l.contains('=')
                ? Idiom(phrase: l.substring(0, l.indexOf('=')).trim(), meaning: l.substring(l.indexOf('=') + 1).trim())
                : Idiom(phrase: l),
      ];

  bool get _changedFromLesson => !_editing || jsonEncode(_conversation.tidy().toJson()) != jsonEncode(_original?.tidy().toJson());

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 400), _keepDraft);
  }

  void _keepDraft() {
    if (_loading) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final c = _conversation;
    if ((c.title.trim().isEmpty && c.turns.isEmpty && c.idioms.isEmpty) || !_changedFromLesson) {
      prefs.remove(_draftKey);
    } else {
      prefs.setString(_draftKey, jsonEncode(c.toJson()));
    }
  }

  void _choose(ConversationSpeaker s, {String? voice, bool? me}) {
    final all = _conversation.speakers;
    for (final o in all) {
      var next = _choices[o.name.toLowerCase()] ?? o;
      if (o.name == s.name) next = next.copyWith(voice: voice, me: me);
      // One learner: choosing one makes the others not.
      if (me == true && o.name != s.name) next = next.copyWith(me: false);
      _choices[o.name.toLowerCase()] = next;
    }
    _changed();
  }

  /// The answer from ChatGPT or Claude, written in: the conversation is
  /// replaced, its idioms added to the list.
  Future<void> _write() async {
    final text = await showEchoSheet<String>(
      context,
      title: 'Write with ChatGPT or Claude',
      builder: (_) => _WriteSheet(current: _conversation),
    );
    if (text == null || !mounted) return;
    final pasted = parseConversation(text);
    if (pasted.turns.isEmpty) return;
    _script.text = [for (final (who, said) in pasted.turns) '$who: $said'].join('\n');
    _addIdioms(pasted.idioms);
    setState(() => _showLines(pasted.turns));
    _changed();
    final c = _conversation;
    EchoToast.show(context, '${c.turns.length} lines, ${c.myTurns.length} of them yours', icon: LucideIcons.clipboardCheck);
  }

  Future<void> _make() async {
    final c = _conversation;
    if (c.problem != null || _starting || _loading || !_changedFromLesson) return;
    setState(() => _starting = true);
    final router = GoRouter.of(context);
    try {
      if (ref.read(isPhoneProvider)) {
        await ref.read(phoneLinkProvider.notifier).sendScript(c.tidy(), lessonId: widget.lessonId);
      } else if (_editing) {
        await ref.read(jobRunnerProvider.notifier).revoice(widget.lessonId!, c);
      } else {
        await ref.read(jobRunnerProvider.notifier).startScript(c);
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
    final name = c.tidy().title.isEmpty ? 'your conversation' : c.tidy().title;
    EchoToast.show(context, _editing ? 'Voicing “$name” again. Your earlier practice is kept.' : 'Voicing “$name”. It appears in the Library.',
        icon: LucideIcons.audioLines);
    router.go(Destination.library.path);
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final c = _conversation;
    final tidy = c.tidy();
    final problem = c.problem;
    final phone = ref.watch(isPhoneProvider);
    final linked = !phone || ref.watch(phoneLinkProvider).pc != null;
    final canMake = problem == null && linked && !_starting && !_loading && _changedFromLesson;
    if (_loadError != null) {
      return PageScaffold(title: 'Edit conversation', child: EmptyState(icon: LucideIcons.circleAlert, title: _loadError!, message: 'Open it in the Editor instead.'));
    }
    if (_loading) return const PageScaffold(title: 'Edit conversation', child: SizedBox.shrink());
    final make = EchoButton(
      label: _starting ? 'Starting…' : (_editing ? 'Save and re-voice' : 'Make lesson'),
      icon: LucideIcons.audioLines,
      variant: EchoButtonVariant.primary,
      shortcut: 'Ctrl Enter',
      onPressed: canMake ? _make : null,
    );
    final unused = tidy.turns.isEmpty ? const <Idiom>[] : tidy.unused;

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): _make},
      child: PageScaffold(
        overline: _editing ? 'CONVERSATION LESSON' : 'NEW LESSON',
        title: _editing ? 'Edit conversation' : 'Conversation',
        subtitle: _editing
            ? 'Change any line, add lines anywhere, or change the people or the idioms. Echo voices the lesson again; your earlier practice stays in its history.'
            : 'A conversation to role-play, each line starting with who says it. Echo voices every person in their own voice; '
                'in the Studio you hear the other person, then say your line. An answer can have several sentences: you practise them one by one.',
        scrollable: true,
        maxContentWidth: 860,
        actions: [
          EchoButton(label: 'Write with AI', icon: LucideIcons.sparkles, onPressed: _write),
          if (!context.compact) make,
        ],
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          EchoTextField(controller: _title, hint: 'Title, e.g. Interview: first questions', icon: LucideIcons.type),
          const SizedBox(height: Space.x5),
          Row(children: [
            const ScriptLabel('CONVERSATION'),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Text(
                textAlign: TextAlign.right,
                tidy.turns.isEmpty ? (_asText ? 'One line per turn' : 'No lines yet') : '${tidy.turns.length} lines · ${tidy.myTurns.length} yours',
                style: echo.text.caption.copyWith(color: p.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: Space.x3),
            SegmentedControl<bool>(segments: const [false, true], value: _asText, labelBuilder: (t) => t ? 'Text' : 'Lines', onChanged: _view),
          ]),
          const SizedBox(height: Space.x2),
          if (_asText)
            ScriptField(
              controller: _script,
              hint: "Interviewer: So, how do you usually approach a new project?\nYou: Well, I like to touch base with the team first. That way we're all on the same page.",
              label: 'Conversation, one line per turn (an answer can have several sentences)',
              lines: 8,
            )
          else
            ..._lineCards(c),
          if (c.speakers.isNotEmpty) ...[
            const SizedBox(height: Space.x5),
            const ScriptLabel('PEOPLE'),
            const SizedBox(height: Space.x2),
            for (final s in c.speakers) ...[
              _Person(
                speaker: s,
                lines: c.turns.where((t) => c.speakers[t.speaker].name == s.name).length,
                onVoice: (v) => _choose(s, voice: v),
                onMe: () => _choose(s, me: true),
              ),
              const SizedBox(height: Space.x2),
            ],
          ],
          const SizedBox(height: Space.x4),
          Wrap(spacing: Space.x3, runSpacing: Space.x2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const ScriptLabel('SPEED'),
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
          const SizedBox(height: Space.x5),
          Row(children: [
            const ScriptLabel('IDIOMS TO PRACTISE'),
            const Spacer(),
            Text(
              tidy.idioms.isEmpty ? 'Highlighted in your lines' : '${tidy.idioms.length} ${tidy.idioms.length == 1 ? 'idiom' : 'idioms'}',
              style: echo.text.caption.copyWith(color: p.textSecondary),
            ),
          ]),
          const SizedBox(height: Space.x2),
          ScriptField(controller: _idioms, hint: 'One per line, e.g.\ntouch base = check in briefly', label: 'Idioms, one per line', lines: 3),
          if (unused.isNotEmpty) ...[
            const SizedBox(height: Space.x2),
            ScriptNote(
              icon: LucideIcons.circleAlert,
              text: 'Not in any of your lines: ${unused.map((i) => '“${i.phrase}”').join(', ')}.',
              tone: p.caution,
            ),
          ],
          const SizedBox(height: Space.x5),
          const ScriptNote(
            icon: LucideIcons.info,
            text: 'Synthetic voices: natural, but a model’s reading, not a person’s. Each line gets one neutral delivery. '
                'Lessons made from them are labelled as such.',
          ),
          if (!linked) ...[
            const SizedBox(height: Space.x3),
            ScriptNote(icon: LucideIcons.monitorSmartphone, text: 'The voices run on your PC. Pair with Echo on your PC in Phone & PC first.', tone: p.caution),
          ] else if (problem != null && (_asText ? _script.text.trim().isNotEmpty : _lines.isNotEmpty)) ...[
            const SizedBox(height: Space.x3),
            ScriptNote(icon: LucideIcons.circleAlert, text: problem, tone: p.caution),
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

/// A turn of the conversation, as a card: who says it and what they say.
class _Line {
  _Line(this.who, String text) : text = TextEditingController(text: text);
  String who;
  final TextEditingController text;
  final focus = FocusNode();
  final key = UniqueKey();

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}

extension on _ConversationPageState {
  /// The lines as cards, the other people's on the left and yours, numbered,
  /// to the right; then buttons to add a line by each person.
  List<Widget> _lineCards(Conversation c) {
    final me = c.me == null ? 'You' : c.speakers[c.me!].name;
    bool mine(String who) => who.toLowerCase() == me.toLowerCase();
    final names = <String>[];
    void add(String n) {
      if (!names.any((x) => x.toLowerCase() == n.toLowerCase())) names.add(n);
    }

    for (final l in _lines) {
      add(l.who);
    }
    if (names.length < 2) {
      add('Interviewer');
      add(me);
    }
    String after(String who) => names[(names.indexWhere((n) => n.toLowerCase() == who.toLowerCase()) + 1) % names.length];
    final answers = _lines.where((l) => mine(l.who)).length;
    var answer = 0;
    return [
      for (final (i, l) in _lines.indexed) ...[
        _LineCard(
          key: l.key,
          line: l,
          number: i + 1,
          mine: mine(l.who),
          caption: mine(l.who) ? 'Your answer ${++answer} of $answers' : null,
          sentences: sentencesOf(_ConversationPageState._said(l)).length,
          next: after(l.who),
          onSwitch: () {
            l.who = after(l.who);
            _changed();
          },
          onInsert: () => _insert(i + 1, after(l.who)),
          onRemove: () => _remove(l),
        ),
        const SizedBox(height: Space.x2),
      ],
      Wrap(spacing: Space.x2, runSpacing: Space.x2, children: [
        for (final n in names)
          EchoButton(
            label: mine(n) ? 'Your answer' : '$n line',
            icon: LucideIcons.plus,
            size: EchoButtonSize.small,
            variant: EchoButtonVariant.secondary,
            onPressed: () => _insert(_lines.length, n),
          ),
      ]),
    ];
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({
    super.key,
    required this.line,
    required this.number,
    required this.mine,
    required this.caption,
    required this.sentences,
    required this.next,
    required this.onSwitch,
    required this.onInsert,
    required this.onRemove,
  });
  final _Line line;
  final int number;
  final bool mine;
  final String? caption;
  final int sentences;

  /// Who says it after a switch, and who a line added below is by.
  final String next;
  final VoidCallback onSwitch;
  final VoidCallback onInsert;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final accent = mine ? p.learner : p.reference;
    final indent = context.compact ? Space.x5 : Space.x7;
    final about = [
      ?caption,
      if (mine && sentences > 1) '$sentences sentences',
    ].join(' · ');
    return Padding(
      padding: EdgeInsets.only(left: mine ? indent : 0, right: mine ? 0 : indent),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: mine ? Color.alphaBlend(p.learner.withValues(alpha: 0.07), p.surface1) : p.surface1,
          borderRadius: Radii.card,
          border: Border.all(color: p.lineSubtle),
        ),
        child: Stack(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x4 + 3, Space.x2, Space.x2, Space.x3),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Icon(mine ? LucideIcons.userRoundCheck : LucideIcons.userRound, size: 14, color: accent),
                const SizedBox(width: Space.x2),
                Flexible(child: Text(line.who.toUpperCase(), style: echo.text.overline.copyWith(color: accent), maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (about.isNotEmpty) ...[
                  const SizedBox(width: Space.x2),
                  Flexible(flex: 3, child: Text(about, style: echo.text.caption.copyWith(color: p.textTertiary), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
                const Spacer(),
                EchoIconButton(icon: LucideIcons.arrowLeftRight, tooltip: 'Said by $next instead', size: 28, iconSize: 14, onPressed: onSwitch),
                EchoIconButton(icon: LucideIcons.listPlus, tooltip: 'Add a line by $next below', size: 28, iconSize: 14, onPressed: onInsert),
                EchoIconButton(icon: LucideIcons.trash2, tooltip: 'Delete this line', size: 28, iconSize: 14, onPressed: onRemove),
              ]),
              const SizedBox(height: Space.x1),
              Semantics(
                label: '${line.who}, line $number',
                textField: true,
                child: TextField(
                  controller: line.text,
                  focusNode: line.focus,
                  minLines: 1,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  style: echo.text.body.copyWith(color: p.textPrimary),
                  cursorWidth: 1.5,
                  decoration: InputDecoration.collapsed(
                    hintText: mine ? 'Your answer: one sentence or several' : 'What ${line.who} says',
                    hintStyle: echo.text.body.copyWith(color: p.textTertiary),
                  ),
                ),
              ),
            ]),
          ),
          // Whose line, at a glance: their colour down its edge.
          Positioned(left: 0, top: 0, bottom: 0, width: 3, child: ColoredBox(color: accent)),
        ]),
      ),
    );
  }
}

/// One person: their name, how many lines, whether it is you, their voice.
class _Person extends StatelessWidget {
  const _Person({required this.speaker, required this.lines, required this.onVoice, required this.onMe});
  final ConversationSpeaker speaker;
  final int lines;
  final ValueChanged<String> onVoice;
  final VoidCallback onMe;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final me = speaker.me;
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x3, Space.x3),
      decoration: BoxDecoration(
        color: p.surface1,
        borderRadius: Radii.card,
        border: Border.all(color: me ? p.reference : p.lineSubtle, width: me ? 1.5 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(me ? LucideIcons.userRoundCheck : LucideIcons.userRound, size: 16, color: me ? p.reference : p.textTertiary),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Row(children: [
              Flexible(child: Text(speaker.name, style: echo.text.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: Space.x2),
              Text('$lines ${lines == 1 ? 'line' : 'lines'}', style: echo.text.caption.copyWith(color: p.textTertiary)),
            ]),
          ),
          if (me)
            Pill('You practise these', dot: true)
          else
            EchoButton(label: 'This is me', size: EchoButtonSize.small, variant: EchoButtonVariant.ghost, onPressed: onMe),
        ]),
        const SizedBox(height: Space.x2),
        Wrap(spacing: Space.x1, runSpacing: Space.x1, children: [
          for (final v in ttsVoices)
            _VoiceTag(voice: v, selected: v.id == speaker.voice, onPressed: () => onVoice(v.id), owner: speaker.name),
        ]),
      ]),
    );
  }
}

class _VoiceTag extends StatelessWidget {
  const _VoiceTag({required this.voice, required this.selected, required this.onPressed, required this.owner});
  final TtsVoice voice;
  final bool selected;
  final VoidCallback onPressed;
  final String owner;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onPressed,
      isToggled: selected,
      semanticLabel: '$owner’s voice: ${voice.name}, ${voice.description}',
      builder: (context, s) => Tooltip(
        message: voice.description,
        child: AnimatedContainer(
          duration: echo.motion(Motion.fast),
          padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? p.referenceSoft : (s.hovered ? p.surface2 : null),
            borderRadius: Radii.input,
            border: Border.all(color: selected ? p.reference : p.lineSubtle),
          ),
          child: Text(voice.name, style: echo.text.caption.copyWith(color: selected ? p.reference : p.textSecondary, fontWeight: selected ? FontWeight.w600 : null)),
        ),
      ),
    );
  }
}

const _aboutKey = 'idioms.about';
const _situationKey = 'conversation.situation';
const _answersKey = 'conversation.answerLength';

/// The prompt for ChatGPT or Claude, then a box for its answer.
class _WriteSheet extends ConsumerStatefulWidget {
  const _WriteSheet({required this.current});
  final Conversation current;

  @override
  ConsumerState<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends ConsumerState<_WriteSheet> {
  final _text = TextEditingController();
  final _about = TextEditingController();
  final _situation = TextEditingController();
  int _lines = 4;
  int _idioms = 4;
  AnswerLength _answers = AnswerLength.medium;
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _about.text = prefs.getString(_aboutKey) ?? '';
    _answers = AnswerLength.values.asNameMap()[prefs.getString(_answersKey)] ?? AnswerLength.medium;
    final title = widget.current.title.trim();
    _situation.text = title.isNotEmpty ? title : (prefs.getString(_situationKey) ?? '');
    _text.addListener(() => setState(() {}));
    _about.addListener(() {
      setState(() => _copied = false);
      prefs.setString(_aboutKey, _about.text.trim());
    });
    _situation.addListener(() {
      setState(() => _copied = false);
      prefs.setString(_situationKey, _situation.text.trim());
    });
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    _text.dispose();
    _about.dispose();
    _situation.dispose();
    super.dispose();
  }

  String get _prompt => conversationPrompt(widget.current, situation: _situation.text, myLines: _lines, idioms: _idioms, about: _about.text, answers: _answers);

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
    final found = conversationFrom(parseConversation(_text.text), previous: widget.current);
    final listed = widget.current.tidy().idioms;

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
    const indent = 22 + Space.x3;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      step(
        1,
        'Copy the prompt',
        listed.isEmpty
            ? 'The AI chooses the idioms. Paste the prompt into ChatGPT or Claude.'
            : 'It asks for a conversation using your ${listed.length == 1 ? 'idiom' : '${listed.length} idioms'}. Paste it into ChatGPT or Claude.',
      ),
      const SizedBox(height: Space.x3),
      Padding(
        padding: const EdgeInsets.only(left: indent),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          EchoTextField(controller: _situation, icon: LucideIcons.messagesSquare, hint: 'Situation, e.g. a job interview for a designer role'),
          const SizedBox(height: Space.x2),
          EchoTextField(controller: _about, icon: LucideIcons.user, hint: 'About you, e.g. senior designer'),
          const SizedBox(height: Space.x3),
          Wrap(spacing: Space.x5, runSpacing: Space.x2, children: [
            option(
              'Your lines',
              SegmentedControl<int>(
                segments: promptTurnChoices,
                value: _lines,
                onChanged: (v) => setState(() {
                  _lines = v;
                  _copied = false;
                }),
              ),
            ),
            option(
              'Your answers',
              SegmentedControl<AnswerLength>(
                segments: AnswerLength.values,
                value: _answers,
                labelBuilder: (a) => a.label,
                onChanged: (v) => setState(() {
                  _answers = v;
                  _copied = false;
                  ref.read(sharedPreferencesProvider).setString(_answersKey, v.name);
                }),
              ),
            ),
            if (listed.isEmpty)
              option(
                'Idioms',
                SegmentedControl<int>(
                  segments: const [3, 4, 5],
                  value: _idioms,
                  onChanged: (v) => setState(() {
                    _idioms = v;
                    _copied = false;
                  }),
                ),
              ),
          ]),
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
      step(2, 'Paste the answer', 'Copy the whole answer (in ChatGPT, Copy code) and paste it below. It replaces the conversation on the page.'),
      const SizedBox(height: Space.x3),
      Padding(
        padding: const EdgeInsets.only(left: indent),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ScriptField(controller: _text, hint: 'Paste here', label: 'Conversation as text', lines: 6),
          const SizedBox(height: Space.x3),
          Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.x2, runSpacing: Space.x2, children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 200),
              child: Text(
                _text.text.trim().isEmpty
                    ? 'Nothing pasted yet.'
                    : found.turns.isEmpty
                        ? 'No lines found. Each needs to start with who says it, like “You:”.'
                        : '${found.turns.length} lines, ${found.myTurns.length} yours'
                            '${found.idioms.isEmpty ? '' : ' · ${found.idioms.length} ${found.idioms.length == 1 ? 'idiom' : 'idioms'}'}',
                style: echo.text.caption.copyWith(color: found.turns.isEmpty && _text.text.trim().isNotEmpty ? p.caution : p.textSecondary),
              ),
            ),
            if (_text.text.trim().isEmpty) EchoButton(label: 'Paste', icon: LucideIcons.clipboardPaste, variant: EchoButtonVariant.ghost, onPressed: _pasteClipboard),
            EchoButton(label: 'Cancel', variant: EchoButtonVariant.ghost, onPressed: () => Navigator.of(context).pop()),
            EchoButton(
              label: 'Use this conversation',
              icon: LucideIcons.check,
              variant: EchoButtonVariant.primary,
              onPressed: found.turns.isEmpty ? null : () => Navigator.of(context).pop(_text.text),
            ),
          ]),
        ]),
      ),
    ]);
  }
}
