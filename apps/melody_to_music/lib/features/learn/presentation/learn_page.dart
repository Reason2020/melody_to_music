import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/placeholder_view.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      title: 'Learn',
      message: 'Lessons arrive in milestone M4.',
    );
  }
}
