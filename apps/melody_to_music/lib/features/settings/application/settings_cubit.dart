import 'package:audio_engine/audio_engine.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_theory/music_theory.dart';

import '../../../core/error/result.dart';
import '../../learn/domain/progress_repository.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

final class SettingsState extends Equatable {
  const SettingsState({this.settings = const AppSettings(), this.error});

  final AppSettings settings;

  /// The latest storage problem, shown once; settings still apply for this
  /// session.
  final String? error;

  @override
  List<Object?> get props => [settings, error];
}

/// App-wide settings: loaded at start-up, applied to the audio engine, saved
/// on every change.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repository, this._audio, this._progress)
    : super(const SettingsState());

  final SettingsRepository _repository;
  final AudioEngine _audio;
  final ProgressRepository _progress;

  AppSettings get settings => state.settings;

  /// Loads the stored settings and applies them to the audio engine.
  Future<void> load() async {
    switch (await _repository.load()) {
      case Ok(:final value):
        _apply(value);
        emit(SettingsState(settings: value));
      case Err(:final failure):
        _apply(settings);
        emit(SettingsState(settings: settings, error: failure.message));
    }
  }

  Future<void> setTuning(double a4) => _update(
    settings.copyWith(
      tuningA4: a4
          .clamp(AudioEngine.minTuningA4, AudioEngine.maxTuningA4)
          .toDouble(),
    ),
  );

  Future<void> setVolume(double volume) =>
      _update(settings.copyWith(volume: volume.clamp(0.0, 1.0)));

  Future<void> setPreference(AccidentalPreference preference) =>
      _update(settings.copyWith(preference: preference));

  Future<void> setOnboardingDone({bool done = true}) =>
      _update(settings.copyWith(onboardingDone: done));

  /// Plays A4 at the current tuning and volume.
  void playTestTone() {
    if (!_audio.isReady) return;
    _audio.playNotes(const [69], duration: const Duration(seconds: 1));
  }

  /// Forgets all lesson progress. Returns false if it could not be removed.
  Future<bool> resetProgress(Iterable<String> lessonIds) async {
    final result = await _progress.reset(lessonIds);
    if (result case Err(:final failure)) {
      emit(SettingsState(settings: settings, error: failure.message));
      return false;
    }
    return true;
  }

  Future<void> _update(AppSettings next) async {
    _apply(next);
    emit(SettingsState(settings: next));
    final result = await _repository.save(next);
    if (result case Err(:final failure)) {
      if (!isClosed) {
        emit(SettingsState(settings: next, error: failure.message));
      }
    }
  }

  void _apply(AppSettings s) {
    _audio
      ..tuningA4 = s.tuningA4
      ..volume = s.volume;
  }
}
