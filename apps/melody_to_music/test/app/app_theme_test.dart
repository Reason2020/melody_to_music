// Every text/background pair in both colour schemes, and text on the brand
// colours, has at least 4.5:1 contrast (WCAG AA for normal text).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/theme/app_palette.dart';
import 'package:melody_to_music/app/theme/app_theme.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  for (final (name, s) in [
    ('light', AppTheme.lightScheme),
    ('dark', AppTheme.darkScheme),
  ]) {
    test('$name scheme: text pairs have 4.5:1 contrast', () {
      final pairs = {
        'primary': (s.onPrimary, s.primary),
        'primaryContainer': (s.onPrimaryContainer, s.primaryContainer),
        'secondary': (s.onSecondary, s.secondary),
        'secondaryContainer': (s.onSecondaryContainer, s.secondaryContainer),
        'tertiary': (s.onTertiary, s.tertiary),
        'tertiaryContainer': (s.onTertiaryContainer, s.tertiaryContainer),
        'error': (s.onError, s.error),
        'surface': (s.onSurface, s.surface),
        'surfaceVariant on highest': (
          s.onSurfaceVariant,
          s.surfaceContainerHighest,
        ),
        'primary on surface': (s.primary, s.surface),
        'primary on lowest': (s.primary, s.surfaceContainerLowest),
        'inverse': (s.onInverseSurface, s.inverseSurface),
      };
      for (final MapEntry(:key, value: (fg, bg)) in pairs.entries) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: key);
      }
    });
  }

  test('ink and navy are readable on every brand colour', () {
    for (final bg in [
      AppPalette.orange,
      AppPalette.yellow,
      AppPalette.cream,
      Colors.white,
    ]) {
      expect(contrast(AppPalette.ink, bg), greaterThanOrEqualTo(4.5));
    }
    expect(
      contrast(AppPalette.navy, AppPalette.sky),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppPalette.orangeText, AppPalette.cream),
      greaterThanOrEqualTo(4.5),
    );
  });
}
