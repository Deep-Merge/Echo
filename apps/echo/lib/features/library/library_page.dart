import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/clock.dart';
import '../../app/preferences.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart';
import '../../data/jobs/job_runner.dart';
import '../../app/destinations.dart';
import '../../platform/device.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../studio/studio_page.dart' show studioPath;
import '../new_lesson/conversation_page.dart' show conversationEditPath, conversationPath;
import '../new_lesson/idiom_set_page.dart' show idiomEditPath, idiomSetPath;
import '../new_lesson/new_lesson_dialog.dart';
import 'lesson_card.dart';
import 'library_data.dart';

enum LibraryFilter { all, recent, favorites, imported, idioms, conversations, needsReview, failed }

extension on LibraryFilter {
  String get label => switch (this) {
        LibraryFilter.all => 'All',
        LibraryFilter.recent => 'Recent',
        LibraryFilter.favorites => 'Favorites',
        LibraryFilter.imported => 'Audio',
        LibraryFilter.idioms => 'Idioms',
        LibraryFilter.conversations => 'Conversations',
        LibraryFilter.needsReview => 'Needs review',
        LibraryFilter.failed => 'Failed',
      };

  bool accepts(LessonSummary l, DateTime now) => switch (this) {
        LibraryFilter.all => true,
        LibraryFilter.recent => now.difference(l.createdAt).inDays < 7,
        LibraryFilter.favorites => l.favorite,
        LibraryFilter.imported => l.sourceType != 'script',
        LibraryFilter.idioms => l.sourceType == 'script' && !l.conversation,
        LibraryFilter.conversations => l.conversation,
        LibraryFilter.needsReview => l.needsReview,
        LibraryFilter.failed => l.failed,
      };
}

String editorPath(String lessonId) => '/library/$lessonId/edit';

