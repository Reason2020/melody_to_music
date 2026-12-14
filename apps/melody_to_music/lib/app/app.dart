import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
  late final GoRouter _router = widget.router ?? createAppRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Melody to Music',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: _router,
    );
  }
}
