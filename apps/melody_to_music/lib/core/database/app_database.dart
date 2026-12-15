import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Progressions saved from the Playground. Musical values are stored as the
/// text the theory engine parses, so a row means the same thing to any later
/// version of the app.
@DataClassName('SavedProgressionRow')
class SavedProgressions extends Table {
  /// UUID, so rows can be synced later without renumbering (ADR 0004).
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Spelled tonic with octave in ASCII, e.g. `Bb4`.
  TextColumn get tonic => text()();

  /// `major` or `minor`.
  TextColumn get mode => text()();

  /// Roman numerals separated by spaces, e.g. `I V7/V V7 I`.
  TextColumn get numerals => text()();
  IntColumn get bpm => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The app's on-device database (ADR 0009). Lesson progress is not here; it
/// stays in shared_preferences (ADR 0008).
///
/// After changing a table: raise [schemaVersion], add a migration, and run
/// `fvm dart run build_runner build` in `apps/melody_to_music`.
@DriftDatabase(tables: [SavedProgressions])
class AppDatabase extends _$AppDatabase {
  /// Opens the database file, or [executor] in tests.
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'melody_to_music'));

  @override
  int get schemaVersion => 1;
}
