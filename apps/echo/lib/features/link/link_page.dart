// Phone & PC: on the PC, let your phone connect (the pairing code, paired
// phones, what they did); on the phone, pair with the PC, copy its lessons,
// send it a file to make into a lesson.

import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../link/link_client.dart';
import '../../link/pc_link.dart';
import '../../link/phone_link.dart';
import '../../platform/device.dart';
import '../new_lesson/new_lesson_dialog.dart' show importExtensions;

class LinkPage extends ConsumerWidget {
  const LinkPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(isPhoneProvider) ? const _PhoneSide() : const _PcSide();
}

// ------------------------------------------------------------------ PC ---

class _PcSide extends ConsumerWidget {
  const _PcSide();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final s = ref.watch(pcLinkProvider);
    final link = ref.read(pcLinkProvider.notifier);
    return PageScaffold(
      title: 'Phone & PC',
      subtitle: 'Practise on your phone with the lessons on this PC. The PC checks your words and prepares new lessons.',
      scrollable: true,
      maxContentWidth: 860,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Panel(
            child: Row(
              children: [
                Icon(LucideIcons.smartphone, size: 22, color: p.textSecondary),
                const SizedBox(width: Space.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Let my phone connect', style: echo.text.heading),
                      const SizedBox(height: 2),
                      Text(s.running ? 'Echo is listening on this Wi-Fi. Only phones you pair can use it.' : 'Off. Phones on this Wi-Fi can’t reach Echo.', style: echo.text.bodySecondary),
                    ],
                  ),
                ),
                const SizedBox(width: Space.x3),
                if (s.enabled) Pill(s.running ? 'Ready' : 'Not running', tone: s.running ? Tone.success : Tone.caution, dot: true),
                const SizedBox(width: Space.x3),
                EchoSwitch(label: 'Let my phone connect', value: s.enabled, onChanged: link.setEnabled),
              ],
            ),
          ),
          if (s.error != null) ...[const SizedBox(height: Space.x3), _Banner(icon: LucideIcons.triangleAlert, text: s.error!, tone: p.caution)],
          if (s.running) ...[
            const SizedBox(height: Space.x4),
            Panel(
              child: LayoutBuilder(
                builder: (context, c) {
                  final code = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PAIRING CODE', style: echo.text.overline),
                      const SizedBox(height: Space.x2),
                      Semantics(
                        label: 'Pairing code ${s.code.split('').join(' ')}',
                        child: ExcludeSemantics(
                          child: Text(
                            '${s.code.substring(0, 3)} ${s.code.substring(3)}',
                            style: echo.text.mono.copyWith(fontSize: 44, height: 1.1, letterSpacing: 3, color: p.textPrimary, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.x2),
                      EchoButton(label: 'New code', icon: LucideIcons.refreshCw, size: EchoButtonSize.small, variant: EchoButtonVariant.ghost, onPressed: link.newCode),
                      const SizedBox(height: Space.x4),
                      Text('ADDRESS', style: echo.text.overline),
                      const SizedBox(height: Space.x2),
                      _AddressField(key: const ValueKey('pc-address'), initial: s.address ?? '', hint: 'e.g. 192.168.1.45', onChanged: link.setAddress),
                      const SizedBox(height: Space.x1),
                      Text(
                        s.addresses.isNotEmpty && s.address != s.addresses.first ? 'Echo found ${s.addresses.first}. Clear the box to use it.' : 'Type this on your phone if it doesn’t find the PC.',
                        style: echo.text.caption.copyWith(color: p.textTertiary),
                      ),
                    ],
                  );
                  final steps = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, t) in [
                        'Open Echo on your phone, on the same Wi-Fi as this PC.',
                        'Go to Phone & PC and tap Find my PC, or type the address.',
                        'Choose this PC and type the code.',
                      ].indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.x3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: p.referenceSoft, shape: BoxShape.circle),
                                child: Text(
                                  '${i + 1}',
                                  style: echo.text.caption.copyWith(color: p.reference, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const SizedBox(width: Space.x3),
                              Expanded(child: Text(t, style: echo.text.body)),
                            ],
                          ),
                        ),
                      Text('If Windows asks, allow Echo on private networks.', style: echo.text.caption.copyWith(color: p.textTertiary)),
                    ],
                  );
                  return c.maxWidth < 560
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            code,
                            const SizedBox(height: Space.x5),
                            steps,
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 260, child: code),
                            const SizedBox(width: Space.x6),
                            Expanded(child: steps),
                          ],
                        );
                },
              ),
            ),
          ],
          const SizedBox(height: Space.x6),
          SectionHeader('Paired phones'),
          if (s.phones.isEmpty)
            Text('No phone yet.', style: echo.text.bodySecondary)
          else
            for (final phone in s.phones)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.x2),
                child: Panel(
                  padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
                  child: Row(
                    children: [
                      Icon(LucideIcons.smartphone, size: 18, color: p.textSecondary),
                      const SizedBox(width: Space.x3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(phone.name, style: echo.text.label),
                            Text(phone.lastSeen == null ? 'Paired ${_ago(phone.pairedAt)}' : 'Last used ${_ago(phone.lastSeen!)}', style: echo.text.caption.copyWith(color: p.textSecondary)),
                          ],
                        ),
                      ),
                      EchoButton(
                        label: 'Remove',
                        size: EchoButtonSize.small,
                        variant: EchoButtonVariant.ghost,
                        onPressed: () async {
                          final ok = await showConfirm(context, title: 'Remove ${phone.name}?', message: 'It will need the pairing code to connect again.', action: 'Remove');
                          if (ok ?? false) link.forget(phone);
                        },
                      ),
                    ],
                  ),
                ),
              ),
          if (s.activity.isNotEmpty) ...[
            const SizedBox(height: Space.x6),
            SectionHeader('Recent activity'),
            for (final (at, phone, what) in s.activity.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: Space.x2),
                child: Text('$phone $what · ${_ago(at)}', style: echo.text.bodySecondary),
              ),
          ],
        ],
      ),
    );
  }
}

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inSeconds < 60) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${t.day}.${t.month}.${t.year}';
}

