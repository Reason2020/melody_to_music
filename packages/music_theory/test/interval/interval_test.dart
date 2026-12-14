import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Interval between(String a, String b) =>
    Interval.between(Note.parse(a), Note.parse(b));

void main() {
  group('spelling decides the interval, not just the sound', () {
    test(
      'C–E is a major third, C–F♭ is a diminished fourth (both 4 semitones)',
      () {
        expect(between('C4', 'E4').fullName, 'major third');
        expect(between('C4', 'Fb4').fullName, 'diminished fourth');
        expect(between('C4', 'Fb4').semitones, 4);
      },
    );

    test('C–F♯ is an augmented fourth, C–G♭ a diminished fifth (tritone)', () {
      expect(between('C4', 'F#4').name, 'A4');
      expect(between('C4', 'Gb4').name, 'd5');
      expect(between('C4', 'F#4').semitones, between('C4', 'Gb4').semitones);
    });

    test('C–C♯ is an augmented unison (chromatic semitone); C–D♭ a minor second (diatonic semitone)', () {
      expect(between('C4', 'C#4').name, 'A1');
      expect(between('C4', 'Db4').name, 'm2');
    });
  });

  group('convention: unisons are measured from the lower-sounding note', () {
    test('C4 and C♭4 form an augmented unison in either order', () {
      expect(between('C4', 'Cb4').name, 'A1');
      expect(between('Cb4', 'C4').name, 'A1');
    });

    test('B♯3 to C4 is a diminished second of 0 semitones', () {
      expect(between('B#3', 'C4').name, 'd2');
      expect(between('B#3', 'C4').semitones, 0);
    });
  });

  group('beyond what music21 can name', () {
    test('C𝄫 up to G𝄪 is a 4× augmented fifth', () {
      final i = between('Cbb4', 'G##4');
      expect(i.semitones, 11);
      expect(i.quality, IntervalQuality.augmented(4));
      expect(i.name, 'AAAA5');
    });

    test(
      'B𝄪 up to F𝄫 is a 5× diminished fifth (music21 mislabels it AAAA5)',
      () {
        final i = between('B##4', 'Fbb5');
        expect(i.semitones, 2);
        expect(i.quality, IntervalQuality.diminished(5));
      },
    );
  });

  group('construction and parsing', () {
    test('rejects impossible qualities', () {
      for (final bad in ['M5', 'm4', 'P3', 'M1', 'm8', 'P2', 'P0']) {
        expect(
          () => Interval.parse(bad),
          throwsA(isA<InvalidIntervalException>()),
          reason: bad,
        );
      }
    });

    test('rejects malformed text', () {
      for (final bad in ['', '5', 'X3', 'p5', 'M', 'Ad4']) {
        expect(
          () => Interval.parse(bad),
          throwsA(isA<InvalidNotationException>()),
          reason: bad,
        );
      }
    });

    test('named constants match their semitone sizes', () {
      expect(
        [
          Interval.perfectUnison,
          Interval.minorSecond,
          Interval.majorSecond,
          Interval.minorThird,
          Interval.majorThird,
          Interval.perfectFourth,
          Interval.perfectFifth,
          Interval.minorSixth,
          Interval.majorSixth,
          Interval.minorSeventh,
          Interval.majorSeventh,
          Interval.perfectOctave,
        ].map((i) => i.semitones),
        [0, 1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12],
      );
    });
  });

  group('compound intervals', () {
    test('a ninth is an octave plus a second', () {
      final ninth = Interval.parse('M9');
      expect(ninth.isCompound, isTrue);
      expect(ninth.semitones, 14);
      expect(ninth.semiSimple.name, 'M2');
      expect(ninth.octaves, 1);
      expect(ninth.fullName, 'major ninth');
    });

    test('the octave itself is not compound', () {
      expect(Interval.perfectOctave.isCompound, isFalse);
      expect(Interval.parse('P15').fullName, 'perfect double octave');
      expect(Interval.parse('M23').fullName, 'major 23rd');
    });
  });

  group('inversion', () {
    test('numbers add to nine; qualities flip', () {
      expect(Interval.majorThird.inversion, Interval.minorSixth);
      expect(Interval.perfectFourth.inversion, Interval.perfectFifth);
      expect(Interval.parse('A4').inversion, Interval.parse('d5'));
      expect(Interval.majorSeventh.inversion, Interval.minorSecond);
    });

    test('inverting twice returns the original simple interval', () {
      for (final name in ['P1', 'm2', 'M3', 'A4', 'd5', 'm6', 'M7', 'P8']) {
        final i = Interval.parse(name);
        expect(i.inversion.inversion, i, reason: name);
      }
    });
  });

  group('transposition spells by letter', () {
    test('a major third above E is G♯, not A♭', () {
      expect(Note.parse('E4').transpose(Interval.majorThird).toString(), 'G#4');
    });

    test('crosses octave boundaries correctly', () {
      expect(Note.parse('B3').transpose(Interval.minorSecond).toString(), 'C4');
      expect(
        Note.parse('C4')
            .transpose(Interval.minorSecond, descending: true)
            .toString(),
        'B3',
      );
    });

    test('reports results needing a triple accidental', () {
      expect(
        () => Note.parse('G##4').transpose(Interval.parse('A2')),
        throwsA(isA<SpellingOutOfRangeException>()),
      );
    });

    test('transposing and measuring agree', () {
      final start = Note.parse('Eb4');
      for (final name in ['m2', 'M3', 'A4', 'd5', 'P5', 'M6', 'm7', 'M10']) {
        final i = Interval.parse(name);
        expect(Interval.between(start, start.transpose(i)), i, reason: name);
      }
    });
  });
}
