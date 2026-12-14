import 'package:equatable/equatable.dart';
import 'package:music_theory/music_theory.dart';

/// Everything the explorer shows about one key.
final class NoteDescription extends Equatable {
  const NoteDescription({
    required this.midi,
    required this.name,
    required this.alternativeNames,
    required this.isBlackKey,
    required this.frequency,
  });

  /// Describes the key [midi]. White keys are named by their letter; black keys
  /// by a sharp or flat according to [prefer], with the other spelling listed
  /// as an alternative.
  ///
  /// Alternatives are limited to single sharps and flats: double accidentals
  /// are correct theory but only confusing at this stage.
  factory NoteDescription.ofKey(
    int midi, {
    AccidentalPreference prefer = AccidentalPreference.sharps,
  }) {
    final note = Note.fromMidi(midi, prefer: prefer);
    return NoteDescription(
      midi: midi,
      name: note,
      alternativeNames: [
        for (final n in note.enharmonicSpellings)
          if (n != note && n.accidental.alteration.abs() <= 1) n,
      ],
      isBlackKey: PitchClass(midi).isBlackKey,
      frequency: note.frequency(),
    );
  }

  final int midi;
  final Note name;
  final List<Note> alternativeNames;
  final bool isBlackKey;

  /// Hz, equal temperament, A4 = 440.
  final double frequency;

  int get octave => name.octave;

  /// One beginner-friendly sentence about this key.
  String get explanation {
    if (isBlackKey) {
      final sharp = Note.fromMidi(midi);
      final flat = Note.fromMidi(midi, prefer: AccidentalPreference.flats);
      final below = Note.fromMidi(midi - 1).displayName;
      final above = Note.fromMidi(midi + 1).displayName;
      return 'A black key has two names. It is one semitone above $below, so '
          'it is ${sharp.displayName} ("$below sharp"), and one semitone below '
          '$above, so it is also ${flat.displayName} ("$above flat").';
    }
    final letter = name.letter;
    if (letter == NoteLetter.e || letter == NoteLetter.b) {
      final next = Note.fromMidi(midi + 1).displayName;
      return 'There is no black key between ${name.displayName} and $next: '
          'they are only one semitone apart.';
    }
    if (letter == NoteLetter.f || letter == NoteLetter.c) {
      final previous = Note.fromMidi(midi - 1).displayName;
      return 'There is no black key between $previous and ${name.displayName}: '
          'they are only one semitone apart.';
    }
    return 'White keys use the seven letter names A B C D E F G, repeating '
        'every octave.';
  }

  @override
  List<Object?> get props => [midi, name, alternativeNames, isBlackKey];
}
