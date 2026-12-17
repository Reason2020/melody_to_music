import 'package:audio_engine/audio_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/licenses.dart';

/// What the app is, where its sounds and symbols come from, and every
/// licence (Salamander piano: CC BY 3.0; Bravura: SIL OFL 1.1).
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const appName = 'Melody to Music';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About & credits')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Semantics(
            header: true,
            child: Text(appName, style: text.headlineSmall),
          ),
          const SizedBox(height: 4),
          Text(
            'Learn music theory by ear and by hand, then use it to make your '
            'own music.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Everything you do stays on this device. There is no account and '
            'nothing is sent anywhere.',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text('Credits', style: text.titleLarge),
          ),
          const SizedBox(height: 8),
          const _Credit(
            icon: Icons.piano_rounded,
            title: 'Piano sound',
            body: PianoSamples.attribution,
          ),
          const _Credit(
            icon: Icons.music_note_rounded,
            title: 'Music symbols',
            body: bravuraAttribution,
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () =>
                  showLicensePage(context: context, applicationName: appName),
              icon: const Icon(Icons.description_outlined),
              label: const Text('View all licences'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(icon, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleSmall),
                  const SizedBox(height: 4),
                  Text(body, style: text.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
