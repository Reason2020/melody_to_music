import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/dev/audio_lab/audio_lab_page.dart';
import '../../features/learn/application/lesson_player_cubit.dart';
import '../../features/learn/domain/progress_repository.dart';
import '../../features/learn/presentation/learn_page.dart';
import '../../features/learn/presentation/lesson_page.dart';
import '../../features/onboarding/presentation/welcome_page.dart';
import '../../features/playground/chord_explorer/application/chord_explorer_cubit.dart';
import '../../features/playground/chord_explorer/presentation/chord_explorer_page.dart';
import '../../features/playground/interval_explorer/application/interval_explorer_cubit.dart';
import '../../features/playground/interval_explorer/presentation/interval_explorer_page.dart';
import '../../features/playground/keyboard_explorer/application/keyboard_explorer_cubit.dart';
import '../../features/playground/keyboard_explorer/presentation/keyboard_explorer_page.dart';
import '../../features/playground/presentation/playground_page.dart';
import '../../features/playground/progression_explorer/application/progression_explorer_cubit.dart';
import '../../features/playground/progression_explorer/presentation/progression_explorer_page.dart';
import '../../features/playground/scale_explorer/application/scale_explorer_cubit.dart';
import '../../features/playground/scale_explorer/presentation/scale_explorer_page.dart';
import '../../features/progress/presentation/progress_page.dart';
import '../../features/settings/application/settings_cubit.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../shared/widgets/home_shell.dart';
import '../di/injection.dart';
import 'app_routes.dart';

/// [settings] decides where the app starts (the welcome tour on first run)
/// and the Playground's initial note names.
GoRouter createAppRouter(SettingsCubit settings) {
  // Full-screen pages (e.g. the keyboard) are pushed on the root navigator so
  // they cover the bottom navigation bar.
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: settings.settings.onboardingDone
        ? AppRoutes.learn
        : AppRoutes.welcome,
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.learn,
                builder: (context, state) => const LearnPage(),
                routes: [
                  GoRoute(
                    path: 'lesson/:id',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) {
                      final lesson = Curriculum.byId(
                        state.pathParameters['id']!,
                      );
                      if (lesson == null) {
                        return const Scaffold(
                          body: Center(child: Text('Lesson not found.')),
                        );
                      }
                      return RepositoryProvider<AudioEngine>.value(
                        value: getIt<AudioEngine>(),
                        child: BlocProvider(
                          create: (_) => LessonPlayerCubit(
                            lesson: lesson,
                            repository: getIt<ProgressRepository>(),
                          ),
                          child: const LessonPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.playground,
                builder: (context, state) => const PlaygroundPage(),
                routes: [
                  GoRoute(
                    path: 'keyboard',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => KeyboardExplorerCubit(
                        getIt<AudioEngine>(),
                        preference: settings.settings.preference,
                      ),
                      child: const KeyboardExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'intervals',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => IntervalExplorerCubit(
                        getIt<AudioEngine>(),
                        preference: settings.settings.preference,
                      ),
                      child: const IntervalExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'scales',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => ScaleExplorerCubit(
                        getIt<AudioEngine>(),
                        preference: settings.settings.preference,
                      ),
                      child: const ScaleExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'chords',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => ChordExplorerCubit(
                        getIt<AudioEngine>(),
                        preference: settings.settings.preference,
                      ),
                      child: const ChordExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'progressions',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => ProgressionExplorerCubit(
                        getIt<AudioEngine>(),
                        preference: settings.settings.preference,
                      ),
                      child: const ProgressionExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'audio-lab',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) =>
                        AudioLabPage(engine: getIt<AudioEngine>()),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                builder: (context, state) => const ProgressPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
