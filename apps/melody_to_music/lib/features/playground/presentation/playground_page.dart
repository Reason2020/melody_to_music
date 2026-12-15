import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';

/// Entry point to the Playground tools. Each milestone adds one.
class PlaygroundPage extends StatelessWidget {
  const PlaygroundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Playground')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.piano),
              title: const Text('Keyboard'),
              subtitle: const Text(
                'Play, name every key, and count half and whole steps.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.keyboard),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.straighten),
              title: const Text('Intervals'),
              subtitle: const Text(
                'Pick a note and an interval: see it spelled, hear it, invert it.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.intervals),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.stairs),
              title: const Text('Scales'),
              subtitle: const Text(
                'Pick a note and a scale: see it spelled, its steps, hear it.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.scales),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.piano),
              title: const Text('Chords'),
              subtitle: const Text(
                'Pick a root and a chord: see it spelled, invert it, hear it.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.chords),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.queue_music),
              title: const Text('Progressions'),
              subtitle: const Text(
                'Build and save chord progressions in any key: numerals, '
                'functions, cadences.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.progressions),
            ),
          ),
          if (!kReleaseMode) ...[
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.science_outlined),
              title: const Text('Audio Lab'),
              subtitle: const Text('Developer test page for the audio engine'),
              onTap: () => context.push(AppRoutes.audioLab),
            ),
          ],
        ],
      ),
    );
  }
}
