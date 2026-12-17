import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../shared/widgets/about_button.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/game_widgets.dart';
import '../../learn/application/lesson_catalog_cubit.dart';
import '../../learn/domain/game_stats.dart';
import '../../learn/presentation/game_hud.dart';

/// The trophy room: level, totals, badges, and each lesson's result.
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        // The logo replaces the tab name; screen readers still hear it.
        title: const AppLogo(semanticLabel: 'Melody to Music, Progress'),
        actions: const [AboutButton()],
      ),
      body: BlocBuilder<LessonCatalogCubit, List<LessonEntry>>(
        builder: (context, entries) {
          // Nothing to show until the catalogue has loaded.
          if (entries.isEmpty) return const SizedBox.shrink();
          final stats = gameStatsOf(entries);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              GameHud(stats: stats, showXp: true, showLessons: true),
              const SizedBox(height: 24),
              _Heading(
                title: 'Badges',
                trailing:
                    '${stats.badgesEarned} of ${stats.achievements.length} earned',
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 520 ? 3 : 2;
                  const gap = 10.0;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final a in stats.achievements)
                        SizedBox(
                          width: width,
                          child: _BadgeTile(achievement: a),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text('Lessons', style: text.titleLarge),
              ),
              const SizedBox(height: 8),
              for (final entry in entries) _LessonResult(entry: entry),
            ],
          );
        },
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Semantics(header: true, child: Text(title, style: text.titleLarge)),
        Text(
          trailing,
          style: text.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.achievement});

  final Achievement achievement;

  static IconData _icon(Award award) => switch (award) {
    Award.firstStep => Icons.music_note_rounded,
    Award.firstLesson => Icons.local_fire_department_rounded,
    Award.perfectExercise => Icons.hearing_rounded,
    Award.threeStars => Icons.star_rounded,
    Award.halfway => Icons.flag_rounded,
    Award.maestro => Icons.emoji_events_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final earned = achievement.earned;
    final award = achievement.award;
    return MergeSemantics(
      child: ChunkyPanel(
        color: earned ? AppPalette.cream : scheme.surfaceContainerLow,
        edge: earned ? AppPalette.yellowDeep : scheme.outlineVariant,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: earned
                    ? AppPalette.yellow
                    : scheme.surfaceContainerHighest,
              ),
              child: Icon(
                earned ? _icon(award) : Icons.lock_rounded,
                color: earned ? AppPalette.ink : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              award.title,
              style: text.titleSmall?.copyWith(
                color: earned ? AppPalette.ink : scheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              award.description,
              style: text.bodySmall?.copyWith(
                color: earned ? AppPalette.ink : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              earned ? 'Earned' : 'Locked',
              style: text.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: earned ? AppPalette.orangeText : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonResult extends StatelessWidget {
  const _LessonResult({required this.entry});

  final LessonEntry entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final p = entry.progress;
    final xp = GameRules.lessonXp(entry.lesson, p);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.lesson.title, style: text.titleSmall),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              semanticsLabel: 'Steps done',
              value: GameRules.stepsFraction(entry.lesson, p),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  GameRules.stepsStatus(entry.lesson, p),
                  style: text.bodySmall,
                ),
                StarRow(stars: GameRules.lessonStars(entry.lesson, p)),
                Text(
                  '$xp XP',
                  style: text.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            for (final line in GameRules.scoreLines(entry.lesson, p))
              Text(line),
          ],
        ),
      ),
    );
  }
}
