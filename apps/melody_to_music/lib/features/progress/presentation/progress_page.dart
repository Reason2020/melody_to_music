import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/placeholder_view.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      title: 'Progress',
      message: 'Learning progress arrives in milestone M4.',
    );
  }
}
