import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/features/playground/keyboard_explorer/domain/note_description.dart';
import 'package:melody_to_music/features/playground/keyboard_explorer/domain/step_description.dart';
import 'package:music_theory/music_theory.dart';

List<String> names(List<Note> notes) => notes.map((n) => n.toString()).toList();

void main() {
  group('NoteDescription', () {
    test('white key: letter name, octave, frequency', () {
      final a4 = NoteDescription.ofKey(69);
      expect(a4.name.toString(), 'A4');
      expect(a4.isBlackKey, isFalse);
      expect(a4.frequency, 440);
      expect(a4.alternativeNames, isEmpty);
    });

    test('black key: both single-accidental names', () {
      final sharp = NoteDescription.ofKey(61);
      expect(sharp.name.toString(), 'C#4');
      expect(names(sharp.alternativeNames), ['Db4']);
      final flat = NoteDescription.ofKey(
        61,
        prefer: AccidentalPreference.flats,
      );
      expect(flat.name.toString(), 'Db4');
      expect(names(flat.alternativeNames), ['C#4']);
    });

    test('E, F, B and C mention their single-accidental spellings', () {
      expect(names(NoteDescription.ofKey(64).alternativeNames), ['Fb4']);
      expect(names(NoteDescription.ofKey(65).alternativeNames), ['E#4']);
      // C4's other name B#3 belongs to the octave below (octave follows the letter).
      expect(names(NoteDescription.ofKey(60).alternativeNames), ['B#3']);
      // D has only double-accidental spellings, which are left out.
      expect(NoteDescription.ofKey(62).alternativeNames, isEmpty);
    });

    test('explanations name the right neighbours', () {
      expect(NoteDescription.ofKey(61).explanation, contains('above C'));
      expect(NoteDescription.ofKey(61).explanation, contains('below D'));
      expect(
        NoteDescription.ofKey(64).explanation,
        contains('between E and F'),
      );
      expect(
        NoteDescription.ofKey(60).explanation,
        contains('between B and C'),
      );
    });
  });

  group('StepDescription', () {
    test('classifies half steps, whole steps and octaves', () {
      expect(StepDescription.between(60, 60).kind, StepKind.sameKey);
      expect(StepDescription.between(60, 61).kind, StepKind.halfStep);
      expect(StepDescription.between(60, 62).kind, StepKind.wholeStep);
      expect(StepDescription.between(60, 72).kind, StepKind.octaves);
      expect(StepDescription.between(60, 84).summary, contains('2 octaves'));
      expect(StepDescription.between(60, 67).kind, StepKind.other);
    });

    test('E–F and B–C are the white-key half steps', () {
      expect(StepDescription.between(64, 65).isWhiteKeyHalfStep, isTrue);
      expect(StepDescription.between(71, 72).isWhiteKeyHalfStep, isTrue);
      expect(StepDescription.between(60, 61).isWhiteKeyHalfStep, isFalse);
      // C–D: both white, but a whole step, not a half step.
      expect(StepDescription.between(60, 62).isWhiteKeyHalfStep, isFalse);
    });

    test('distance and path work in both directions', () {
      final down = StepDescription.between(64, 60);
      expect(down.semitones, 4);
      expect(down.ascending, isFalse);
      expect(down.path, [63, 62, 61, 60]);
      expect(StepDescription.between(60, 64).path, [61, 62, 63, 64]);
    });

    test('larger distances are counted as whole + half steps', () {
      expect(
        StepDescription.between(60, 67).explanation,
        contains('3 whole steps and a half step'),
      );
      expect(
        StepDescription.between(60, 64).explanation,
        contains('2 whole steps.'),
      );
    });
  });
}