// --------------------------------------------------------------- phone ---

class _PhoneSide extends ConsumerStatefulWidget {
  const _PhoneSide();

  @override
  ConsumerState<_PhoneSide> createState() => _PhoneSideState();
}

class _PhoneSideState extends ConsumerState<_PhoneSide> {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    final link = ref.read(phoneLinkProvider.notifier);
    Future.microtask(() => ref.read(phoneLinkProvider).pc == null ? link.search() : link.refresh());
    // While the page is open: often while the PC prepares something, else now and then.
    var tick = 0;
    _poll = Timer.periodic(const Duration(seconds: 3), (_) {
      final s = ref.read(phoneLinkProvider);
      if (s.pc == null || s.downloading.isNotEmpty || s.upload != null) return;
      final preparing = s.lessons?.any((l) => l.preparing) ?? false;
      if (preparing || ++tick % 5 == 0) link.refresh();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(phoneLinkProvider);
    return PageScaffold(
      title: 'Phone & PC',
      subtitle: s.pc == null ? 'Pair with Echo on your PC to get its lessons and check your words.' : 'Lessons from your PC. Practise here; your PC checks the words.',
      scrollable: true,
      maxContentWidth: 720,
      child: s.pc == null ? _Pairing(state: s) : _Linked(state: s),
    );
  }
}

class _Pairing extends ConsumerWidget {
  const _Pairing({required this.state});
  final PhoneLinkState state;

