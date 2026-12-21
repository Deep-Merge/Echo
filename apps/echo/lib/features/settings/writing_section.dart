part of 'settings_page.dart';

/// Claude, online, writes example sentences for idioms. Its key stays in
/// the Windows credential store; only the phrase, its meaning, the lesson
/// title and the examples already written are sent.
class _WritingSection extends ConsumerStatefulWidget {
  const _WritingSection();

  @override
  ConsumerState<_WritingSection> createState() => _WritingSectionState();
}

class _WritingSectionState extends ConsumerState<_WritingSection> {
  final _key = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _key.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save(String value) async {
    setState(() => _saving = true);
    try {
      await ref.read(apiKeyProvider.notifier).save(value);
      _key.clear();
      if (mounted) {
        EchoToast.show(context, value.trim().isEmpty ? 'Key removed' : 'Key saved', icon: LucideIcons.keyRound);
      }
    } on Object catch (e) {
      if (mounted) EchoToast.show(context, 'Could not keep the key: $e', icon: LucideIcons.circleAlert, tone: Tone.record);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const what = 'Suggest examples, on an idiom set, asks Claude for interview sentences. '
        'Only the phrase, its meaning, the lesson title and the examples already there are sent.';
    if (ref.watch(isPhoneProvider)) {
      return const _Section(title: 'Writing help', rows: [
        _Row(
          icon: LucideIcons.sparkles,
          label: 'Example sentences',
          description: '$what Your PC writes them, with the key saved in Echo there.',
        ),
      ]);
    }
    final key = ref.watch(apiKeyProvider);
    final saved = key.value;
    return _Section(title: 'Writing help', rows: [
      _Row(
        icon: LucideIcons.sparkles,
        label: 'Example sentences',
        description: what,
      ),
      _Row(
        icon: LucideIcons.keyRound,
        label: 'Anthropic API key',
        description: saved == null
            ? 'Make one at console.anthropic.com › API keys (billed to your account). It is kept in the Windows credential store.'
            : 'Saved: ${maskKey(saved)}. Kept in the Windows credential store.',
        trailing: saved == null
            ? null
            : EchoButton(
                label: 'Remove',
                size: EchoButtonSize.small,
                variant: EchoButtonVariant.ghost,
                onPressed: _saving ? null : () => _save(''),
              ),
        below: Row(children: [
          Expanded(
            child: EchoTextField(
              controller: _key,
              obscure: true,
              icon: LucideIcons.keyRound,
              hint: saved == null ? 'sk-ant-…' : 'Paste a new key to replace it',
              onSubmitted: (v) => v.trim().isEmpty ? null : _save(v),
            ),
          ),
          const SizedBox(width: Space.x2),
          EchoButton(
            label: _saving ? 'Saving…' : 'Save',
            size: EchoButtonSize.small,
            variant: EchoButtonVariant.secondary,
            onPressed: _saving || _key.text.trim().isEmpty ? null : () => _save(_key.text),
          ),
        ]),
      ),
    ]);
  }
}
