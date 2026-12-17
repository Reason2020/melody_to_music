import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/shared/widgets/app_logo.dart';

import 'helpers/test_dependencies.dart';

/// The logo at the top of a tab, labelled with the tab's name.
Finder tabLogo(String tab) => find.byWidgetPredicate(
  (w) => w is AppLogo && w.semanticLabel == 'Melody to Music, $tab',
);

void main() {
  testWidgets('starts on Learn and navigates between top-level areas', (
    tester,
  ) async {
    await registerTestDependencies();
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();

    expect(tabLogo('Learn'), findsOneWidget);
    expect(find.text('The keyboard and the musical alphabet'), findsOneWidget);

    await tester.tap(find.text('Playground'));
    await tester.pumpAndSettle();
    expect(tabLogo('Playground'), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(tabLogo('Progress'), findsOneWidget);
  });
}
