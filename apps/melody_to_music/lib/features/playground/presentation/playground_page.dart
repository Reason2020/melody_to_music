import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/placeholder_view.dart';

class PlaygroundPage extends StatelessWidget {
  const PlaygroundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      title: 'Playground',
      message: 'The interactive keyboard arrives in milestone M3.',
    );
  }
}
