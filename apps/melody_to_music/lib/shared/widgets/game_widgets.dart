import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_palette.dart';
import '../../features/progress/domain/game_stats.dart';

/// A rounded, brightly coloured panel with a darker "pressed" edge along the
/// bottom, like a game tile. Text on it should use [AppPalette.ink] or
/// [AppPalette.navy].
class ChunkyPanel extends StatelessWidget {
  const ChunkyPanel({
    super.key,
    required this.color,
    required this.edge,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.gradientTo,
  });

  final Color color;
  final Color edge;
  final Color? gradientTo;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final end = gradientTo;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: edge,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: end == null ? color : null,
            gradient: end == null
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color, end],
                  ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Level, title and XP towards the next level.
class PlayerHud extends StatelessWidget {
  const PlayerHud({super.key, required this.stats});

  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final level = stats.level;
    final next = level.nextXp;
    return ChunkyPanel(
      color: AppPalette.sky,
      edge: AppPalette.skyDeep,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: AppPalette.navy),
        child: Row(
          children: [
            _LevelMedal(number: level.number),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Level ${level.number} · ${level.title}',
                    style: text.titleMedium?.copyWith(color: AppPalette.navy),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    semanticsLabel: 'Progress to the next level',
                    value: level.progress(stats.xp),
                    minHeight: 12,
                    color: AppPalette.yellow,
                    backgroundColor: AppPalette.navy.withValues(alpha: 0.18),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    next == null
                        ? '${stats.xp} XP · top level'
                        : '${stats.xp} / $next XP',
                    style: text.labelLarge?.copyWith(color: AppPalette.navy),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelMedal extends StatelessWidget {
  const _LevelMedal({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppPalette.yellow,
          shape: BoxShape.circle,
          border: Border.all(color: AppPalette.cream, width: 4),
        ),
        child: Text(
          '$number',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: AppPalette.ink, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}

/// 0–3 stars, read out as "2 of 3 stars".
class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.stars,
    this.size = 20,
    this.filledColor = AppPalette.orange,
    this.emptyColor,
  });

  final int stars;
  final double size;
  final Color filledColor;

  /// Defaults to the theme's outline variant.
  final Color? emptyColor;

  @override
  Widget build(BuildContext context) {
    final empty = emptyColor ?? Theme.of(context).colorScheme.outlineVariant;
    return Semantics(
      label: '$stars of 3 stars',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Icon(
                i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size,
                color: i < stars ? filledColor : empty,
              ),
          ],
        ),
      ),
    );
  }
}

/// A small rounded counter: icon, value and what it counts.
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.labelLarge),
          ),
        ],
      ),
    );
  }
}
