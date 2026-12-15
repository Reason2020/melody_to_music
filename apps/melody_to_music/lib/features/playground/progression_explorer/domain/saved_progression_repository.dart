import '../../../../core/error/result.dart';
import 'saved_progression.dart';

abstract interface class SavedProgressionRepository {
  /// Every saved progression, most recently changed first.
  Future<Result<List<SavedProgression>>> loadAll();

  /// Adds [progression], or replaces the one with the same id.
  Future<Result<void>> save(SavedProgression progression);

  Future<Result<void>> delete(String id);
}
