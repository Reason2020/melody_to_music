import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/about/presentation/about_page.dart';
import '../../features/dev/audio_lab/audio_lab_page.dart';
import '../../features/learn/application/lesson_catalog_cubit.dart';
import '../../features/learn/application/lesson_player_cubit.dart';
import '../../features/learn/domain/progress_repository.dart';
import '../../features/learn/presentation/learn_page.dart';
import '../../features/learn/presentation/lesson_page.dart';
import '../../features/playground/chord_explorer/application/chord_explorer_cubit.dart';
import '../../features/playground/chord_explorer/presentation/chord_explorer_page.dart';
import '../../features/playground/interval_explorer/application/interval_explorer_cubit.dart';
import '../../features/playground/interval_explorer/presentation/interval_explorer_page.dart';
import '../../features/playground/keyboard_explorer/application/keyboard_explorer_cubit.dart';
import '../../features/playground/keyboard_explorer/presentation/keyboard_explorer_page.dart';
import '../../features/playground/presentation/playground_page.dart';
import '../../features/playground/progression_explorer/application/progression_explorer_cubit.dart';
import '../../features/playground/progression_explorer/application/saved_progressions_cubit.dart';
import '../../features/playground/progression_explorer/domain/saved_progression_repository.dart';
import '../../features/playground/progression_explorer/presentation/progression_explorer_page.dart';
import '../../features/playground/rhythm_explorer/application/rhythm_explorer_cubit.dart';
import '../../features/playground/rhythm_explorer/presentation/rhythm_explorer_page.dart';
import '../../features/playground/scale_explorer/application/scale_explorer_cubit.dart';
import '../../features/playground/scale_explorer/presentation/scale_explorer_page.dart';
import '../../features/progress/presentation/progress_page.dart';
import '../../shared/widgets/home_shell.dart';
import '../di/injection.dart';
import 'app_routes.dart';

GoRouter createAppRouter() {
  // Full-screen pages (e.g. the keyboard) are pushed on the root navigator so
  // they cover the bottom navigation bar.
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.learn,
    routes: [
      // Full screen, above the tabs.
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const AboutPage(),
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
                            onProgress: context
                                .read<LessonCatalogCubit>()
                                .update,
                          ),
                          child: LessonPage(
                            nextLesson: Curriculum.after(lesson),
                            onOpenLesson: (next) => context.pushReplacement(
                              AppRoutes.lesson(next.id),
                            ),
                          ),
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
                      create: (_) =>
                          KeyboardExplorerCubit(getIt<AudioEngine>()),
                      child: const KeyboardExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'intervals',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) =>
                          IntervalExplorerCubit(getIt<AudioEngine>()),
                      child: const IntervalExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'scales',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => ScaleExplorerCubit(getIt<AudioEngine>()),
                      child: const ScaleExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'chords',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => ChordExplorerCubit(getIt<AudioEngine>()),
                      child: const ChordExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'progressions',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => MultiBlocProvider(
                      providers: [
                        BlocProvider(
                          create: (_) =>
                              ProgressionExplorerCubit(getIt<AudioEngine>()),
                        ),
                        BlocProvider(
                          create: (_) => SavedProgressionsCubit(
                            getIt<SavedProgressionRepository>(),
                          ),
                        ),
                      ],
                      child: const ProgressionExplorerPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'rhythm',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => BlocProvider(
                      create: (_) => RhythmExplorerCubit(getIt<AudioEngine>()),
                      child: const RhythmExplorerPage(),
                    ),
                  ),
                  if (!kReleaseMode)
                    GoRoute(
                      path: 'audio-lab',
                      parentNavigatorKey: rootKey,
                      builder: (context, state) => AudioLabPage(
                        engine: getIt<AudioEngine>(),
                        input: getIt<AudioInput>(),
                      ),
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
