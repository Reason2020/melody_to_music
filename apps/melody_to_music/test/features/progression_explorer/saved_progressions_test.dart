import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/features/playground/progression_explorer/application/progression_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/progression_explorer/application/saved_progressions_cubit.dart';
import 'package:melody_to_music/features/playground/progression_explorer/domain/saved_progression.dart';
import 'package:melody_to_music/features/playground/progression_explorer/presentation/progression_explorer_page.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/in_memory_saved_progressions.dart';

Progression prog(String key, String numerals) =>
    Progression.parse(MusicalKey.parse(key), numerals);

void main() {
  late InMemorySavedProgressions repo;
  late FakeAudioEngine audio;
  setUp(() async {
    repo = InMemorySavedProgressions();
    audio = FakeAudioEngine();
    await audio.initialize();
  });

  group('SavedProgressionsCubit', () {
    test('saves with id, dates and a trimmed name; deletes', () async {
      final now = DateTime(2026, 12, 15);
      final c = SavedProgressionsCubit(
        repo,
        clock: () => now,
        newId: () => 'x',
      );
      await c.save('  Verse ', prog('C major', 'I V'), 100);
      final saved = c.state.items.single;
      expect((saved.id, saved.name, saved.bpm), ('x', 'Verse', 100));
      expect((saved.createdAt, saved.updatedAt), (now, now));
      expect(c.state.message, 'Saved "Verse".');
      await c.delete(saved);
      expect(c.state.items, isEmpty);
    });

    test('ids are unique; an empty name gets the suggested one', () async {
      final c = SavedProgressionsCubit(repo);
      await c.save('', prog('G major', 'I V vi IV'), 90);
      await c.save(' ', prog('G major', 'I V vi IV'), 90);
      expect({for (final s in c.state.items) s.id}, hasLength(2));
      expect(c.state.items.first.name, 'I–V–vi–IV in G major');
    });

    test('the longest progression still gets a name that fits', () {
      final name = SavedProgressionsCubit.suggestedName(
        prog('F# minor', List.filled(8, 'vii°7/VII').join(' ')),
      );
      expect(
        name.length,
        lessThanOrEqualTo(SavedProgressionsCubit.maxNameLength),
      );
    });

    test('a storage error keeps the list and says so', () async {
      final c = SavedProgressionsCubit(repo);
      await c.save('a', prog('C major', 'I V'), 90);
      repo.fails = true;
      await c.save('b', prog('C major', 'I IV'), 90);
      expect(c.state.items.single.name, 'a');
      expect(c.state.message, contains('could not be saved'));
      await c.delete(c.state.items.single);
      expect(c.state.items, hasLength(1));
      await c.load();
      expect(c.state.loading, isFalse);
      expect(c.state.message, contains('could not be loaded'));
    });
  });

  test('opening restores key, spelling, chords and tempo, and plays', () {
    final c = ProgressionExplorerCubit(audio)
      ..loadSaved(
        SavedProgression(
          id: '1',
          name: 'n',
          progression: prog('Bb minor', 'i iv V7 i'),
          bpm: 140,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );
    expect(c.state.key.name, 'B♭ minor');
    expect(c.state.progression.chordSymbols, 'B♭m–E♭m–F7–B♭m');
    expect(c.state.bpm, 140);
    expect(audio.scheduled, hasLength(1));
    c.stop();
  });

  testWidgets('save, clear, open again, delete (landscape phone)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final explorer = ProgressionExplorerCubit(audio);
    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: explorer),
            BlocProvider(create: (_) => SavedProgressionsCubit(repo)),
          ],
          child: const ProgressionExplorerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> menu(String item) async {
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    // Nothing to save yet: the item is disabled.
    await menu('Save this progression…');
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tapAt(const Offset(5, 355));
    await tester.pumpAndSettle();
    await menu('Open saved…');
    expect(find.textContaining('Nothing saved yet'), findsOneWidget);
    await tester.tapAt(const Offset(370, 5));
    await tester.pumpAndSettle();

    explorer
      ..add(RomanNumeral.parse('I'))
      ..add(RomanNumeral.parse('V7/V'));
    await tester.pumpAndSettle();
    await menu('Save this progression…');
    expect(find.text('I–V7/V in C major'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'My song');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved "My song".'), findsOneWidget);
    expect(repo.items.single.progression.chordSymbols, 'C–D7');
    expect(tester.takeException(), isNull);

    explorer.clear();
    await tester.pumpAndSettle();
    await menu('Open saved…');
    await tester.tap(find.text('My song'));
    await tester.pumpAndSettle();
    expect(explorer.state.progression.symbol, 'I–V7/V');
    explorer.stop();
    await tester.pumpAndSettle();

    await menu('Open saved…');
    await tester.tap(find.byTooltip('Delete My song'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(repo.items, isEmpty);
    expect(find.textContaining('Nothing saved yet'), findsOneWidget);
  });
}
