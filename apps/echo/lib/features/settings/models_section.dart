part of 'settings_page.dart';

/// Settings > Models: the speech models lesson import needs, downloaded on
/// demand (pinned revisions, checksums verified, resumable).
class _ModelsSection extends ConsumerWidget {
  const _ModelsSection();

  static const _names = {
    'whisper-small.en': 'Speech recognition',
    'whisper-medium.en': 'Speech recognition, more accurate',
    'charsiu-en-fc10ms': 'Word and sound timing',
    'wespeaker-resnet34': 'Speaker separation',
  };

  static const _icons = {
    'whisper-small.en': LucideIcons.audioLines,
    'whisper-medium.en': LucideIcons.audioLines,
    'charsiu-en-fc10ms': LucideIcons.alignHorizontalSpaceAround,
    'wespeaker-resnet34': LucideIcons.users,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final models = ref.watch(modelsProvider);
    final downloads = ref.watch(modelDownloadsProvider);
    final rows = models.when(
      loading: () => const [
        _Row(icon: LucideIcons.package, label: 'Checking models…', description: 'Asking the speech worker what is installed.'),
      ],
      error: (e, _) => [
        _Row(
          icon: LucideIcons.package,
          label: 'Couldn\'t list models',
          description: e is WorkerException ? e.message : '$e',
          note: e is WorkerException ? e.hint : null,
          trailing: EchoButton(label: 'Retry', size: EchoButtonSize.small, onPressed: () => ref.invalidate(modelsProvider)),
        ),
      ],
      data: (list) => list == null
          ? const [
              _Row(
                icon: LucideIcons.package,
                label: 'Speech worker not installed',
                description: 'Lesson import needs Echo\'s speech worker. Reinstall Echo, or for development create '
                    'workers/echo_worker/.venv (see README).',
              ),
            ]
          : [for (final m in list) _modelRow(context, ref, m, downloads[m.id])],
    );
    return _Section(title: 'Models', rows: rows);
  }

  Widget _modelRow(BuildContext context, WidgetRef ref, ModelInfo m, double? progress) {
    final notifier = ref.read(modelDownloadsProvider.notifier);
    final size = formatBytes(m.size);
    final downloading = progress != null;

    Future<void> download() async {
      try {
        await notifier.download(m.id);
        if (context.mounted) EchoToast.show(context, '${_names[m.id] ?? m.id} is ready', icon: LucideIcons.check, tone: Tone.success);
      } on WorkerException catch (e) {
        if (context.mounted) {
          EchoToast.show(context, e.hint == null ? e.message : '${e.message} ${e.hint}', icon: LucideIcons.circleAlert, tone: Tone.record);
        }
      }
    }

    Future<void> remove() async {
      final ok = await showConfirm(
        context,
        title: 'Remove ${_names[m.id] ?? m.id}?',
        message: m.required
            ? 'Lesson import needs this model; you would have to download it again ($size).'
            : 'Frees $size. You can download it again at any time.',
        action: 'Remove',
      );
      if (ok == true) await notifier.remove(m.id);
    }

    final Widget trailing;
    if (downloading) {
      trailing = EchoButton(label: 'Cancel', size: EchoButtonSize.small, variant: EchoButtonVariant.ghost, onPressed: () => notifier.cancel(m.id));
    } else if (m.installed) {
      trailing = Row(mainAxisSize: MainAxisSize.min, children: [
        const Pill('Installed', tone: Tone.success, icon: LucideIcons.check),
        const SizedBox(width: Space.x2),
        EchoIconButton(icon: LucideIcons.trash2, tooltip: 'Remove', onPressed: remove),
      ]);
    } else {
      trailing = EchoButton(
        label: m.state == 'partial' ? 'Resume' : 'Download',
        icon: LucideIcons.download,
        size: EchoButtonSize.small,
        variant: m.required ? EchoButtonVariant.primary : EchoButtonVariant.secondary,
        onPressed: download,
      );
    }

    final echo = context.echo;
    return _Row(
      icon: _icons[m.id] ?? LucideIcons.package,
      label: _names[m.id] ?? m.id,
      description: '${m.purpose} · $size · ${m.license}',
      note: !m.installed && !downloading
          ? (m.required ? 'Needed to import lessons.' : 'Optional.')
          : null,
      noteTone: m.required ? Tone.caution : Tone.neutral,
      trailing: trailing,
      below: downloading
          ? Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: Radii.pill,
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: echo.palette.surface3,
                    valueColor: AlwaysStoppedAnimation(echo.palette.reference),
                  ),
                ),
              ),
              const SizedBox(width: Space.x3),
              Text('${(progress * 100).floor()}% of $size', style: echo.text.mono.copyWith(fontSize: 11, color: echo.palette.textTertiary)),
            ])
          : null,
    );
  }
}
