import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import '../design/tokens.dart';

import '../features/link/link_page.dart';
import '../features/diagnostics/diagnostics_page.dart';
import '../features/editor/editor_page.dart';
import '../features/gallery/gallery_page.dart';
import '../features/new_lesson/conversation_page.dart';
import '../features/new_lesson/idiom_set_page.dart';
import '../features/library/library_page.dart';
import '../features/progress/progress_page.dart';
import '../features/review/review_page.dart';
import '../features/settings/settings_page.dart';
import '../features/studio/studio_page.dart';
import '../features/today/today_page.dart';
import 'destinations.dart';
import 'shell/app_shell.dart';

/// The navigator the pages (and the sheets and dialogs they open) live in.
final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

/// Screen change: the old page clears at once, the new one fades in with a
/// short upward settle.
Page<void> _page(BuildContext context, GoRouterState state, Widget child) {
  final echo = context.echo;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: echo.motion(Motion.slow),
    reverseTransitionDuration: echo.motion(Motion.medium),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // The page being left clears almost at once, so two pages never show
      // on top of each other; the new one then fades in and settles. Going
      // back runs the same order: the closing page clears, then the one
      // beneath fades back in.
      final leaving = CurvedAnimation(
        parent: secondaryAnimation,
        curve: const Interval(0, 0.15),
        reverseCurve: const Interval(0, 0.6, curve: Motion.standard),
      );
      final arriving = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.12, 1, curve: Motion.standard),
        reverseCurve: const Interval(0.6, 1),
      );
      return FadeTransition(
        opacity: ReverseAnimation(leaving),
        child: FadeTransition(
          opacity: arriving,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.012),
              end: Offset.zero,
            ).animate(arriving),
            child: child,
          ),
        ),
      );
    },
  );
}

GoRouter buildRouter({String? initialLocation}) => GoRouter(
  initialLocation: initialLocation ?? Destination.today.path,
  routes: [
    ShellRoute(
      navigatorKey: shellNavigatorKey,
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),
      routes: [
        for (final d in Destination.values)
          GoRoute(
            path: d.path,
            pageBuilder: (context, state) => _page(context, state, switch (d) {
              Destination.today => const TodayPage(),
              Destination.library => const LibraryPage(),
              Destination.studio => const StudioPage(),
              Destination.review => const ReviewPage(),
              Destination.progress => const ProgressPage(),
              Destination.link => const LinkPage(),
              Destination.settings => const SettingsPage(),
              Destination.gallery => const GalleryPage(),
              Destination.diagnostics => const DiagnosticsPage(),
            }),
            routes: [
              if (d == Destination.studio)
                GoRoute(
                  path: ':lessonId',
                  pageBuilder: (context, state) => _page(context, state, StudioPage(lessonId: state.pathParameters['lessonId'])),
                ),
              if (d == Destination.library)
                GoRoute(
                  path: 'idioms/new',
                  pageBuilder: (context, state) => _page(context, state, const IdiomSetPage()),
                ),
              if (d == Destination.library)
                GoRoute(
                  path: 'conversation/new',
                  pageBuilder: (context, state) => _page(context, state, const ConversationPage()),
                ),
              if (d == Destination.library)
                GoRoute(
                  path: ':lessonId/conversation',
                  pageBuilder: (context, state) => _page(context, state, ConversationPage(lessonId: state.pathParameters['lessonId'])),
                ),
              if (d == Destination.library)
                GoRoute(
                  path: ':lessonId/idioms',
                  pageBuilder: (context, state) => _page(context, state, IdiomSetPage(lessonId: state.pathParameters['lessonId'])),
                ),
              if (d == Destination.library)
                GoRoute(
                  path: ':lessonId/edit',
                  onExit: (context, state) => confirmLeaveEditor(context, state.pathParameters['lessonId']!),
                  pageBuilder: (context, state) => _page(context, state, EditorPage(lessonId: state.pathParameters['lessonId']!)),
                ),
            ],
          ),
      ],
    ),
  ],
);
