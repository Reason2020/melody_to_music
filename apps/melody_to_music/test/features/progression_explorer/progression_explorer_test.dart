import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/features/playground/progression_explorer/application/progression_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/progression_explorer/application/saved_progressions_cubit.dart';
import 'package:melody_to_music/features/playground/progression_explorer/presentation/progression_explorer_page.dart';
import 'package:melody_to_music/shared/music_ui/piano_keyboard/piano_keyboard.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/in_memory_saved_progressions.dart';

RomanNumeral rn(String s) => RomanNumeral.parse(s);

void main() {
  late FakeAudioEngine audio;
  setUp(() async {
    audio = FakeAudioEngine();
    await audio.initialize();
  });

  group('ProgressionExplorerCubit', () {
    test('adding chords appends, shows and plays each one', () {
      final c = ProgressionExplorerCubit(audio)
        ..add(rn('I'))
        ..add(rn('V7/V'));
      expect(c.state.progression.chordSymbols, 'C–D7');
      expect(c.state.active, 1);
      expect(audio.log, ['schedule 4', 'schedule 5']);
    });

    test('at most 8 chords; remove last and clear', () {
      final c = ProgressionExplorerCubit(audio);
      for (var i = 0; i < 10; i++) {
        c.add(rn('I'));
      }
      expect(c.state.numerals, hasLength(ProgressionExplorerState.maxChords));
      c.removeLast();
      expect(c.state.numerals, hasLength(7));
      c.clear();
      expect(c.state.numerals, isEmpty);
    });

    test('a new tonic keeps the numerals: same progression, new key', () {
      final c = ProgressionExplorerCubit(audio)
        ..loadPreset(ProgressionExplorerCubit.majorPresets.first);
      expect(c.state.progression.chordSymbols, 'C–F–G–C');
      c
        ..keyDown(67)
        ..keyUp(67);
      expect(c.state.progression.chordSymbols, 'G–C–D–G');
      c
        ..togglePreference()
        ..keyDown(70);
      expect(c.state.key.name, 'B♭ major');
      expect(c.state.progression.chordSymbols, 'B♭–E♭–F–B♭');
    });

    test('switching mode starts again with the minor palette and presets', () {
      final c = ProgressionExplorerCubit(audio)
        ..add(rn('I'))
        ..keyDown(57)
        ..selectMode(KeyMode.minor);
      expect(c.state.numerals, isEmpty);
      expect(c.state.key.name, 'A minor');
      expect(
        [for (final n in c.state.diatonicPalette) n.symbol],
        [
          'i', 'ii°', 'III', 'iv', 'V', 'VI', 'vii°', //
        ],
      );
      expect(c.presets, ProgressionExplorerCubit.minorPresets);
      c.loadPreset(ProgressionExplorerCubit.minorPresets.first);
      expect(c.state.progression.chordSymbols, 'Am–Dm–E–Am');
      expect(c.state.progression.cadence, Cadence.authentic);
    });

    test('the palette: triads or sevenths, and applied chords', () {
      final c = ProgressionExplorerCubit(audio);
      expect(
        [for (final n in c.state.appliedPalette) n.symbol],
        [
          'V/ii', 'vii°/ii', 'V/iii', 'vii°/iii', 'V/IV', 'vii°/IV', //
          'V/V', 'vii°/V', 'V/vi', 'vii°/vi',
        ],
      );
      c.toggleSevenths();
      expect(
        [for (final n in c.state.diatonicPalette) n.symbol],
        ['IM7', 'ii7', 'iii7', 'IVM7', 'V7', 'vi7', 'viiø7'],
      );
      expect(c.state.appliedPalette.first.symbol, 'V7/ii');
    });

    test('every preset in every key from the keyboard can be spelled', () {
      for (final prefer in AccidentalPreference.values) {
        for (var m = 48; m < 60; m++) {
          for (final mode in KeyMode.values) {
            final state = ProgressionExplorerState(
              tonicMidi: m,
              preference: prefer,
              mode: mode,
            );
            final presets = mode == KeyMode.major
                ? ProgressionExplorerCubit.majorPresets
                : ProgressionExplorerCubit.minorPresets;
            for (final p in presets) {
              final s = state.copyWith(
                numerals: Progression.parse(state.key, p.numerals).numerals,
              );
              expect(s.chords, isNotNull, reason: '${state.key} ${p.name}');
            }
            expect(state.diatonicPalette, hasLength(7));
          }
        }
      }
    });

    // testWidgets runs with a fake clock: pump(d) moves time forward.
    testWidgets('play steps through the chords at the tempo, then stops', (
      tester,
    ) async {
      final c = ProgressionExplorerCubit(audio)
        ..loadPreset(ProgressionExplorerCubit.majorPresets.first);
      // 4 chords × (bass + 3) notes.
      expect(audio.scheduled.last, hasLength(16));
      expect(c.state.active, 0);
      expect(
        c.state.chordLength,
        const Duration(milliseconds: 1333, microseconds: 333),
      );
      await tester.pump(c.state.chordLength);
      expect(c.state.active, 1);
      await tester.pump(c.state.chordLength * 3);
      expect(c.state.active, isNull);
      c.changeTempo(30);
      expect(c.state.bpm, 120);
      expect(c.state.chordLength, const Duration(seconds: 1));
      c
        ..play()
        ..stop();
      expect(c.state.active, isNull);
      c.changeTempo(1000);
      expect(c.state.bpm, ProgressionExplorerState.maxBpm);
      await c.close();
    });
  });

  testWidgets('fits a landscape phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = ProgressionExplorerCubit(audio);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: BlocProvider(
            create: (_) => SavedProgressionsCubit(InMemorySavedProgressions()),
            child: const ProgressionExplorerPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final s in ['I', 'IV', 'V7', 'I']) {
      cubit.add(rn(s));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap chords to build; strip, cadence and keyboard follow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => ProgressionExplorerCubit(audio),
          child: BlocProvider(
            create: (_) => SavedProgressionsCubit(InMemorySavedProgressions()),
            child: const ProgressionExplorerPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Tap chords above'), findsOneWidget);
    // The tonic is marked when nothing is selected.
    var keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights[60]!.badge, '1');

    await tester.tap(find.byKey(const ValueKey('add-IV')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-V')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-I')));
    await tester.pumpAndSettle();
    expect(find.text('IV'), findsOneWidget);
    expect(
      find.textContaining('Ends with an authentic cadence'),
      findsOneWidget,
    );

    // The last chord (I) is shown: C3 bass and its right hand.
    keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights[48]!.badge, 'R');

    await tester.tap(find.byKey(const ValueKey('chord-step-0')));
    await tester.pumpAndSettle();
    keyboard = tester.widget<PianoKeyboard>(find.byType(PianoKeyboard));
    expect(keyboard.highlights.keys, contains(53)); // F3 bass
    expect(keyboard.labelFor!(53), 'F');
  });
}