  Future<void> _pair(BuildContext context, WidgetRef ref, FoundPc pc) async {
    final code = await showTextPrompt(context, title: 'Code shown on ${pc.name}', initial: '', action: 'Pair');
    if (code == null || code.trim().isEmpty || !context.mounted) return;
    final error = await ref.read(phoneLinkProvider.notifier).pair(pc, code);
    if (!context.mounted) return;
    EchoToast.show(context, error ?? 'Paired with ${pc.name}.', tone: error == null ? Tone.success : Tone.caution);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final link = ref.read(phoneLinkProvider.notifier);
    final found = state.found;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.monitorSmartphone, size: 22, color: p.reference),
                  const SizedBox(width: Space.x3),
                  Expanded(child: Text('Connect to your PC', style: echo.text.heading)),
                ],
              ),
              const SizedBox(height: Space.x3),
              Text('On your PC, open Echo › Phone & PC and turn on “Let my phone connect”. Keep both on the same Wi-Fi.', style: echo.text.bodySecondary),
              const SizedBox(height: Space.x4),
              Wrap(
                spacing: Space.x2,
                runSpacing: Space.x2,
                children: [
                  EchoButton(label: state.searching ? 'Searching…' : 'Find my PC', icon: LucideIcons.search, variant: EchoButtonVariant.primary, onPressed: state.searching ? null : link.search),
                ],
              ),
              const SizedBox(height: Space.x5),
              Text("OR TYPE YOUR PC'S ADDRESS", style: echo.text.overline),
              const SizedBox(height: Space.x2),
              _AddressField(
                key: const ValueKey('phone-address'),
                initial: link.savedAddress,
                hint: 'e.g. 192.168.1.45',
                onChanged: link.saveAddress,
                action: 'Connect',
                onAction: (address) async {
                  if (address.trim().isEmpty) return;
                  final pc = await link.lookUp(address);
                  if (pc != null && context.mounted) await _pair(context, ref, pc);
                },
              ),
              const SizedBox(height: Space.x1),
              Text('Shown on the PC’s Phone & PC page. Kept for next time.', style: echo.text.caption.copyWith(color: p.textTertiary)),
            ],
          ),
        ),
        if (state.error != null) ...[const SizedBox(height: Space.x3), _Banner(icon: LucideIcons.wifiOff, text: state.error!, tone: p.caution)],
        if (found != null) ...[
          const SizedBox(height: Space.x6),
          SectionHeader(found.isEmpty ? 'No PC found' : 'Found on this Wi-Fi'),
          if (found.isEmpty)
            Text('Make sure Echo is open on your PC with “Let my phone connect” on, then search again. Or type its address above.', style: echo.text.bodySecondary)
          else
            for (final pc in found)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.x2),
                child: Pressable(
                  onPressed: () => _pair(context, ref, pc),
                  semanticLabel: 'Pair with ${pc.name}',
                  builder: (context, st) => Panel(
                    tone: st.hovered ? p.surface2 : null,
                    padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
                    child: Row(
                      children: [
                        Icon(LucideIcons.monitor, size: 20, color: p.textSecondary),
                        const SizedBox(width: Space.x3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(pc.name, style: echo.text.label),
                              Text(pc.host, style: echo.text.caption.copyWith(color: p.textSecondary)),
                            ],
                          ),
                        ),
                        Text('Pair', style: echo.text.label.copyWith(color: p.reference)),
                        Icon(LucideIcons.chevronRight, size: 18, color: p.reference),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _Linked extends ConsumerWidget {
  const _Linked({required this.state});
  final PhoneLinkState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final link = ref.read(phoneLinkProvider.notifier);
    final pc = state.pc!;
    final lessons = state.lessons;
    final toGet = [
      for (final l in lessons ?? const <RemoteLesson>[])
        if (l.ready && state.localState(l) != LocalState.current) l,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.monitor, size: 22, color: p.textSecondary),
                  const SizedBox(width: Space.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pc.name, style: echo.text.heading),
                        Text(switch (state.online) {
                          true => 'Connected · your words are checked on this PC',
                          false => 'Not reachable · practice works; words aren’t checked',
                          null => 'Connecting…',
                        }, style: echo.text.caption.copyWith(color: p.textSecondary)),
                      ],
                    ),
                  ),
                  Pill(
                    switch (state.online) {
                      true => 'Online',
                      false => 'Offline',
                      null => '…',
                    },
                    tone: switch (state.online) {
                      true => Tone.success,
                      false => Tone.caution,
                      null => Tone.neutral,
                    },
                    dot: true,
                  ),
                  const SizedBox(width: Space.x1),
                  EchoIconButton(icon: LucideIcons.refreshCw, tooltip: 'Check again', onPressed: link.refresh),
                  EchoIconButton(
                    icon: LucideIcons.unlink,
                    tooltip: 'Forget this PC',
                    onPressed: () async {
                      final ok = await showConfirm(
                        context,
                        title: 'Forget ${pc.name}?',
                        message: 'Lessons already on this phone stay. To connect again you’ll need a new code from the PC.',
                        action: 'Forget',
                      );
                      if (ok ?? false) link.forget();
                    },
                  ),
                ],
              ),
              const SizedBox(height: Space.x4),
              Text('ADDRESS', style: echo.text.overline),
              const SizedBox(height: Space.x2),
              _AddressField(
                key: ValueKey('linked-${pc.host}:${pc.port}'),
                initial: pc.port == 47821 ? pc.host : '${pc.host}:${pc.port}',
                hint: 'e.g. 192.168.1.45',
                onChanged: link.saveAddress,
                action: 'Save',
                onAction: link.setAddress,
              ),
            ],
          ),
        ),
        if (state.error != null) ...[const SizedBox(height: Space.x3), _Banner(icon: LucideIcons.wifiOff, text: state.error!, tone: p.caution)],
        const SizedBox(height: Space.x4),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.filePlus2, size: 20, color: p.learner),
                  const SizedBox(width: Space.x3),
                  Expanded(child: Text('Make a lesson from a file', style: echo.text.label)),
                  EchoButton(
                    label: 'Choose a file',
                    size: EchoButtonSize.small,
                    variant: EchoButtonVariant.learner,
                    onPressed: state.online != true || state.upload != null
                        ? null
                        : () async {
                            final file = await openFile(
                              acceptedTypeGroups: const [XTypeGroup(label: 'Audio and video', extensions: importExtensions)],
                            );
                            if (file != null) await link.upload(file);
                          },
                  ),
                ],
              ),
              const SizedBox(height: Space.x2),
              Text('Audio or video (MP3, MP4, …). Your PC writes the transcript; the lesson arrives here when it’s ready.', style: echo.text.caption.copyWith(color: p.textSecondary)),
              if (state.upload case (final name, final f)) ...[
                const SizedBox(height: Space.x3),
                Text('Sending “$name” · ${(f * 100).round()}%', style: echo.text.caption),
                const SizedBox(height: Space.x1),
                _Bar(value: f, color: p.learner),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.x6),
        SectionHeader(
          'Lessons on ${pc.name}',
          trailing: toGet.length > 1 ? EchoButton(label: 'Get all (${toGet.length})', icon: LucideIcons.download, size: EchoButtonSize.small, onPressed: link.downloadAll) : null,
        ),
        if (lessons == null)
          Text(state.online == false ? 'Can’t see the PC’s lessons right now.' : 'Loading…', style: echo.text.bodySecondary)
        else if (lessons.isEmpty)
          Text('No lessons on your PC yet. Send it a file above.', style: echo.text.bodySecondary)
        else
          for (final l in lessons) _LessonRow(lesson: l, state: state),
      ],
    );
  }
}

