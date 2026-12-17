import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_palette.dart';

/// How the logo's background is drawn.
enum LogoBackground {
  /// Rounded tile with a darker bottom edge, like a game tile. In-app use,
  /// splash screens, macOS and legacy Android icons.
  badge,

  /// Gradient filling the whole square, no rounding (iOS rounds icons).
  fullBleed,

  /// No background: only the wave and notes (Android adaptive foreground).
  none,
}

/// The Melody to Music mark: a sung melody (a cream wave) rising into music
/// (two beamed eighth notes) on the brand's yellow-to-orange tile.
///
/// Drawn in code so it stays sharp at any size; the native launch images and
/// app icons are rendered from this painter by
/// `tool/render_brand_assets_test.dart`.
class LogoPainter extends CustomPainter {
  const LogoPainter({
    this.background = LogoBackground.badge,
    this.artworkScale = 1,
  });

  final LogoBackground background;

  /// Scales the wave and notes about the centre (Android adaptive icons need
  /// the artwork inside a smaller safe zone).
  final double artworkScale;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    canvas
      ..save()
      ..translate((size.width - s) / 2, (size.height - s) / 2);

    final gradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppPalette.yellow, AppPalette.orange],
    ).createShader(Offset.zero & Size(s, s));

    switch (background) {
      case LogoBackground.badge:
        final radius = Radius.circular(s * 0.24);
        final edge = s * 0.06;
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(Offset.zero & Size(s, s), radius),
            Paint()..color = AppPalette.orangeDeep,
          )
          ..drawRRect(
            RRect.fromRectAndRadius(Offset.zero & Size(s, s - edge), radius),
            Paint()..shader = gradient,
          );
      case LogoBackground.fullBleed:
        canvas.drawRect(Offset.zero & Size(s, s), Paint()..shader = gradient);
      case LogoBackground.none:
        break;
    }

    // Artwork in unit coordinates, centred slightly above the middle so it
    // sits optically centred on the badge (whose edge is at the bottom).
    canvas
      ..translate(s / 2, s * 0.48)
      ..scale(s * artworkScale)
      ..translate(-0.5, -0.5);
    _paintWave(canvas);
    _paintNotes(canvas);
    canvas.restore();
  }

  void _paintWave(Canvas canvas) {
    final wave = Path()
      ..moveTo(0.11, 0.72)
      ..cubicTo(0.18, 0.56, 0.27, 0.56, 0.32, 0.68)
      ..cubicTo(0.36, 0.78, 0.43, 0.80, 0.47, 0.70);
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    // A darker rim so the cream line holds up on the yellow end of the
    // gradient and at small sizes.
    canvas
      ..drawPath(wave, stroke(AppPalette.orangeDeep, 0.11))
      ..drawPath(wave, stroke(AppPalette.cream, 0.07));
  }

  void _paintNotes(Canvas canvas) {
    final ink = Paint()..color = AppPalette.ink;
    // Noteheads: tilted ellipses.
    for (final c in const [Offset(0.52, 0.68), Offset(0.76, 0.60)]) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(-0.35)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 0.17, height: 0.12),
          ink,
        )
        ..restore();
    }
    // Stems on the right of each head, up to the beam.
    const stem = 0.036;
    canvas
      ..drawRect(const Rect.fromLTRB(0.585, 0.27, 0.585 + stem, 0.66), ink)
      ..drawRect(const Rect.fromLTRB(0.825, 0.19, 0.825 + stem, 0.58), ink);
    // A slanted beam joining the stems.
    final beam = Path()
      ..moveTo(0.585, 0.25)
      ..lineTo(0.825 + stem, 0.17)
      ..lineTo(0.825 + stem, 0.27)
      ..lineTo(0.585, 0.35)
      ..close();
    canvas.drawPath(beam, ink);
  }

  @override
  bool shouldRepaint(LogoPainter old) =>
      old.background != background || old.artworkScale != artworkScale;
}

/// The mark on its own, [size] logical pixels square. Decorative: wrap it in
/// a semantic label where it stands for something.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: LogoPainter()),
  );
}

/// Mark plus the "Melody to Music" wordmark, as shown at the top of the tabs
/// and on the splash. Read by screen readers as [semanticLabel].
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.markSize = 34,
    this.textStyle,
    this.semanticLabel = 'Melody to Music',
  });

  final double markSize;
  final TextStyle? textStyle;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (textStyle ?? theme.textTheme.titleLarge)?.copyWith(
      fontWeight: FontWeight.w900,
      color: theme.colorScheme.onSurface,
    );
    return Semantics(
      label: semanticLabel,
      header: true,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LogoMark(size: markSize),
            SizedBox(width: markSize * 0.3),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Melody '),
                    // Primary is the darker orange in light mode and the
                    // brand orange in dark mode: readable in both.
                    TextSpan(
                      text: 'to',
                      style: TextStyle(color: theme.colorScheme.primary),
                    ),
                    const TextSpan(text: ' Music'),
                  ],
                ),
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
