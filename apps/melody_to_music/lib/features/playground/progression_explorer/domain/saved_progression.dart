import 'package:equatable/equatable.dart';
import 'package:music_theory/music_theory.dart';

/// A progression the learner saved in the Playground.
final class SavedProgression extends Equatable {
  const SavedProgression({
    required this.id,
    required this.name,
    required this.progression,
    required this.bpm,
    required this.createdAt,
    required this.updatedAt,
  });

  /// UUID.
  final String id;
  final String name;
  final Progression progression;
  final int bpm;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [id, name, progression, bpm, createdAt, updatedAt];
}
