import 'package:equatable/equatable.dart';
import 'package:music_theory/music_theory.dart';

/// The learner's preferences.
final class AppSettings extends Equatable {
  const AppSettings({
    this.tuningA4 = 440,
    this.volume = 1,
    this.preference = AccidentalPreference.sharps,
    this.onboardingDone = false,
  });

  /// Reads stored settings; unknown or missing values fall back to defaults,
  /// so an old or damaged document never stops the app.
  factory AppSettings.fromJson(Map<String, Object?> json) {
    const d = AppSettings();
    final tuning = json['tuningA4'];
    final volume = json['volume'];
    return AppSettings(
      tuningA4: tuning is num ? tuning.toDouble() : d.tuningA4,
      volume: volume is num ? volume.toDouble().clamp(0.0, 1.0) : d.volume,
      preference: AccidentalPreference.values.firstWhere(
        (p) => p.name == json['preference'],
        orElse: () => d.preference,
      ),
      onboardingDone: json['onboardingDone'] == true,
    );
  }

  /// Concert pitch in Hz.
  final double tuningA4;

  /// Master volume, 0–1.
  final double volume;

  /// Whether the Playground names black keys with sharps or flats at first.
  final AccidentalPreference preference;

  /// The welcome screens have been seen.
  final bool onboardingDone;

  Map<String, Object?> toJson() => {
    'tuningA4': tuningA4,
    'volume': volume,
    'preference': preference.name,
    'onboardingDone': onboardingDone,
  };

  AppSettings copyWith({
    double? tuningA4,
    double? volume,
    AccidentalPreference? preference,
    bool? onboardingDone,
  }) => AppSettings(
    tuningA4: tuningA4 ?? this.tuningA4,
    volume: volume ?? this.volume,
    preference: preference ?? this.preference,
    onboardingDone: onboardingDone ?? this.onboardingDone,
  );

  @override
  List<Object?> get props => [tuningA4, volume, preference, onboardingDone];
}
