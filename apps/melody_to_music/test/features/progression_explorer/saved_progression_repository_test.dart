// Saved progressions in a real (in-memory) SQLite database.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/core/database/app_database.dart';
import 'package:melody_to_music/core/error/result.dart';
import 'package:melody_to_music/features/playground/progression_explorer/application/progression_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/progression_explorer/data/drift_saved_progression_repository.dart';
import 'package:melody_to_music/features/playground/progression_explorer/domain/saved_progression.dart';
import 'package:music_theory/music_theory.dart';

SavedProgression saved(
  String id,
  String tonic,
  KeyMode mode,
  String numerals, {
  int minute = 0,
}) => SavedProgression(
  id: id,
  name: 'name of $id',
  progression: Progression.parse(MusicalKey(Note.parse(tonic), mode), numerals),
  bpm: 120,
  createdAt: DateTime(2026, 12, 15, 10),
  updatedAt: DateTime(2026, 12, 15, 10, minute),
);

List<SavedProgression> ok(Result<List<SavedProgression>> r) =>
    (r as Ok<List<SavedProgression>>).value;

void main() {
  late AppDatabase db;
  late DriftSavedProgressionRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftSavedProgressionRepository(db);
  });
  tearDown(() => db.close());

  test('starts empty', () async {
    expect(ok(await repo.loadAll()), isEmpty);
  });

  test('keeps spelling, mode, inversions, applied chords, tempo', () async {
    final p = saved('a', 'Bb4', KeyMode.major, 'IM7 V65/V V7 vii°7/vi vi');
    await repo.save(p);
    final loaded = ok(await repo.loadAll()).single;
    expect(loaded, p);
    expect(loaded.progression.key.name, 'B♭ major');
  });

  test('every preset and every palette chord survives a round trip', () async {
    final progressions = [
      for (final p in ProgressionExplorerCubit.majorPresets)
        Progression.parse(MusicalKey.parse('F# major'), p.numerals),
      for (final p in ProgressionExplorerCubit.minorPresets)
        Progression.parse(MusicalKey.parse('Eb minor'), p.numerals),
      for (final mode in KeyMode.values)
        for (final sevenths in [false, true])
          () {
            final s = ProgressionExplorerState(mode: mode, sevenths: sevenths);
            return Progression(s.key, [
              ...s.diatonicPalette,
              ...s.appliedPalette,
            ]);
          }(),
    ];
    for (final (i, p) in progressions.indexed) {
      await repo.save(
        SavedProgression(
          id: '$i',
          name: '$i',
          progression: p,
          bpm: 90,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );
    }
    final byId = {for (final s in ok(await repo.loadAll())) s.id: s};
    for (final (i, p) in progressions.indexed) {
      expect(byId['$i']!.progression, p);
    }
  });

  test('newest change first; saving the same id replaces; delete', () async {
    await repo.save(saved('a', 'C4', KeyMode.major, 'I IV', minute: 1));
    await repo.save(saved('b', 'A4', KeyMode.minor, 'i iv', minute: 2));
    expect([for (final s in ok(await repo.loadAll())) s.id], ['b', 'a']);

    await repo.save(saved('a', 'C4', KeyMode.major, 'I V', minute: 3));
    final all = ok(await repo.loadAll());
    expect([for (final s in all) s.id], ['a', 'b']);
    expect(all.first.progression.symbol, 'I–V');

    await repo.delete('a');
    expect([for (final s in ok(await repo.loadAll())) s.id], ['b']);
  });

  test('a row that cannot be read is skipped, not fatal', () async {
    await repo.save(saved('good', 'C4', KeyMode.major, 'I IV'));
    for (final (i, (tonic, mode, numerals)) in [
      ('H4', 'major', 'I'),
      ('C4', 'lydian', 'I'),
      ('C4', 'major', 'IX'),
    ].indexed) {
      await db
          .into(db.savedProgressions)
          .insert(
            SavedProgressionsCompanion.insert(
              id: 'bad$i',
              name: 'bad',
              tonic: tonic,
              mode: mode,
              numerals: numerals,
              bpm: 90,
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          );
    }
    expect([for (final s in ok(await repo.loadAll())) s.id], ['good']);
  });

  test('storage errors come back as failures', () async {
    await db.customStatement('DROP TABLE saved_progressions');
    expect(await repo.loadAll(), isA<Err<List<SavedProgression>>>());
    expect(
      await repo.save(saved('a', 'C4', KeyMode.major, 'I')),
      isA<Err<void>>(),
    );
    expect(await repo.delete('a'), isA<Err<void>>());
  });
}
