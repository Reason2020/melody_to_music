import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../shared/widgets/game_widgets.dart';
import '../../learn/application/lesson_catalog_cubit.dart';
import '../domain/game_stats.dart';

/// The trophy room: level, totals, badges, and each lesson's result.
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: BlocBuilder<LessonCatalogCubit, List<LessonEntry>>(
        builder: (context, entries) {
          final stats = gameStatsOf(entries);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              PlayerHud(stats: stats),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatPill(
                    icon: Icons.bolt_rounded,
                    color: AppPalette.orangeDeep,
                    label: '${stats.xp} XP',
                  ),
                  StatPill(
                    icon: Icons.star_rounded,
                    color: AppPalette.orange,
                    label: '${stats.stars} of ${stats.maxStars} stars',
                  ),
                  StatPill(
                    icon: Icons.school_rounded,
                    color: AppPalette.skyDeep,
                    label:
                        '${stats.lessonsDone} of ${stats.lessonCount} '
                        'lesson${stats.lessonCount == 1 ? '' : 's'} completed',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _Heading(
                title: 'Badges',
                trailing:
                    '${stats.badgesEarned} of ${stats.badges.length} earned',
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
                      for (final badge in stats.badges)
                        SizedBox(
                          width: width,
                          child: _BadgeTile(badge: badge),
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
  const _BadgeTile({required this.badge});

  final Achievement badge;

  static IconData _icon(String id) => switch (id) {
    'first-step' => Icons.music_note_rounded,
    'first-lesson' => Icons.local_fire_department_rounded,
    'perfect-exercise' => Icons.hearing_rounded,
    'three-stars' => Icons.star_rounded,
    'halfway' => Icons.flag_rounded,
    'maestro' => Icons.emoji_events_rounded,
    _ => Icons.military_tech_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final earned = badge.earned;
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
                earned ? _icon(badge.id) : Icons.lock_rounded,
                color: earned ? AppPalette.ink : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              badge.title,
              style: text.titleSmall?.copyWith(
                color: earned ? AppPalette.ink : scheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              badge.description,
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
    final sections = entry.lesson.sections.length;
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
              value: p.completedSections.length / sections,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  p.isComplete
                      ? 'Completed'
                      : '${p.completedSections.length} of $sections steps '
                            'done',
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
            for (final e in entry.lesson.exercises)
              if (p.exerciseScores[e.id] case final s?)
                Text(
                  '${e.title}: ${s.firstTryCorrect} of ${s.total} '
                  'right first time',
                ),
          ],
        ),
      ),
    );
  }
}
