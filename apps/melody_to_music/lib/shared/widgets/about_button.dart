import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router/app_routes.dart';

/// App-bar action that opens About & credits.
class AboutButton extends StatelessWidget {
  const AboutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'About & credits',
      icon: const Icon(Icons.info_outline_rounded),
      onPressed: () => context.push(AppRoutes.about),
    );
  }
}
