import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/learn/application/lesson_catalog_cubit.dart';
import '../features/learn/domain/progress_repository.dart';
import '../features/settings/application/settings_cubit.dart';
import 'di/injection.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class MelodyToMusicApp extends StatefulWidget {
  const MelodyToMusicApp({super.key, this.router});

  /// Injected in tests; production builds create their own router.
  final GoRouter? router;

  @override
  State<MelodyToMusicApp> createState() => _MelodyToMusicAppState();
}

class _MelodyToMusicAppState extends State<MelodyToMusicApp> {
  late final GoRouter _router =
      widget.router ?? createAppRouter(getIt<SettingsCubit>());

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Lesson list and progress, shared by the Learn and Progress tabs.
        BlocProvider(
          create: (_) =>
              LessonCatalogCubit(getIt<ProgressRepository>())..refresh(),
        ),
        BlocProvider.value(value: getIt<SettingsCubit>()),
      ],
      child: MaterialApp.router(
        title: 'Melody to Music',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        routerConfig: _router,
      ),
    );
  }
}
