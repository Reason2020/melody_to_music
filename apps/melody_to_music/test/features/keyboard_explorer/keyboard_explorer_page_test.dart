import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/features/playground/keyboard_explorer/application/keyboard_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/keyboard_explorer/presentation/keyboard_explorer_page.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/keyboard_layout.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine audio;

  Future<void> pumpPage(WidgetTester tester) async {
    audio = FakeAudioEngine();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => KeyboardExplorerCubit(audio),
          child: const KeyboardExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Taps the centre of the lower part of a white key or the middle of a black
  /// key, using the same geometry the widget draws.
  Future<void> tapKey(WidgetTester tester, int midi) async {
    final area = tester.getRect(find.byType(PianoKeyboard));
    final layout = KeyboardLayout(firstMidi: 48, lastMidi: 72, size: area.size);
    final rect = layout.geometryOf(midi).rect;
    final point = LayoutWhite.isWhite(midi)
        ? Offset(rect.center.dx, rect.bottom - 5)
        : rect.center;
    await tester.tapAt(area.topLeft + point);
    await tester.pump();
  }

  testWidgets('tapping a key plays it and shows its name', (tester) async {
    await pumpPage(tester);
    expect(
      find.text('Tap any key to hear it and see its name.'),
      findsOneWidget,
    );

    await tapKey(tester, 61);
    expect(find.text('C♯4'), findsOneWidget);
    expect(find.text('also D♭4'), findsOneWidget);
    expect(find.text('Black key'), findsOneWidget);
    expect(audio.log, ['on 61', 'off 61']);
  });

  testWidgets('steps mode measures a whole step', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Steps'));
    await tester.pumpAndSettle();

    await tapKey(tester, 60);
    expect(find.textContaining('now tap a second key'), findsOneWidget);
    await tapKey(tester, 62);
    expect(find.text('2 semitones = a whole step'), findsOneWidget);
    expect(find.text('C4 → D4 (up)'), findsOneWidget);
  });

  testWidgets('fits a landscape phone without overflow', (tester) async {
    // iPhone in landscape, minus the notch insets: roughly 740 × 360 points.
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpPage(tester);
    await tapKey(tester, 61);
    expect(tester.takeException(), isNull);
    expect(find.text('C♯4'), findsOneWidget);
  });

  testWidgets('E to F is explained as a white-key half step', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Steps'));
    await tester.pumpAndSettle();
    await tapKey(tester, 64);
    await tapKey(tester, 65);
    expect(find.text('1 semitone = a half step'), findsOneWidget);
    expect(find.textContaining('no black key between them'), findsOneWidget);
  });
}

abstract final class LayoutWhite {
  static bool isWhite(int midi) => !KeyboardLayout.isBlackKey(midi);
}