class _LessonRow extends ConsumerWidget {
  const _LessonRow({required this.lesson, required this.state});
  final RemoteLesson lesson;
  final PhoneLinkState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final link = ref.read(phoneLinkProvider.notifier);
    final progress = state.downloading[lesson.id];
    final local = state.localState(lesson);
    final Widget trailing;
    String? detail;
    if (progress != null) {
      trailing = SizedBox(
        width: 90,
        child: _Bar(value: progress, color: p.reference),
      );
      detail = 'Downloading · ${(progress * 100).round()}%';
    } else if (lesson.preparing) {
      trailing = Pill('Preparing${lesson.progress == null ? '' : ' ${(lesson.progress! * 100).round()}%'}', tone: Tone.reference);
      detail = 'Your PC is writing the transcript';
    } else if (lesson.failed) {
      trailing = const Pill('Failed', tone: Tone.caution);
      detail = lesson.error;
    } else if (local == LocalState.current) {
      trailing = EchoButton(label: 'Practise', icon: LucideIcons.play, size: EchoButtonSize.small, onPressed: () => context.go('/studio/${lesson.id}'));
      detail = 'On this phone';
    } else {
      trailing = EchoButton(
        label: local == LocalState.outdated ? 'Update' : 'Get',
        icon: LucideIcons.download,
        size: EchoButtonSize.small,
        variant: EchoButtonVariant.primary,
        onPressed: state.online == true ? () => link.download(lesson.id) : null,
      );
      detail = local == LocalState.outdated ? 'Changed on your PC' : null;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x2),
      child: Panel(
        padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
        child: Row(
          children: [
            Icon(local == LocalState.current ? LucideIcons.circleCheck : LucideIcons.audioLines, size: 18, color: local == LocalState.current ? p.success : p.textTertiary),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lesson.title, style: echo.text.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (detail != null)
                    Text(
                      detail,
                      style: echo.text.caption.copyWith(color: p.textSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: Space.x3),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// An address box that keeps what you type ([onChanged] saves it), with an
/// optional button.
class _AddressField extends StatefulWidget {
  const _AddressField({super.key, required this.initial, required this.hint, required this.onChanged, this.action, this.onAction});
  final String initial;
  final String hint;
  final ValueChanged<String> onChanged;
  final String? action;
  final Future<void> Function(String)? onAction;

  @override
  State<_AddressField> createState() => _AddressFieldState();
}

class _AddressFieldState extends State<_AddressField> {
  late final _controller = TextEditingController(text: widget.initial);
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _act() async {
    final f = widget.onAction;
    if (f == null || _busy) return;
    setState(() => _busy = true);
    try {
      await f(_controller.text);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = EchoTextField(controller: _controller, hint: widget.hint, icon: LucideIcons.wifi, onChanged: widget.onChanged, onSubmitted: (_) => _act());
    if (widget.action == null) return field;
    return Row(
      children: [
        Expanded(child: field),
        const SizedBox(width: Space.x2),
        EchoButton(label: _busy ? '…' : widget.action!, variant: EchoButtonVariant.primary, onPressed: _busy ? null : _act),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: Radii.pill,
    child: SizedBox(
      height: 6,
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: context.echo.palette.surface3)),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            heightFactor: 1,
            alignment: Alignment.centerLeft,
            child: ColoredBox(color: color),
          ),
        ],
      ),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text, required this.tone});
  final IconData icon;
  final String text;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: Radii.card,
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Text(text, style: echo.text.bodySecondary.copyWith(color: echo.palette.textPrimary)),
          ),
        ],
      ),
    );
  }
}
