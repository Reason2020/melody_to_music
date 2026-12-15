import 'package:drift/drift.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../domain/saved_progression.dart';
import '../domain/saved_progression_repository.dart';

/// Stores saved progressions in the app's SQLite database.
final class DriftSavedProgressionRepository
    implements SavedProgressionRepository {
  DriftSavedProgressionRepository(this._db);

  final AppDatabase _db;

  @override
  Future<Result<List<SavedProgression>>> loadAll() async {
    try {
      final rows =
          await (_db.select(_db.savedProgressions)..orderBy([
                (t) => OrderingTerm.desc(t.updatedAt),
                (t) => OrderingTerm.asc(t.name),
              ]))
              .get();
      return Ok([for (final row in rows) ?_fromRow(row)]);
    } on Object catch (e) {
      return Err(StorageFailure('Could not read saved progressions: $e'));
    }
  }

  @override
  Future<Result<void>> save(SavedProgression progression) async {
    try {
      final p = progression.progression;
      await _db
          .into(_db.savedProgressions)
          .insertOnConflictUpdate(
            SavedProgressionsCompanion.insert(
              id: progression.id,
              name: progression.name,
              tonic: p.key.tonic.toString(),
              mode: p.key.mode.name,
              numerals: p.numerals.map((n) => n.symbol).join(' '),
              bpm: progression.bpm,
              createdAt: progression.createdAt,
              updatedAt: progression.updatedAt,
            ),
          );
      return const Ok(null);
    } on Object catch (e) {
      return Err(StorageFailure('Could not save the progression: $e'));
    }
  }

  @override
  Future<Result<void>> delete(String id) async {
    try {
      await (_db.delete(
        _db.savedProgressions,
      )..where((t) => t.id.equals(id))).go();
      return const Ok(null);
    } on Object catch (e) {
      return Err(StorageFailure('Could not delete the progression: $e'));
    }
  }

  /// Null for a row this version cannot read, so that one bad row does not
  /// hide the others. The row itself is left alone.
  static SavedProgression? _fromRow(SavedProgressionRow row) {
    try {
      final key = MusicalKey(
        Note.parse(row.tonic),
        KeyMode.values.byName(row.mode),
      );
      return SavedProgression(
        id: row.id,
        name: row.name,
        progression: Progression.parse(key, row.numerals),
        bpm: row.bpm,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );
    } on InvalidNotationException {
      return null;
    } on ArgumentError {
      return null;
    }
  }
}
