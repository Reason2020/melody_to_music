import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/app/app.dart';

import 'helpers/test_dependencies.dart';

void main() {
  testWidgets('starts on Learn and navigates between top-level areas', (
    tester,
  ) async {
    await registerTestDependencies();
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Learn'), findsOneWidget);
    expect(find.text('The keyboard and the musical alphabet'), findsOneWidget);

    await tester.tap(find.text('Playground'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Playground'), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Progress'), findsOneWidget);
  });
}
