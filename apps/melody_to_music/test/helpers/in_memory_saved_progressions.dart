import 'package:melody_to_music/core/error/failure.dart';
import 'package:melody_to_music/core/error/result.dart';
import 'package:melody_to_music/features/playground/progression_explorer/domain/saved_progression.dart';
import 'package:melody_to_music/features/playground/progression_explorer/domain/saved_progression_repository.dart';

/// Saved progressions in a list. Set [fails] to simulate storage errors.
class InMemorySavedProgressions implements SavedProgressionRepository {
  final List<SavedProgression> items = [];
  bool fails = false;

  static const _error = StorageFailure('disk full');

  @override
  Future<Result<List<SavedProgression>>> loadAll() async => fails
      ? const Err(_error)
      : Ok([...items]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));

  @override
  Future<Result<void>> save(SavedProgression progression) async {
    if (fails) return const Err(_error);
    items
      ..removeWhere((i) => i.id == progression.id)
      ..add(progression);
    return const Ok(null);
  }

  @override
  Future<Result<void>> delete(String id) async {
    if (fails) return const Err(_error);
    items.removeWhere((i) => i.id == id);
    return const Ok(null);
  }
}
