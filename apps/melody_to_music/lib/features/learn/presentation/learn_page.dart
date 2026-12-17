import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_palette.dart';
import '../../../shared/widgets/game_widgets.dart';
import '../../progress/domain/game_stats.dart';
import '../application/lesson_catalog_cubit.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: BlocBuilder<LessonCatalogCubit, List<LessonEntry>>(
        builder: (context, entries) {
          final stats = gameStatsOf(entries);
          final next = LessonCatalogCubit.nextUp(entries);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              if (entries.isNotEmpty) ...[
                PlayerHud(stats: stats),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatPill(
                      icon: Icons.star_rounded,
                      color: AppPalette.orange,
                      label: '${stats.stars} of ${stats.maxStars} stars',
                    ),
                    StatPill(
                      icon: Icons.emoji_events_rounded,
                      color: AppPalette.skyDeep,
                      label:
                          '${stats.badgesEarned} '
                          'badge${stats.badgesEarned == 1 ? '' : 's'}',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _NextUpCard(entries: entries),
                const SizedBox(height: 20),
              ],
              for (final (i, entry) in entries.indexed)
                _PathNode(
                  number: i + 1,
                  entry: entry,
                  isNext: identical(entry, next),
                  offset: _offset(i),
                  previousOffset: i == 0 ? null : _offset(i - 1),
                  nextOffset: i + 1 < entries.length ? _offset(i + 1) : null,
                  previousDone: i > 0 && entries[i - 1].progress.isComplete,
                ),
            ],
          );
        },
      ),
    );
  }

  /// A gentle zig-zag, so the lessons read as a path.
  static double _offset(int i) => const [0.0, 20.0, 40.0, 20.0][i % 4];
}

/// What to do next: start, continue, or (when all is done) go and play.
class _NextUpCard extends StatelessWidget {
  const _NextUpCard({required this.entries});

  final List<LessonEntry> entries;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final next = LessonCatalogCubit.nextUp(entries);
    final number = next == null ? 0 : entries.indexOf(next) + 1;
    final started = next?.progress.isStarted ?? false;
    const ink = AppPalette.ink;
    return ChunkyPanel(
      color: AppPalette.yellow,
      gradientTo: AppPalette.orange,
      edge: AppPalette.orangeDeep,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_rounded, color: ink),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  next == null ? 'ALL CLEAR' : 'NEXT UP',
                  style: text.labelLarge?.copyWith(
                    color: ink,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            next == null
                ? 'You have finished every lesson. Use what you know in the '
                      'Playground.'
                : 'Lesson $number: ${next.lesson.title}',
            style: text.titleLarge?.copyWith(color: ink),
          ),
          if (next != null) ...[
            const SizedBox(height: 4),
            Text(
              'Finish it for a +${GameRules.xpPerLesson} XP bonus',
              style: text.bodyMedium?.copyWith(color: ink),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: ink,
            ),
            onPressed: next == null
                ? () => context.go(AppRoutes.playground)
                : () => context.push(AppRoutes.lesson(next.lesson.id)),
            icon: Icon(
              next == null ? Icons.piano_rounded : Icons.play_arrow_rounded,
            ),
            label: Text(
              next == null
                  ? 'Open the Playground'
                  : started
                  ? 'Continue'
                  : 'Start',
            ),
          ),
        ],
      ),
    );
  }
}

/// One stop on the lesson path: a round node, joined to its neighbours, with
/// the lesson's title, status and stars beside it.
class _PathNode extends StatelessWidget {
  const _PathNode({
    required this.number,
    required this.entry,
    required this.isNext,
    required this.offset,
    required this.previousOffset,
    required this.nextOffset,
    required this.previousDone,
  });

  static const double _node = 60;
  static const double _gutter = 40 + _node + 12;
  static const double _nodeTop = 10;

  final int number;
  final LessonEntry entry;
  final bool isNext;
  final double offset;
  final double? previousOffset;
  final double? nextOffset;
  final bool previousDone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final p = entry.progress;
    final sections = entry.lesson.sections.length;
    final stars = GameRules.lessonStars(entry.lesson, p);
    final status = p.isComplete
        ? 'Completed'
        : p.isStarted
        ? '${p.completedSections.length} of $sections steps done'
        : 'Not started';
    final (fill, edge, onFill) = p.isComplete
        ? (AppPalette.orange, AppPalette.orangeDeep, AppPalette.ink)
        : isNext
        ? (AppPalette.yellow, AppPalette.yellowDeep, AppPalette.ink)
        : (
            scheme.surfaceContainerHighest,
            scheme.outlineVariant,
            scheme.onSurfaceVariant,
          );
    const doneLine = AppPalette.orange;
    final todoLine = scheme.outlineVariant;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(AppRoutes.lesson(entry.lesson.id)),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: _gutter,
                  child: CustomPaint(
                    painter: _PathPainter(
                      center: offset + _node / 2,
                      hasPrevious: previousOffset != null,
                      next: nextOffset == null ? null : nextOffset! + _node / 2,
                      nodeY: _nodeTop + _node / 2,
                      inColor: previousDone ? doneLine : todoLine,
                      outColor: p.isComplete ? doneLine : todoLine,
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(left: offset, top: _nodeTop),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: _NodeCircle(
                          size: _node,
                          fill: fill,
                          edge: edge,
                          onFill: onFill,
                          done: p.isComplete,
                          number: number,
                          highlight: isNext,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, 4, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.lesson.title, style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          entry.lesson.summary,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(status, style: text.labelLarge),
                            if (p.isComplete) StarRow(stars: stars),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NodeCircle extends StatelessWidget {
  const _NodeCircle({
    required this.size,
    required this.fill,
    required this.edge,
    required this.onFill,
    required this.done,
    required this.number,
    required this.highlight,
  });

  final double size;
  final Color fill;
  final Color edge;
  final Color onFill;
  final bool done;
  final int number;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: edge,
          boxShadow: highlight
              ? [
                  BoxShadow(
                    color: AppPalette.yellow.withValues(alpha: 0.6),
                    blurRadius: 16,
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.only(bottom: 5),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
          child: done
              ? Icon(Icons.check_rounded, color: onFill, size: 32)
              : Text(
                  '$number',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: onFill, fontWeight: FontWeight.w900),
                ),
        ),
      ),
    );
  }
}

/// Thick rounded lines from the previous node, through this one, to the next.
class _PathPainter extends CustomPainter {
  const _PathPainter({
    required this.center,
    required this.hasPrevious,
    required this.next,
    required this.nodeY,
    required this.inColor,
    required this.outColor,
  });

  final double center;
  final bool hasPrevious;
  final double? next;
  final double nodeY;
  final Color inColor;
  final Color outColor;

  @override
  void paint(Canvas canvas, Size size) {
    Paint line(Color c) => Paint()
      ..color = c
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    // The previous row's line already bends to this node's x position.
    if (hasPrevious) {
      canvas.drawLine(Offset(center, 0), Offset(center, nodeY), line(inColor));
    }
    if (next case final to?) {
      canvas.drawLine(
        Offset(center, nodeY),
        Offset(to, size.height),
        line(outColor),
      );
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.center != center ||
      old.hasPrevious != hasPrevious ||
      old.next != next ||
      old.nodeY != nodeY ||
      old.inColor != inColor ||
      old.outColor != outColor;
}
