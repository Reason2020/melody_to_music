import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_palette.dart';
import '../../../shared/widgets/about_button.dart';
import '../../../shared/widgets/app_logo.dart';

/// Entry point to the Playground tools. Each milestone adds one.
class PlaygroundPage extends StatelessWidget {
  const PlaygroundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // The logo replaces the tab name; screen readers still hear it.
        title: const AppLogo(semanticLabel: 'Melody to Music, Playground'),
        actions: const [AboutButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Free play: no scores, just sounds. Try what you learned.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          _ToolCard(
            icon: Icons.piano_rounded,
            color: AppPalette.orange,
            title: 'Keyboard',
            subtitle: 'Play, name every key, and count half and whole steps.',
            onTap: () => context.push(AppRoutes.keyboard),
          ),
          _ToolCard(
            icon: Icons.straighten_rounded,
            color: AppPalette.sky,
            onColor: AppPalette.navy,
            title: 'Intervals',
            subtitle: 'Pick a note and an interval: see it spelled, hear it, invert it.',
            onTap: () => context.push(AppRoutes.intervals),
          ),
          _ToolCard(
            icon: Icons.stairs_rounded,
            color: AppPalette.yellow,
            title: 'Scales',
            subtitle:
                'Pick a note and a scale: see it spelled, its steps, hear it.',
            onTap: () => context.push(AppRoutes.scales),
          ),
          _ToolCard(
            icon: Icons.library_music_rounded,
            color: AppPalette.cream,
            title: 'Chords',
            subtitle:
                'Pick a root and a chord: see it spelled, invert it, hear it.',
            onTap: () => context.push(AppRoutes.chords),
          ),
          _ToolCard(
            icon: Icons.queue_music_rounded,
            color: AppPalette.orange,
            title: 'Progressions',
            subtitle:
                'Build and save chord progressions in any key: numerals, '
                'functions, cadences.',
            onTap: () => context.push(AppRoutes.progressions),
          ),
          _ToolCard(
            icon: Icons.music_note_rounded,
            color: AppPalette.sky,
            onColor: AppPalette.navy,
            title: 'Rhythm',
            subtitle:
                'Build a bar from note values and rests; hear it with a '
                'metronome.',
            onTap: () => context.push(AppRoutes.rhythm),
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

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.onColor = AppPalette.ink,
  });

  final IconData icon;
  final Color color;
  final Color onColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: onColor),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
