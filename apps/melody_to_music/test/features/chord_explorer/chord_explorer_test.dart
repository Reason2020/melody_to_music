import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/playground/chord_explorer/application/chord_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/chord_explorer/presentation/chord_explorer_page.dart';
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

  group('ChordExplorerCubit', () {
    test('a key press sets the root and sounds it', () {
      final c = ChordExplorerCubit(audio)..keyDown(64);
      expect(c.state.chord!.symbol, 'E');
      expect(names(c.state.chord!.notes), ['E4', 'G#4', 'B4']);
      expect(audio.log, ['on 64']);
    });

    test('choosing a type or inversion plays the chord together', () {
      ChordExplorerCubit(audio)
        ..selectType(ChordType.dominantSeventh)
        ..selectInversion(3);
      expect(audio.log, ['schedule 4', 'schedule 4']);
    });

    test('broken plays one note at a time', () {
      ChordExplorerCubit(audio).playBroken();
      expect(audio.log, ['schedule 3']);
    });

    test('inversions; a triad has no third inversion', () {
      final c = ChordExplorerCubit(audio)
        ..selectType(ChordType.dominantSeventh)
        ..selectInversion(3);
      expect(c.state.chord!.symbol, 'C7/B♭');
      // Back to a triad: third inversion no longer exists.
      c.selectType(ChordType.major);
      expect(c.state.inversion, 0);
      c.selectInversion(3);
      expect(c.state.inversion, 0);
      c.selectInversion(2);
      expect(c.state.chord!.symbol, 'C/G');
    });

    test('♯/♭ names change the root spelling: C♯ vs D♭ minor', () {
      final c = ChordExplorerCubit(audio)
        ..keyDown(61)
        ..selectType(ChordType.minor);
      expect(names(c.state.chord!.tones), ['C#4', 'E4', 'G#4']);
      c.togglePreference();
      expect(names(c.state.chord!.tones), ['Db4', 'Fb4', 'Ab4']);
    });

    test(
      'a chord that would run off the keyboard is voiced an octave lower',
      () {
        // Keyboard C3–C5; B4 major 7th would reach A♯5.
        final c = ChordExplorerCubit(audio)
          ..keyDown(71)
          ..selectType(ChordType.majorSeventh);
        final notes = c.state.chord!.notes;
        expect(notes.first.toString(), 'B3');
        expect(notes.last.midi, lessThanOrEqualTo(c.state.lastMidi));
      },
    );

    test('sus chords show their other reading', () {
      final c = ChordExplorerCubit(audio)..selectType(ChordType.sus2);
      expect([for (final o in c.state.alsoReadAs) o.symbol], ['Gsus4/C']);
      c.selectType(ChordType.major);
      expect(c.state.alsoReadAs, isEmpty);
    });

    test('every type, inversion, key and naming is spellable and fits', () {
      for (final prefer in AccidentalPreference.values) {
        for (var m = 48; m <= 72; m++) {
          for (final type in ChordExplorerCubit.types) {
            for (var inv = 0; inv < type.size; inv++) {
              final s = ChordExplorerState(
                rootMidi: m,
                preference: prefer,
                type: type,
                inversion: inv,
              );
              final chord = s.chord;
              expect(chord, isNotNull, reason: '${s.root} $type');
              for (final n in chord!.notes) {
                expect(
                  n.midi,
                  inInclusiveRange(s.firstMidi, s.lastMidi),
                  reason: '${chord.symbol} $n',
                );
              }
            }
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
          create: (_) => ChordExplorerCubit(audio)..selectType(ChordType.sus2),
          child: const ChordExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows symbol, notes, intervals; keys use the chord spelling', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          // G♯ augmented: G♯ B♯ D𝄪 — B♯ sits on the C key.
          create: (_) => ChordExplorerCubit(audio)
            ..keyDown(56)
            ..selectType(ChordType.augmented),
          child: const ChordExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('G♯+: G♯ B♯ D𝄪'), findsOneWidget);
    expect(find.text('G♯ augmented triad, root position'), findsOneWidget);
    expect(find.textContaining('B♯–D𝄪: major 3rd'), findsOneWidget);
    final keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.labelFor!(60), 'B♯'); // the C key
    expect(keyboard.highlights[60]!.badge, '3');
    expect(keyboard.highlights[64]!.badge, '5'); // D𝄪 on the E key

    await tester.tap(find.text('1st'));
    await tester.pumpAndSettle();
    expect(find.text('G♯+/B♯: B♯ D𝄪 G♯'), findsOneWidget);
  });
}
