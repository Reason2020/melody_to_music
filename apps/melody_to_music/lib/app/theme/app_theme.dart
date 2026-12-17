import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

/// Playful, game-like theme built from [AppPalette]: warm cream surfaces,
/// orange actions, sky-blue accents, rounded chunky shapes.
abstract final class AppTheme {
  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppPalette.orangeText,
    onPrimary: Colors.white,
    primaryContainer: AppPalette.yellow,
    onPrimaryContainer: AppPalette.ink,
    secondary: Color(0xFF2F6690),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFD3E5F2),
    onSecondaryContainer: AppPalette.navy,
    tertiary: Color(0xFF7A5A00),
    onTertiary: Colors.white,
    tertiaryContainer: AppPalette.cream,
    onTertiaryContainer: AppPalette.ink,
    error: Color(0xFFB3261E),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFFFFBF2),
    onSurface: Color(0xFF2B2118),
    onSurfaceVariant: Color(0xFF5C4A3A),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFFFF7E8),
    surfaceContainer: Color(0xFFFFF2DA),
    surfaceContainerHigh: Color(0xFFFFEDCB),
    surfaceContainerHighest: Color(0xFFFFE6B8),
    outline: Color(0xFF8C7560),
    outlineVariant: Color(0xFFEBD8B8),
    inverseSurface: Color(0xFF3A2E24),
    onInverseSurface: Color(0xFFFFF2DA),
    inversePrimary: AppPalette.orange,
  );

  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppPalette.orange,
    onPrimary: AppPalette.ink,
    primaryContainer: Color(0xFF6B3A12),
    onPrimaryContainer: AppPalette.cream,
    secondary: AppPalette.sky,
    onSecondary: AppPalette.navy,
    secondaryContainer: Color(0xFF24405A),
    onSecondaryContainer: Color(0xFFD3E5F2),
    tertiary: AppPalette.yellow,
    onTertiary: AppPalette.ink,
    tertiaryContainer: Color(0xFF574313),
    onTertiaryContainer: AppPalette.cream,
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF161B24),
    onSurface: Color(0xFFF5EDDF),
    onSurfaceVariant: Color(0xFFCFC4B2),
    surfaceContainerLowest: Color(0xFF11151C),
    surfaceContainerLow: Color(0xFF1B212B),
    surfaceContainer: Color(0xFF202732),
    surfaceContainerHigh: Color(0xFF262E3A),
    surfaceContainerHighest: Color(0xFF2D3644),
    outline: Color(0xFF8E939C),
    outlineVariant: Color(0xFF3B4352),
    inverseSurface: Color(0xFFF5EDDF),
    onInverseSurface: Color(0xFF2B2118),
    inversePrimary: AppPalette.orangeText,
  );

  static ThemeData light() => _build(lightScheme);

  static ThemeData dark() => _build(darkScheme);

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(colorScheme: scheme);
    final text = base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
      ),
    );
    const pill = StadiumBorder();
    const buttonPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 12);
    final dark = scheme.brightness == Brightness.dark;
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant, width: 2),
        ),
      ),
      // The main action is always the bright brand orange with dark ink text.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.orange,
          foregroundColor: AppPalette.ink,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.6),
          shape: pill,
          padding: buttonPadding,
          minimumSize: const Size(64, 48),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: pill,
          padding: buttonPadding,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: scheme.outline, width: 2),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: pill,
          minimumSize: const Size(64, 48),
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant, width: 2),
        selectedColor: dark ? scheme.secondaryContainer : AppPalette.sky,
        checkmarkColor: dark ? scheme.onSecondaryContainer : AppPalette.navy,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: text.labelLarge?.copyWith(
          color: dark ? scheme.onSecondaryContainer : AppPalette.navy,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: dark ? scheme.primaryContainer : AppPalette.yellow,
        labelTextStyle: WidgetStatePropertyAll(
          text.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppPalette.orange,
        linearTrackColor: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        linearMinHeight: 8,
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: text.titleMedium?.copyWith(color: scheme.onSurface),
      ),
    );
  }
}
