import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/error/result.dart';
import '../domain/saved_progression.dart';
import '../domain/saved_progression_repository.dart';

final class SavedProgressionsState extends Equatable {
  const SavedProgressionsState({
    this.items = const [],
    this.loading = true,
    this.message,
  });

  /// Most recently changed first.
  final List<SavedProgression> items;
  final bool loading;

  /// What to tell the user about the last operation, e.g. that it failed.
  final String? message;

  @override
  List<Object?> get props => [items, loading, message];
}

/// The learner's saved progressions: list, save, delete. A storage error
/// leaves the list as it was and sets a message.
class SavedProgressionsCubit extends Cubit<SavedProgressionsState> {
  SavedProgressionsCubit(
    this._repository, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? const Uuid().v4,
       super(const SavedProgressionsState());

  final SavedProgressionRepository _repository;
  final DateTime Function() _clock;
  final String Function() _newId;

  static const maxNameLength = 60;

  /// The name suggested when saving: "I–V–vi–IV in C major".
  static String suggestedName(Progression progression) {
    final name = '$progression';
    return name.length <= maxNameLength
        ? name
        : name.substring(0, maxNameLength);
  }

  Future<void> load() => _reload(null);

  /// Saves [progression] as a new entry. An empty [name] gets the suggested
  /// one.
  Future<void> save(String name, Progression progression, int bpm) async {
    final trimmed = name.trim();
    final now = _clock();
    final saved = SavedProgression(
      id: _newId(),
      name: trimmed.isEmpty ? suggestedName(progression) : trimmed,
      progression: progression,
      bpm: bpm,
      createdAt: now,
      updatedAt: now,
    );
    await _finish(
      await _repository.save(saved),
      done: 'Saved "${saved.name}".',
      failed: 'The progression could not be saved.',
    );
  }

  Future<void> delete(SavedProgression saved) async => _finish(
    await _repository.delete(saved.id),
    done: 'Deleted "${saved.name}".',
    failed: 'The progression could not be deleted.',
  );

  Future<void> _finish(
    Result<void> result, {
    required String done,
    required String failed,
  }) async {
    if (result is Err<void>) {
      _emit(state.items, failed);
    } else {
      await _reload(done);
    }
  }

  Future<void> _reload(String? message) async {
    final result = await _repository.loadAll();
    switch (result) {
      case Ok(:final value):
        _emit(value, message);
      case Err():
        _emit(state.items, 'Saved progressions could not be loaded.');
    }
  }

  void _emit(List<SavedProgression> items, String? message) {
    if (isClosed) return;
    // Clear first, so that the same message twice is two changes.
    if (message != null && message == state.message) {
      emit(SavedProgressionsState(items: state.items, loading: false));
    }
    emit(
      SavedProgressionsState(items: items, loading: false, message: message),
    );
  }
}
