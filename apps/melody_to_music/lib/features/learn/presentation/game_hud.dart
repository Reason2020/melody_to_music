import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../shared/widgets/game_widgets.dart';
import '../domain/game_stats.dart';

/// The level panel and a row of counters, shared by Learn and Progress.
class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.stats,
    this.showXp = false,
    this.showBadges = false,
    this.showLessons = false,
  });

  final GameStats stats;
  final bool showXp;
  final bool showBadges;
  final bool showLessons;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final level = stats.level;
    final badges = stats.badgesEarned;
    final lessons = stats.lessonCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerHud(
          levelNumber: level.number,
          levelTitle: level.title,
          xp: stats.xp,
          nextLevelXp: level.nextXp,
          levelProgress: level.progress(stats.xp),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (showXp)
              StatPill(
                icon: Icons.bolt_rounded,
                color: dark ? AppPalette.yellow : AppPalette.orangeText,
                label: '${stats.xp} XP',
              ),
            StatPill(
              icon: Icons.star_rounded,
              color: dark ? AppPalette.orange : AppPalette.orangeDeep,
              label: '${stats.stars} of ${stats.maxStars} stars',
            ),
            if (showBadges)
              StatPill(
                icon: Icons.emoji_events_rounded,
                color: dark ? AppPalette.sky : AppPalette.skyDeep,
                label: '$badges badge${badges == 1 ? '' : 's'}',
              ),
            if (showLessons)
              StatPill(
                icon: Icons.school_rounded,
                color: dark ? AppPalette.sky : AppPalette.skyDeep,
                label:
                    '${stats.lessonsDone} of $lessons '
                    'lesson${lessons == 1 ? '' : 's'} completed',
              ),
          ],
        ),
      ],
    );
  }
}
