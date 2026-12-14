import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

void main() {
  group('Note.parse', () {
    test('accepts ASCII and Unicode accidentals', () {
      expect(Note.parse('C#4'), Note.parse('C♯4'));
      expect(Note.parse('Bb3'), Note.parse('B♭3'));
      expect(Note.parse('F##2'), Note.parse('Fx2'));
      expect(Note.parse('F##2'), Note.parse('F𝄪2'));
      expect(Note.parse('Ebb5'), Note.parse('E𝄫5'));
      expect(Note.parse('G♮4'), Note.parse('G4'));
    });

    test('accepts negative octaves', () {
      expect(Note.parse('C-1').midi, 0);
    });

    test('rejects malformed notation', () {
      for (final bad in ['', 'H4', 'c4', 'C', 'C###4', 'C#', '4C', 'Cbbb4']) {
        expect(
          () => Note.parse(bad),
          throwsA(isA<InvalidNotationException>()),
          reason: bad,
        );
      }
    });
  });

  group('octave boundaries (scientific pitch notation)', () {
    test('middle C is C4 = MIDI 60 and A4 is 440 Hz', () {
      expect(Note.parse('C4').midi, 60);
      expect(Note.parse('A4').frequency(), 440);
    });

    test('the octave number belongs to the letter, not the sound', () {
      expect(Note.parse('B#3').midi, 60); // sounds like C4
      expect(Note.parse('Cb4').midi, 59); // sounds like B3
      expect(Note.parse('B#3').isEnharmonicWith(Note.parse('C4')), isTrue);
      expect(Note.parse('B#3') == Note.parse('C4'), isFalse);
    });

    test('custom tuning reference', () {
      expect(Note.parse('A4').frequency(a4: 442), 442);
      expect(Note.parse('A5').frequency(a4: 432), closeTo(864, 1e-9));
    });
  });

  group('enharmonics', () {
    test('C#4 and Db4 sound the same but are different notes', () {
      final cSharp = Note.parse('C#4');
      final dFlat = Note.parse('Db4');
      expect(cSharp.isEnharmonicWith(dFlat), isTrue);
      expect(cSharp, isNot(dFlat));
    });

    test('lists every spelling up to double accidentals', () {
      expect(Note.parse('C4').enharmonicSpellings.map((n) => n.toString()), [
        'B#3',
        'C4',
        'Dbb4',
      ]);
      expect(Note.parse('G#4').enharmonicSpellings.map((n) => n.toString()), [
        'G#4',
        'Ab4',
      ]);
      expect(Note.parse('E4').enharmonicSpellings.map((n) => n.toString()), [
        'D##4',
        'E4',
        'Fb4',
      ]);
    });
  });

  group('Note.fromMidi', () {
    test('white keys are naturals', () {
      expect(Note.fromMidi(60).toString(), 'C4');
      expect(Note.fromMidi(71).toString(), 'B4');
      expect(Note.fromMidi(0).toString(), 'C-1');
    });

    test('black keys follow the preference', () {
      expect(Note.fromMidi(61).toString(), 'C#4');
      expect(
        Note.fromMidi(61, prefer: AccidentalPreference.flats).toString(),
        'Db4',
      );
      expect(Note.fromMidi(70).toString(), 'A#4');
      expect(
        Note.fromMidi(70, prefer: AccidentalPreference.flats).toString(),
        'Bb4',
      );
    });

    test('round-trips every MIDI number', () {
      for (var midi = 0; midi <= 127; midi++) {
        for (final prefer in AccidentalPreference.values) {
          expect(Note.fromMidi(midi, prefer: prefer).midi, midi);
        }
      }
    });
  });

  group('semitones and whole tones', () {
    test('E–F and B–C are semitones; the other white-key neighbours are whole tones', () {
      const letters = ['C', 'D', 'E', 'F', 'G', 'A', 'B', 'C'];
      final steps = [
        for (var i = 0; i < 7; i++)
          Note.parse('${letters[i]}4')
              .semitonesTo(Note.parse('${letters[i + 1]}${i == 6 ? 5 : 4}')),
      ];
      expect(steps, [2, 2, 1, 2, 2, 2, 1]);
    });
  });

  test('display names use music symbols', () {
    expect(Note.parse('F#4').displayNameWithOctave, 'F♯4');
    expect(Note.parse('Bbb2').displayName, 'B𝄫');
    expect(Note.parse('D4').displayName, 'D');
  });

  test('sorting is by pitch, then by letter position', () {
    final notes = ['C4', 'B#3', 'Db4', 'C#4', 'B3'].map(Note.parse).toList()
      ..sort();
    expect(notes.map((n) => n.toString()), ['B3', 'B#3', 'C4', 'C#4', 'Db4']);
  });
}
