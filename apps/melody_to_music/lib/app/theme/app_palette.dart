import 'package:material_ui/material_ui.dart';

/// Brand colours (colorhunt.co palette FF933E · FFCB56 · FFE9A9 · 73A5CA) and
/// the dark inks used for text on them.
///
/// The bright colours are too light for white text (orange on white is about
/// 2.3:1), so text and icons on them use [ink] or [navy] instead.
abstract final class AppPalette {
  static const Color orange = Color(0xFFFF933E);
  static const Color yellow = Color(0xFFFFCB56);
  static const Color cream = Color(0xFFFFE9A9);
  static const Color sky = Color(0xFF73A5CA);

  /// Dark brown for text on orange, yellow and cream.
  static const Color ink = Color(0xFF3A2410);

  /// Dark blue for text on sky.
  static const Color navy = Color(0xFF0E2233);

  /// Darker shades: the "pressed down" edge under chunky buttons and tiles.
  static const Color orangeDeep = Color(0xFFD9701E);
  static const Color yellowDeep = Color(0xFFDDA62A);
  static const Color skyDeep = Color(0xFF4F83AB);

  /// Orange dark enough for text on light surfaces (≥ 4.5:1 on cream).
  static const Color orangeText = Color(0xFFA34A00);
}
