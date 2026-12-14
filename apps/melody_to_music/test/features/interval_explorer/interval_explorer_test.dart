import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/playground/interval_explorer/application/interval_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/interval_explorer/presentation/interval_explorer_page.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine audio;
  setUp(() async {
    audio = FakeAudioEngine();
    await audio.initialize();
  });

  group('IntervalExplorerCubit', () {
    test('a key press sets the starting note and sounds it', () {
      final c = IntervalExplorerCubit(audio)..keyDown(62);
      expect(c.state.root.toString(), 'D4');
      expect(c.state.other.toString(), 'F#4'); // M3 above D, spelled by letter
      expect(audio.log, ['on 62']);
    });

    test('choosing an interval plays root then other note', () {
      IntervalExplorerCubit(audio).selectInterval(Interval.perfectFifth);
      expect(audio.log, ['schedule 2']);
    });

    test(
      'down a major 3rd from C4 is A♭3; the explanation pair is ordered',
      () {
        final c = IntervalExplorerCubit(audio)..setDescending(true);
        expect(c.state.other.toString(), 'Ab3');
        final (lower, upper) = c.state.pair!;
        expect([lower.toString(), upper.toString()], ['Ab3', 'C4']);
      },
    );

    test('flat names change the spelling of the result', () {
      final c = IntervalExplorerCubit(audio)
        ..keyDown(63) // D♯4 with sharp names
        ..selectInterval(Interval.majorThird);
      expect(c.state.other.toString(), 'F##4');
      c.togglePreference(); // E♭4
      expect(c.state.other.toString(), 'G4');
    });

    test('results needing a triple accidental are reported, not thrown', () {
      final c = IntervalExplorerCubit(audio)
        ..keyDown(70) // A♯4
        ..selectInterval(Interval.parse('A4'));
      // A♯ up an augmented 4th = D𝄪: still spellable.
      expect(c.state.other.toString(), 'D##5');
      final g = IntervalExplorerCubit(audio)..keyDown(68); // G♯
      g.emit(g.state.copyWith(interval: Interval.parse('AA4')));
      expect(g.state.other, isNull);
    });
  });

  testWidgets('fits a landscape phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => IntervalExplorerCubit(audio),
          child: const IntervalExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('page shows the spelled result and the explanation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => IntervalExplorerCubit(audio),
          child: const IntervalExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('C4 up a major third = E4'), findsOneWidget);
    await tester.tap(find.text('P5'));
    await tester.pumpAndSettle();
    expect(find.text('C4 up a perfect fifth = G4'), findsOneWidget);
    expect(
      find.textContaining('C–D–E–F–G spans 5 letter names'),
      findsOneWidget,
    );
    expect(find.textContaining('perfect fourth (5 + 4 = 9)'), findsOneWidget);
  });
}