const _sortKey = 'library.sort';

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  LibraryFilter _filter = LibraryFilter.all;
  String _query = '';
  late LibrarySort _sort = LibrarySort.values.asNameMap()[ref.read(sharedPreferencesProvider).getString(_sortKey)] ?? LibrarySort.lastOpened;

  void _sortBy(LibrarySort s) {
    setState(() => _sort = s);
    ref.read(sharedPreferencesProvider).setString(_sortKey, s.name);
  }

  @override
  Widget build(BuildContext context) {
    final lessons = ref.watch(lessonSummariesProvider);
    final jobs = ref.watch(jobRunnerProvider);
    final byLesson = {for (final j in jobs.values) if (j.lessonId != null) j.lessonId!: j};

    final compact = context.compact;
    final phone = ref.watch(isPhoneProvider);
    return PageScaffold(
      title: 'Library',
      subtitle: phone ? 'Your lessons. New ones come from your PC.' : 'Your lessons, imports and the starter pack.',
      actions: [
        SizedBox(
          width: compact ? MediaQuery.sizeOf(context).width - 2 * Space.x4 : 280,
          child: EchoTextField(
            hint: 'Search titles or words',
            icon: LucideIcons.search,
            onChanged: (q) => setState(() => _query = q),
          ),
        ),
        EchoButton(
          label: 'Write',
          icon: LucideIcons.quote,
          tooltip: 'An idiom set or a conversation, voiced by Echo',
          onPressed: () => _chooseScript(context),
        ),
        if (phone)
          EchoButton(
            label: 'Get lessons from your PC',
            icon: LucideIcons.monitorSmartphone,
            variant: EchoButtonVariant.primary,
            onPressed: () => context.go(Destination.link.path),
          )
        else
          EchoButton(
            label: 'New lesson',
            icon: LucideIcons.plus,
            variant: EchoButtonVariant.primary,
            shortcut: compact ? null : 'Ctrl N',
            onPressed: () => showNewLessonDialog(context),
          ),
      ],
      child: lessons.when(
        loading: () => const SizedBox.shrink(),
        error: (e, _) => EmptyState(icon: LucideIcons.circleAlert, title: 'The library didn\'t load', message: '$e'),
        data: (all) {
          if (all.isEmpty) return _empty(context);
          final now = ref.watch(clockProvider)();
          final shown = _sort.apply(all.where((l) => _filter.accepts(l, now) && l.matches(_query)).toList());
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedControl<LibraryFilter>(
                      segments: [
                        for (final f in LibraryFilter.values)
                          if (f == LibraryFilter.all || f == _filter || all.any((l) => f.accepts(l, now))) f,
                      ],
                      value: _filter,
                      onChanged: (f) => setState(() => _filter = f),
                      labelBuilder: (f) => f.label,
                    ),
                  ),
                ),
                const SizedBox(width: Space.x3),
                EchoSelect<LibrarySort>(
                  semanticLabel: 'Sort lessons',
                  width: compact ? 170 : 220,
                  value: _sort,
                  onChanged: _sortBy,
                  options: [
                    for (final s in LibrarySort.values) SelectOption(s, s.label, detail: s.detail, icon: LucideIcons.arrowUpDown),
                  ],
                ),
              ]),
              const SizedBox(height: Space.x5),
              Expanded(
                child: shown.isEmpty
                    ? EmptyState(
                        icon: LucideIcons.searchX,
                        title: 'Nothing matches',
                        message: _query.isEmpty ? 'No lessons in "${_filter.label}".' : 'No lesson title or transcript contains "$_query".',
                      )
                    : GridView.builder(
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: compact ? 600 : 360,
                          mainAxisExtent: context.scaled(LessonCard.height - 72) + 72,
                          crossAxisSpacing: Space.x4,
                          mainAxisSpacing: Space.x4,
                        ),
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final l = shown[i];
                          final job = byLesson[l.id];
                          final jobId = job?.jobId ?? l.jobId;
                          final runner = ref.read(jobRunnerProvider.notifier);
                          return LessonCard(
                            key: ValueKey(l.id),
                            lesson: l,
                            job: job,
                            onOpen: () => _open(l),
                            onPractice: () => _open(l, practice: true),
                            onEdit: () => _open(l, practice: false),
                            onRetry: jobId == null ? null : () => runner.retry(jobId),
                            onCancel: jobId == null ? null : () => runner.cancel(jobId),
                            onRename: () => _rename(l),
                            onDelete: () => _delete(l),
                            onEditIdioms: l.sourceType != 'script'
                                ? null
                                : () => context.go(l.conversation ? conversationEditPath(l.id) : idiomEditPath(l.id)),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _empty(BuildContext context) => EmptyState(
        icon: LucideIcons.libraryBig,
        title: 'No lessons yet',
        message: ref.read(isPhoneProvider)
            ? 'Lessons are made on your PC. Pair this phone with Echo on your PC to get them.'
            : 'Import an audio or video clip, or drop one anywhere on this window. '
                'Echo transcribes it, finds the speaking groups and maps the melody.',
        actions: [
          if (ref.read(isPhoneProvider))
            EchoButton(
              label: 'Get lessons from your PC',
              icon: LucideIcons.monitorSmartphone,
              variant: EchoButtonVariant.primary,
              onPressed: () => context.go(Destination.link.path),
            )
          else
          EchoButton(
            label: 'Import a file',
            icon: LucideIcons.fileAudio,
            variant: EchoButtonVariant.primary,
            onPressed: () => showNewLessonDialog(context),
          ),
          EchoButton(label: 'Write a lesson', icon: LucideIcons.quote, onPressed: () => _chooseScript(context)),
        ],
      );

  /// [practice]: true opens the Studio, false the Editor, null the default
  /// (the Editor while words are flagged, else the Studio).
  Future<void> _open(LessonSummary l, {bool? practice}) async {
    final db = ref.read(databaseProvider);
    await (db.update(db.lessons)..where((x) => x.id.equals(l.id))).write(LessonsCompanion(lastOpenedAt: Value(DateTime.now().toUtc())));
    // Lessons with flagged words open in the editor first; the rest go to practice.
    if (mounted) context.go((practice ?? !l.needsReview) ? studioPath(l.id) : editorPath(l.id));
  }

  Future<void> _rename(LessonSummary l) async {
    final title = await showTextPrompt(context, title: 'Rename lesson', initial: l.title, action: 'Rename');
    if (title == null || title.trim().isEmpty || title.trim() == l.title) return;
    final db = ref.read(databaseProvider);
    await (db.update(db.lessons)..where((x) => x.id.equals(l.id))).write(LessonsCompanion(title: Value(title.trim())));
  }

  Future<void> _delete(LessonSummary l) async {
    final ok = await showConfirm(
      context,
      title: 'Delete "${l.title}"?',
      message: 'The transcript, groups and timing are removed. Your original file is not touched.',
      action: 'Delete',
    );
    if (ok != true) return;
    await ref.read(jobRunnerProvider.notifier).deleteLesson(l.id);
    if (mounted) EchoToast.show(context, 'Deleted "${l.title}"', icon: LucideIcons.trash2);
  }
}

/// What to write: an idiom set or a conversation.
Future<void> _chooseScript(BuildContext context) => showEchoSheet<void>(
      context,
      title: 'Write a lesson',
      builder: (sheet) {
        final echo = context.echo;
        final p = echo.palette;
        Widget option(IconData icon, String title, String text, String path) => Pressable(
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(sheet).pop();
                router.go(path);
              },
              semanticLabel: '$title. $text',
              builder: (context, s) => Container(
                padding: const EdgeInsets.all(Space.x4),
                decoration: BoxDecoration(
                  color: s.hovered ? p.surface2 : p.surface1,
                  borderRadius: Radii.card,
                  border: Border.all(color: p.lineSubtle),
                ),
                child: Row(children: [
                  Icon(icon, size: 20, color: p.reference),
                  const SizedBox(width: Space.x3),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: echo.text.label),
                      const SizedBox(height: 2),
                      Text(text, style: echo.text.caption.copyWith(color: p.textSecondary)),
                    ]),
                  ),
                  Icon(LucideIcons.chevronRight, size: 16, color: p.textTertiary),
                ]),
              ),
            );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          option(LucideIcons.quote, 'Idiom set', 'Phrases with their meaning and example sentences, said one by one.', idiomSetPath),
          const SizedBox(height: Space.x2),
          option(LucideIcons.messagesSquare, 'Conversation', 'Lines to role-play: hear the other person, then say your line.', conversationPath),
        ]);
      },
    );
