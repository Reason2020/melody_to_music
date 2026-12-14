// Hand tests for scales. Expected spellings and step patterns are the standard
// ones in Open Music Theory ("Major scales", "Minor scales", "Modes") and
// Kostka/Payne, *Tonal Harmony*, ch. 1. Properties that must hold for every
// tonic are checked exhaustively below the named cases.
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Scale scale(String tonic, ScaleType type) => Scale(Note.parse(tonic), type);

List<String> names(List<Note> notes) => [for (final n in notes) '$n'];

List<String> stepNames(List<Interval> steps) => [for (final s in steps) s.name];

/// Every spelled tonic in octave 4, 𝄫 through 𝄪.
final List<Note> allTonics = [
  for (final letter in NoteLetter.values)
    for (final accidental in Accidental.values) Note(letter, accidental, 4),
];

void main() {
  group('major scales: one letter per degree, spelled from intervals', () {
    test('C major is all naturals', () {
      expect(names(scale('C4', ScaleType.major).ascending()), [
        'C4', 'D4', 'E4', 'F4', 'G4', 'A4', 'B4', 'C5', //
      ]);
    });

    test('F major has B♭, not A♯', () {
      expect(names(scale('F4', ScaleType.major).notes), [
        'F4', 'G4', 'A4', 'Bb4', 'C5', 'D5', 'E5', //
      ]);
    });

    test('F♯ major has E♯, not F', () {
      expect(names(scale('F#4', ScaleType.major).notes), [
        'F#4', 'G#4', 'A#4', 'B4', 'C#5', 'D#5', 'E#5', //
      ]);
    });

    test('C♭ major has seven flats', () {
      expect(names(scale('Cb4', ScaleType.major).notes), [
        'Cb4', 'Db4', 'Eb4', 'Fb4', 'Gb4', 'Ab4', 'Bb4', //
      ]);
    });

    test('step pattern is W W H W W W H', () {
      expect(stepNames(scale('E4', ScaleType.major).steps), [
        'M2', 'M2', 'm2', 'M2', 'M2', 'M2', 'm2', //
      ]);
    });
  });

  group('minor scales', () {
    test('A natural minor is all naturals: W H W W H W W', () {
      final a = scale('A3', ScaleType.naturalMinor);
      expect(names(a.notes), ['A3', 'B3', 'C4', 'D4', 'E4', 'F4', 'G4']);
      expect(stepNames(a.steps), ['M2', 'm2', 'M2', 'M2', 'm2', 'M2', 'M2']);
    });

    test('harmonic minor raises the 7th: augmented 2nd between 6 and 7', () {
      final a = scale('A3', ScaleType.harmonicMinor);
      expect(names(a.notes), ['A3', 'B3', 'C4', 'D4', 'E4', 'F4', 'G#4']);
      expect(stepNames(a.steps), ['M2', 'm2', 'M2', 'M2', 'm2', 'A2', 'm2']);
    });

    test('G♯ harmonic minor spells its leading tone F𝄪, not G', () {
      expect(
        scale('G#4', ScaleType.harmonicMinor).degree(7).toString(),
        'F##5',
      );
    });

    test('classical melodic minor: raised 6 and 7 up, natural minor down', () {
      final a = scale('A3', ScaleType.melodicMinor);
      expect(names(a.ascending()), [
        'A3', 'B3', 'C4', 'D4', 'E4', 'F#4', 'G#4', 'A4', //
      ]);
      expect(names(a.descending()), [
        'A4', 'G4', 'F4', 'E4', 'D4', 'C4', 'B3', 'A3', //
      ]);
      expect(ScaleType.melodicMinor.differsDescending, isTrue);
    });

    test('jazz melodic minor is the same both ways', () {
      final a = scale('A3', ScaleType.jazzMinor);
      expect(names(a.descending()), names(a.ascending()).reversed.toList());
      expect(ScaleType.jazzMinor.differsDescending, isFalse);
    });

    test('relative major and minor share notes (C major / A minor)', () {
      final c = scale('C4', ScaleType.major);
      final a = scale('A3', ScaleType.naturalMinor);
      for (final note in a.notes) {
        expect(c.contains(note), isTrue, reason: '$note');
      }
    });
  });

  group('modes', () {
    test('each mode of C major, started on its degree, uses only naturals', () {
      final cMajor = scale('C4', ScaleType.major);
      for (var i = 0; i < 7; i++) {
        final mode = Scale(cMajor.degree(i + 1), ScaleType.modes[i]);
        for (final note in mode.notes) {
          expect(note.accidental, Accidental.natural, reason: mode.name);
        }
      }
    });

    test('D Dorian, F Lydian (B natural), B Locrian (diminished 5th F)', () {
      expect(names(scale('D4', ScaleType.dorian).notes), [
        'D4', 'E4', 'F4', 'G4', 'A4', 'B4', 'C5', //
      ]);
      expect(scale('F4', ScaleType.lydian).degree(4).toString(), 'B4');
      expect(scale('B3', ScaleType.locrian).degree(5).toString(), 'F4');
    });

    test('Ionian = major and Aeolian = natural minor', () {
      for (final tonic in allTonics) {
        try {
          expect(
            Scale(tonic, ScaleType.ionian).notes,
            Scale(tonic, ScaleType.major).notes,
          );
          expect(
            Scale(tonic, ScaleType.aeolian).notes,
            Scale(tonic, ScaleType.naturalMinor).notes,
          );
        } on SpellingOutOfRangeException {
          continue;
        }
      }
    });
  });

  group('pentatonic scales', () {
    test('C major pentatonic is C D E G A', () {
      expect(names(scale('C4', ScaleType.majorPentatonic).notes), [
        'C4', 'D4', 'E4', 'G4', 'A4', //
      ]);
    });

    test('A minor pentatonic is A C D E G: the same notes as C major '
        'pentatonic', () {
      final a = scale('A3', ScaleType.minorPentatonic);
      expect(names(a.notes), ['A3', 'C4', 'D4', 'E4', 'G4']);
      final c = scale('C4', ScaleType.majorPentatonic);
      expect(a.notes.every(c.contains), isTrue);
    });

    test('E♭ major pentatonic is E♭ F G B♭ C', () {
      expect(names(scale('Eb4', ScaleType.majorPentatonic).notes), [
        'Eb4', 'F4', 'G4', 'Bb4', 'C5', //
      ]);
    });

    test('pentatonic steps are whole steps and minor thirds only', () {
      expect(stepNames(scale('C4', ScaleType.majorPentatonic).steps), [
        'M2', 'M2', 'm3', 'M2', 'm3', //
      ]);
    });
  });

  group('degrees', () {
    test('degree numbers continue into higher octaves', () {
      final c = scale('C4', ScaleType.major);
      expect(c.degree(1).toString(), 'C4');
      expect(c.degree(8).toString(), 'C5');
      expect(c.degree(9).toString(), 'D5');
      expect(() => c.degree(0), throwsRangeError);
    });

    test('degree names; the 7th is a leading tone or a subtonic', () {
      final major = scale('C4', ScaleType.major);
      expect(
        [for (var n = 1; n <= 7; n++) major.degreeName(n)],
        [
          'tonic',
          'supertonic',
          'mediant',
          'subdominant',
          'dominant',
          'submediant',
          'leading tone',
        ],
      );
      expect(scale('A3', ScaleType.naturalMinor).degreeName(7), 'subtonic');
      expect(
        scale('A3', ScaleType.harmonicMinor).degreeName(7),
        'leading tone',
      );
      final melodic = scale('A3', ScaleType.melodicMinor);
      expect(melodic.degreeName(7), 'leading tone');
      expect(melodic.descendingDegreeName(7), 'subtonic');
    });

    test('degree names are not given for modes or pentatonic scales', () {
      expect(scale('D4', ScaleType.dorian).degreeName(1), isNull);
      expect(scale('C4', ScaleType.majorPentatonic).degreeName(1), isNull);
    });

    test('membership is by spelling; containsPitchOf is by sound', () {
      final d = scale('D4', ScaleType.major);
      expect(d.degreeOf(Note.parse('F#2')), 3);
      expect(d.contains(Note.parse('Gb4')), isFalse);
      expect(d.containsPitchOf(Note.parse('Gb4')), isTrue);
      expect(d.contains(Note.parse('F4')), isFalse);
    });

    test('melodic minor contains both forms of the 6th and 7th', () {
      final a = scale('A3', ScaleType.melodicMinor);
      expect(a.degreeOf(Note.parse('G#4')), 7);
      expect(a.degreeOf(Note.parse('G4')), 7);
      expect(a.degreeOf(Note.parse('F4')), 6);
    });
  });

  group('names and identity', () {
    test('display names', () {
      expect(scale('F#4', ScaleType.harmonicMinor).name, 'F♯ harmonic minor');
      expect(scale('D4', ScaleType.dorian).name, 'D Dorian');
    });

    test('value equality', () {
      expect(scale('C4', ScaleType.major), scale('C4', ScaleType.major));
      expect(scale('C4', ScaleType.major), isNot(scale('C5', ScaleType.major)));
    });

    test('types are found by their permanent id', () {
      for (final type in ScaleType.values) {
        expect(ScaleType.byId(type.id), same(type));
      }
      expect(ScaleType.byId('nope'), isNull);
      expect(ScaleType.values.map((t) => t.id).toSet(), hasLength(14));
    });
  });

  group('spelling limits', () {
    test('B♯ harmonic minor and F♭ major fit in double accidentals', () {
      expect(names(scale('B#4', ScaleType.harmonicMinor).notes).last, 'A##5');
      expect(names(scale('Fb4', ScaleType.major).notes)[3], 'Bbb4');
    });

    test('D𝄪 major would need F triple sharp', () {
      expect(
        () => scale('D##4', ScaleType.major),
        throwsA(isA<SpellingOutOfRangeException>()),
      );
    });

    test('C𝄫 natural minor would need E triple flat', () {
      expect(
        () => scale('Cbb4', ScaleType.naturalMinor),
        throwsA(isA<SpellingOutOfRangeException>()),
      );
    });

    test('every key signature tonic (7♭ … 7♯) builds major and all minors', () {
      const majors = [
        'Cb', 'Gb', 'Db', 'Ab', 'Eb', 'Bb', 'F', //
        'C', 'G', 'D', 'A', 'E', 'B', 'F#', 'C#',
      ];
      const minors = [
        'Ab', 'Eb', 'Bb', 'F', 'C', 'G', 'D', //
        'A', 'E', 'B', 'F#', 'C#', 'G#', 'D#', 'A#',
      ];
      for (final t in majors) {
        expect(() => scale('${t}4', ScaleType.major), returnsNormally);
      }
      for (final t in minors) {
        for (final type in [
          ScaleType.naturalMinor,
          ScaleType.harmonicMinor,
          ScaleType.melodicMinor,
        ]) {
          expect(
            () => scale('${t}4', type),
            returnsNormally,
            reason: '$t $type',
          );
        }
      }
    });
  });

  group('properties for every tonic (𝄫 … 𝄪) and every type', () {
    for (final type in ScaleType.values) {
      for (final tonic in allTonics) {
        final Scale s;
        try {
          s = Scale(tonic, type);
        } on SpellingOutOfRangeException {
          continue;
        }
        test(s.name, () {
          // Each degree is exactly its interval above the tonic.
          for (var i = 0; i < type.length; i++) {
            expect(Interval.between(tonic, s.notes[i]), type.degrees[i]);
          }
          // Seven-note scales use every letter once.
          if (type.isHeptatonic) {
            expect(s.notes.map((n) => n.letter).toSet(), hasLength(7));
            expect(s.descending().map((n) => n.letter).toSet(), hasLength(7));
          }
          // Steps add up to an octave, both ways.
          expect(s.steps.fold(0, (sum, i) => sum + i.semitones), 12);
          expect(s.descendingSteps.fold(0, (sum, i) => sum + i.semitones), 12);
          // The line rises (and falls) strictly.
          final up = s.ascending(octaves: 2);
          for (var i = 0; i + 1 < up.length; i++) {
            expect(up[i].midi, lessThan(up[i + 1].midi));
          }
          expect(
            up.last,
            Note(tonic.letter, tonic.accidental, tonic.octave + 2),
          );
          expect(s.descending().first, up[type.length]);
          expect(s.descending().last, tonic);
        });
      }
    }
  });
}
