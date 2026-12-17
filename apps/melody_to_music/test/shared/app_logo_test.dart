// The logo: read as one labelled header, wordmark readable in both themes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/theme/app_theme.dart';
import 'package:melody_to_music/shared/widgets/app_logo.dart';

void main() {
  for (final b in Brightness.values) {
    testWidgets('AppLogo (${b.name}): one header label, readable text', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: b == Brightness.light ? AppTheme.light() : AppTheme.dark(),
          home: const Scaffold(
            body: Center(
              child: AppLogo(semanticLabel: 'Melody to Music, Learn'),
            ),
          ),
        ),
      );
      expect(find.text('Melody to Music'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(AppLogo)),
        isSemantics(label: 'Melody to Music, Learn', isHeader: true),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }

  test('the painter repaints only when its settings change', () {
    const badge = LogoPainter();
    expect(badge.shouldRepaint(const LogoPainter()), isFalse);
    expect(
      badge.shouldRepaint(
        const LogoPainter(background: LogoBackground.fullBleed),
      ),
      isTrue,
    );
  });
}
