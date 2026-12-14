import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/playground/scale_explorer/application/scale_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/scale_explorer/presentation/scale_explorer_page.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';

List<String> names(List<Note> notes) => [for (final n in notes) '$n'];

void main() {
  late FakeAudioEngine audio;
  setUp(() async {
    audio = FakeAudioEngine();
    await audio.initialize();
  });

  group('ScaleExplorerCubit', () {
    test('a key press sets the tonic and sounds it', () {
      final c = ScaleExplorerCubit(audio)..keyDown(62);
      expect(c.state.scale!.name, 'D major');
      expect(names(c.state.line), [
        'D4', 'E4', 'F#4', 'G4', 'A4', 'B4', 'C#5', 'D5', //
      ]);
      expect(audio.log, ['on 62']);
    });

    test('choosing a type plays the scale', () {
      ScaleExplorerCubit(audio).selectType(ScaleType.naturalMinor);
      expect(audio.log, ['schedule 8']);
    });

    test('F♯ major is spelled with E♯; G♭ major with C♭', () {
      final c = ScaleExplorerCubit(audio)..keyDown(66);
      expect(c.state.scale!.notes.last.toString(), 'E#5');
      c.togglePreference();
      expect(c.state.scale!.name, 'G♭ major');
      expect(c.state.scale!.degree(4).toString(), 'Cb5');
    });

    test('melodic minor comes down as natural minor; degrees count down', () {
      final c = ScaleExplorerCubit(audio)
        ..keyDown(69)
        ..selectType(ScaleType.melodicMinor);
      expect(names(c.state.line).sublist(5, 7), ['F#5', 'G#5']);
      c.setDescending(true);
      expect(names(c.state.line), [
        'A5', 'G5', 'F5', 'E5', 'D5', 'C5', 'B4', 'A4', //
      ]);
      expect(c.state.degreeNumbers, [8, 7, 6, 5, 4, 3, 2, 1]);
    });

    test('every type on every key and both names is spellable', () {
      for (final prefer in AccidentalPreference.values) {
        for (var m = 60; m < 72; m++) {
          for (final type in ScaleExplorerCubit.types) {
            final s = ScaleExplorerState(
              tonicMidi: m,
              preference: prefer,
              type: type,
            );
            expect(s.scale, isNotNull, reason: '${s.tonic} $type');
          }
        }
      }
    });
  });

  testWidgets('fits a landscape phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => ScaleExplorerCubit(audio),
          child: const ScaleExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows names, steps, degree names; keys use scale spelling', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => ScaleExplorerCubit(audio)..keyDown(66),
          child: const ScaleExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('F♯ major: F♯ G♯ A♯ B C♯ D♯ E♯ F♯'), findsOneWidget);
    expect(find.text('Steps up: W W H W W W H'), findsOneWidget);
    expect(find.textContaining('7 leading tone'), findsOneWidget);
    final keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.labelFor!(77), 'E♯'); // the F key
    expect(keyboard.highlights[77]!.badge, '7');

    await tester.tap(find.text('harmonic minor'));
    await tester.pumpAndSettle();
    expect(
      find.text('F♯ harmonic minor: F♯ G♯ A B C♯ D E♯ F♯'),
      findsOneWidget,
    );
    expect(find.text('Steps up: W H W W H W+H H'), findsOneWidget);
  });
}
