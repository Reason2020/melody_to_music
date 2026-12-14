import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';

void main() {
  late List<String> events;

  Future<void> pumpKeyboard(WidgetTester tester) async {
    events = [];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 800,
            height: 200,
            // C4–C5: 8 white keys of 100 px.
            child: PianoKeyboard(
              firstMidi: 60,
              lastMidi: 72,
              onKeyDown: (m) => events.add('down $m'),
              onKeyUp: (m) => events.add('up $m'),
            ),
          ),
        ),
      ),
    );
  }

  Offset at(WidgetTester tester, double x, double y) =>
      tester.getTopLeft(find.byType(PianoKeyboard)) + Offset(x, y);

  testWidgets('wiggling on a key edge does not retrigger notes', (
    tester,
  ) async {
    await pumpKeyboard(tester);
    // Finger on D near the D–E edge, then tiny movements across the edge.
    final gesture = await tester.startGesture(at(tester, 195, 190));
    for (var i = 0; i < 10; i++) {
      await gesture.moveTo(at(tester, i.isEven ? 205 : 195, 190));
    }
    await gesture.up();
    expect(events, ['down 62', 'up 62']);
  });

  testWidgets('a real glissando plays every key it crosses', (tester) async {
    await pumpKeyboard(tester);
    final gesture = await tester.startGesture(at(tester, 50, 190)); // C
    for (var x = 60.0; x <= 450; x += 10) {
      await gesture.moveTo(at(tester, x, 190));
    }
    await gesture.up();
    expect(events.where((e) => e.startsWith('down')), [
      'down 60',
      'down 62',
      'down 64',
      'down 65',
      'down 67',
    ]);
    expect(events.last, 'up 67');
  });

  testWidgets('two fingers play two keys; lifting one keeps the other', (
    tester,
  ) async {
    await pumpKeyboard(tester);
    final a = await tester.startGesture(at(tester, 50, 190));
    final b = await tester.startGesture(at(tester, 250, 190));
    await a.up();
    expect(events, ['down 60', 'down 64', 'up 60']);
    await b.up();
    expect(events.last, 'up 64');
  });
}
