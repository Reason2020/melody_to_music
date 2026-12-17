import 'dart:math' as math;

import 'package:curriculum/curriculum.dart' show beatsText;
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../app/theme/app_palette.dart';
import 'spoken_music.dart';

/// A rhythm drawn on a beat grid: one row per bar, beat lines, and a box per
/// note or rest whose width is its length (ADR 0012).
///
/// Display only: boxes are too narrow to be tap targets (an eighth note in
/// 4/4 is about 36 px on a phone), so editing happens elsewhere. Each event is
/// one semantics node ("C 4, quarter note, bar 1, beat 2"); the unfilled rest
/// of the last bar is a dashed box ("1 beat left").
class RhythmGrid extends StatelessWidget {
  const RhythmGrid({
    super.key,
    required this.layout,
    this.bars = 1,
    this.highlighted,
    this.selected,
  });

  final BarLayout layout;

  /// Bars to draw at least, so a target of two bars shows its empty space.
  final int bars;

  /// Index of the event sounding now.
  final int? highlighted;

  /// Index of the event being edited.
  final int? selected;

  static const double rowHeight = 44;

  @override
  Widget build(BuildContext context) {
    final meter = layout.timeSignature;
    final barCount = math.max(math.max(bars, layout.barCount), 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var bar = 1; bar <= barCount; bar++) ...[
          Text('Bar $bar', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 2),
          SizedBox(
            height: rowHeight,
            child: _BarRow(
              bar: bar,
              layout: layout,
              meter: meter,
              highlighted: highlighted,
              selected: selected,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.bar,
    required this.layout,
    required this.meter,
    required this.highlighted,
    required this.selected,
  });

  final int bar;
  final BarLayout layout;
  final TimeSignature meter;
  final int? highlighted;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final barStart = (bar - 1) * meter.ticksPerBar;
    final barEnd = barStart + meter.ticksPerBar;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        double x(int tick) => (tick - barStart) / meter.ticksPerBar * width;
        final boxes = <Widget>[];
        for (final placed in layout.events) {
          if (placed.endTick <= barStart || placed.startTick >= barEnd) {
            continue;
          }
          final from = math.max(placed.startTick, barStart);
          final to = math.min(placed.endTick, barEnd);
          // Only the part in the bar where the event starts is read out.
          final first = placed.startTick >= barStart;
          boxes.add(
            Positioned(
              left: x(from) + 1,
              width: math.max(x(to) - x(from) - 2, 2),
              top: 0,
              bottom: 0,
              child: _EventBox(
                placed: placed,
                announce: first,
                highlighted: placed.index == highlighted,
                selected: placed.index == selected,
              ),
            ),
          );
        }
        // Unfilled space after the music in this bar.
        final filledTo = math.min(
          math.max(layout.totalTicks, barStart),
          barEnd,
        );
        if (filledTo < barEnd) {
          boxes.add(
            Positioned(
              left: x(filledTo) + 1,
              width: math.max(x(barEnd) - x(filledTo) - 2, 2),
              top: 0,
              bottom: 0,
              child: _Remainder(
                text: beatsLeftText(barEnd - filledTo, meter),
                bar: bar,
              ),
            ),
          );
        }
        return CustomPaint(
          painter: _BeatLinesPainter(
            beats: meter.beatCount,
            color: scheme.outlineVariant,
            barline: scheme.outline,
          ),
          child: Stack(children: boxes),
        );
      },
    );
  }
}

class _EventBox extends StatelessWidget {
  const _EventBox({
    required this.placed,
    required this.announce,
    required this.highlighted,
    required this.selected,
  });

  final PlacedEvent placed;
  final bool announce;
  final bool highlighted;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rest = placed.event is TimedRest;
    final (fill, onFill) = placed.crossesBarline
        ? (scheme.errorContainer, scheme.onErrorContainer)
        : highlighted
        ? (AppPalette.orange, AppPalette.ink)
        : rest
        ? (scheme.surfaceContainerHighest, scheme.onSurfaceVariant)
        : (scheme.primaryContainer, scheme.onPrimaryContainer);
    final label = switch (placed.event) {
      TimedNote(:final note) => note.displayNameWithOctave,
      TimedRest() => 'rest',
    };
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: selected ? Border.all(color: scheme.secondary, width: 3) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: onFill),
            ),
          ),
        ),
      ),
    );
    return announce
        ? Semantics(
            label: spokenPlacedEvent(placed),
            selected: selected,
            child: ExcludeSemantics(child: box),
          )
        : ExcludeSemantics(child: box);
  }
}

class _Remainder extends StatelessWidget {
  const _Remainder({required this.text, required this.bar});

  final String text;
  final int bar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '$text in bar $bar',
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _DashedBorderPainter(color: scheme.outline),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "1 beat left", "½ beat left", "1½ beats left", "⅓ beat left" (in 6/8).
/// Beat counts come from the curriculum's `beatsText`, so the grid and the
/// lesson text always say the same.
String beatsLeftText(int ticks, TimeSignature meter) =>
    '${beatsText(ticks, meter)} left';

class _BeatLinesPainter extends CustomPainter {
  const _BeatLinesPainter({
    required this.beats,
    required this.color,
    required this.barline,
  });

  final int beats;
  final Color color;
  final Color barline;

  @override
  void paint(Canvas canvas, Size size) {
    final beat = Paint()
      ..color = color
      ..strokeWidth = 1;
    final bar = Paint()
      ..color = barline
      ..strokeWidth = 2;
    for (var i = 1; i < beats; i++) {
      final x = size.width * i / beats;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), beat);
    }
    canvas
      ..drawLine(Offset.zero, Offset(0, size.height), bar)
      ..drawLine(Offset(size.width, 0), Offset(size.width, size.height), bar);
  }

  @override
  bool shouldRepaint(_BeatLinesPainter old) =>
      old.beats != beats || old.color != color || old.barline != barline;
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}
