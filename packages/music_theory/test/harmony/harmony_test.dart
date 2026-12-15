// Hand tests for keys, Roman numerals, harmonic function and cadences: the
// cases music21 cannot check (see tools/theory_oracle) and the conventions in
// docs/theory-conventions.md → Harmony. Sources: Kostka, Payne & Almén,
// Tonal Harmony (ch. 4–5, 15–16); Open Music Theory, "Harmonic functions"
// and "Cadences".
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

MusicalKey key(String text) => MusicalKey.parse(text);
RomanNumeral rn(String text) => RomanNumeral.parse(text);
String symbolIn(String numeral, String inKey) =>
    rn(numeral).chordIn(key(inKey)).symbol;
Chord chordOf(String notes) =>
    Chord.identify(notes.split(' ').map(Note.parse)).single;
List<String> readings(String notes, String inKey) => [
  for (final r in RomanNumeral.identify(chordOf(notes), key(inKey))) r.symbol,
];

void main() {
  group('MusicalKey', () {
    test('parses names; tonic gets the octave', () {
      expect(key('C major'), MusicalKey(Note.parse('C4'), KeyMode.major));
      expect(key('f# minor').name, 'F♯ minor');
      expect(MusicalKey.parse('Bb major', octave: 3).tonic, Note.parse('Bb3'));
      expect(() => key('C dorian'), throwsArgumentError);
      expect(() => key('C'), throwsArgumentError);
    });

    test('signature in standard order', () {
      String sig(String k) =>
          key(k).signature.map((n) => n.displayName).join(' ');
      expect(sig('C major'), '');
      expect(sig('E major'), 'F♯ C♯ G♯ D♯');
      expect(sig('Ab major'), 'B♭ E♭ A♭ D♭');
      expect(sig('C minor'), 'B♭ E♭ A♭');
      expect(sig('C# major'), 'F♯ C♯ G♯ D♯ A♯ E♯ B♯');
      expect(key('G# major').signatureCount, 8); // F𝄪 counts twice
    });

    test('relative and parallel keys', () {
      expect(
        key('C major').relative,
        MusicalKey(Note.parse('A3'), KeyMode.minor),
      );
      expect(key('E minor').relative.name, 'G major');
      expect(key('C major').parallel.name, 'C minor');
    });

    test('triads as taught: major and minor keys', () {
      String row(String k) => [
        for (final n in key(k).triads) '${n.symbol}=${key(k).chord(n).symbol}',
      ].join(' ');
      expect(row('C major'), 'I=C ii=Dm iii=Em IV=F V=G vi=Am vii°=B°');
      expect(row('G major'), 'I=G ii=Am iii=Bm IV=C V=D vi=Em vii°=F♯°');
      // Minor: V and vii° from the harmonic minor (G♯ leading tone).
      expect(row('A minor'), 'i=Am ii°=B° III=C iv=Dm V=E VI=F vii°=G♯°');
    });

    test('seventh chords as taught', () {
      String row(String k) =>
          [for (final n in key(k).sevenths) key(k).chord(n).symbol].join(' ');
      expect(row('C major'), 'Cmaj7 Dm7 Em7 Fmaj7 G7 Am7 Bø7');
      expect(row('A minor'), 'Am7 Bø7 Cmaj7 Dm7 E7 Fmaj7 G♯°7');
    });

    test('the quality pattern is the same in every major key', () {
      for (final tonic in [
        'C',
        'Db',
        'D',
        'Eb',
        'E',
        'F',
        'F#',
        'Gb',
        'G',
        'Ab',
        'A',
        'Bb',
        'B',
        'Cb',
        'C#',
      ]) {
        final k = key('$tonic major');
        expect(
          [for (final n in k.triads) k.chord(n).type],
          [
            ChordType.major,
            ChordType.minor,
            ChordType.minor,
            ChordType.major,
            ChordType.major,
            ChordType.minor,
            ChordType.diminished,
          ],
          reason: k.name,
        );
      }
    });

    test('diatonic chords in minor come from all three scale forms', () {
      expect(
        [for (final n in key('A minor').diatonicNumerals) n.symbol],
        [
          'i', 'i7', 'ii°', 'ii', 'iiø7', 'ii7', 'III', 'III+', 'IIIM7', //
          'iv', 'IV', 'iv7', 'IV7', 'v', 'V', 'v7', 'V7', 'VI', 'vi°', //
          'VIM7', 'viø7', 'VII', 'vii°', 'VII7', 'vii°7', 'viiø7',
        ],
      );
      expect(key('C major').diatonicNumerals, hasLength(14));
    });

    test('secondary targets: major or minor triads other than I', () {
      String t(String k) =>
          key(k).secondaryTargets.map((n) => n.symbol).join(' ');
      expect(t('C major'), 'ii iii IV V vi');
      expect(t('A minor'), 'III iv V VI VII');
    });
  });

  group('RomanNumeral notation', () {
    test('case shows the 3rd; marks for °, ø, +, M', () {
      expect(rn('V').type, ChordType.major);
      expect(rn('ii').type, ChordType.minor);
      expect(rn('vii°').type, ChordType.diminished);
      expect(rn('viio').type, ChordType.diminished); // ASCII o
      expect(rn('III+').type, ChordType.augmented);
      expect(rn('V7').type, ChordType.dominantSeventh);
      expect(rn('IM7').type, ChordType.majorSeventh);
      expect(rn('ii7').type, ChordType.minorSeventh);
      expect(rn('viiø7').type, ChordType.halfDiminishedSeventh);
      expect(rn('vii°7').type, ChordType.diminishedSeventh);
    });

    test('figured-bass inversions', () {
      expect(
        [
          for (final f in ['V', 'V6', 'V64']) rn(f).inversion,
        ],
        [0, 1, 2],
      );
      expect(
        [
          for (final f in ['V7', 'V65', 'V43', 'V42']) rn(f).inversion,
        ],
        [0, 1, 2, 3],
      );
      expect(rn('V2'), rn('V42'));
      expect(rn('V2').symbol, 'V42');
      expect(rn('viio65').symbol, 'vii°65');
      expect(
        RomanNumeral(5, ChordType.dominantSeventh, inversion: 2).symbol,
        'V43',
      );
    });

    test('applied chords', () {
      final n = rn('V7/V');
      expect(n.isApplied, isTrue);
      expect(n.target, rn('V'));
      expect(n.symbol, 'V7/V');
      expect(rn('vii°65/ii').symbol, 'vii°65/ii');
    });

    test('rejects what is not a supported numeral', () {
      for (final bad in [
        'X', 'IIV', 'iM7', 'I°', 'V+7', 'viiø', 'IM', 'V/I', 'V/vii°', //
        'ii/V', 'V/V/V', 'V/V6', 'viiø7/ii', 'bVII', '',
      ]) {
        expect(
          () => rn(bad),
          throwsA(isA<InvalidNotationException>()),
          reason: bad,
        );
      }
      expect(() => RomanNumeral(8, ChordType.major), throwsRangeError);
      expect(() => RomanNumeral(1, ChordType.sus4), throwsArgumentError);
      expect(
        () => RomanNumeral(1, ChordType.major, inversion: 3),
        throwsRangeError,
      );
    });
  });

  group('RomanNumeral in a key', () {
    test('minor keys: lower case raises degrees 6 and 7 (music21 agrees)', () {
      expect(symbolIn('VII', 'A minor'), 'G');
      expect(symbolIn('vii°', 'A minor'), 'G♯°');
      expect(symbolIn('VI', 'A minor'), 'F');
      expect(symbolIn('vi°', 'A minor'), 'F♯°');
      expect(symbolIn('vii°7', 'G# minor'), 'F𝄪°7');
    });

    test('roots lie from the tonic up; inversions keep the spelling', () {
      final c = rn('V65').chordIn(key('C major'));
      expect(c.root, Note.parse('G4'));
      expect(c.notes.map((n) => '$n'), ['B4', 'D5', 'F5', 'G5']);
      expect(c.symbol, 'G7/B');
      expect(rn('V7/V').chordIn(key('C major')).root, Note.parse('D4'));
      expect(rn('V/vi').chordIn(key('C major')).root, Note.parse('E4'));
    });

    test('applied chords: V and vii° of the target', () {
      expect(symbolIn('V7/V', 'C major'), 'D7');
      expect(symbolIn('V/ii', 'C major'), 'A');
      expect(symbolIn('V7/IV', 'C major'), 'C7');
      expect(symbolIn('vii°7/V', 'C major'), 'F♯°7');
      expect(symbolIn('viiø7/V', 'C major'), 'F♯ø7');
      expect(symbolIn('vii°/vi', 'C major'), 'G♯°');
      expect(symbolIn('V/III', 'A minor'), 'G');
      expect(symbolIn('V7/iv', 'C minor'), 'C7');
      expect(symbolIn('V/vi', 'F# major'), 'A♯');
    });
  });

  group('RomanNumeral.identify', () {
    test('diatonic triads and their inversions', () {
      expect(readings('C4 E4 G4', 'C major'), ['I']);
      expect(readings('E4 G4 C5', 'C major'), ['I6']);
      expect(readings('D4 G4 B4', 'C major'), ['V64']);
      expect(readings('F#4 A4 C5', 'G major'), ['vii°']);
    });

    test('minor: VII and VI without flats (music21 writes bVII, bVI)', () {
      expect(readings('G3 B3 D4', 'A minor'), ['VII']);
      expect(readings('F3 A3 C4', 'A minor'), ['VI']);
      // vii°6 in minor (music21 writes vii°#63).
      expect(readings('B3 D4 G#4', 'A minor'), ['vii°6']);
    });

    test('seventh chords in every inversion', () {
      expect(readings('G3 B3 D4 F4', 'C major'), ['V7']);
      expect(readings('B3 D4 F4 G4', 'C major'), ['V65']);
      expect(readings('D4 F4 G4 B4', 'C major'), ['V43']);
      expect(readings('F3 G3 B3 D4', 'C major'), ['V42']);
      expect(readings('B3 D4 F4 A4', 'C major'), ['viiø7']);
      expect(readings('G#3 B3 D4 F4', 'A minor'), ['vii°7']);
      expect(readings('D4 F4 A4 C5', 'C major'), ['ii7']);
    });

    test('applied chords when the chord is not in the key', () {
      expect(readings('D4 F#4 A4', 'C major'), ['V/V']);
      expect(readings('D4 F#4 A4 C5', 'C major'), ['V7/V']);
      expect(readings('F#4 A4 C5 Eb5', 'C major'), ['vii°7/V']);
      expect(readings('F#4 A4 C5 E5', 'C major'), ['viiø7/V']);
      expect(readings('C4 E4 G4 Bb4', 'C major'), ['V7/IV']);
      expect(readings('A3 C#4 E4', 'C major'), ['V/ii']);
      expect(readings('E3 G#3 B3', 'C major'), ['V/vi']);
      expect(readings('G#3 B3 D4', 'C major'), ['vii°/vi']);
    });

    test('the diatonic reading wins: C E G in C is I, not V/IV', () {
      expect(readings('C4 E4 G4', 'C major'), ['I']);
      expect(readings('G3 B3 D4', 'A minor'), ['VII']); // also V/III
    });

    test('spelling matters, and other chords get no numeral', () {
      // A♭ C E♭ is borrowed from C minor: not covered yet.
      expect(readings('Ab3 C4 Eb4', 'C major'), isEmpty);
      // vii°7 in major is borrowed from minor.
      expect(readings('B3 D4 F4 Ab4', 'C major'), isEmpty);
      // G♭ major is not V of anything in C major (F♯ major would be V/vii°).
      expect(readings('Gb3 Bb3 Db4', 'C major'), isEmpty);
      // viiø7 only tonicizes major triads.
      expect(readings('C#4 E4 G4 B4', 'C major'), isEmpty);
    });
  });

  group('HarmonicFunction', () {
    HarmonicFunction? f(String n) => HarmonicFunction.of(rn(n));

    test('tonic, predominant, dominant (tendencies)', () {
      for (final n in ['I', 'i', 'I6', 'vi', 'VI', 'iii', 'III']) {
        expect(f(n), HarmonicFunction.tonic, reason: n);
      }
      for (final n in ['ii', 'ii6', 'ii°', 'iiø7', 'IV', 'iv', 'ii7']) {
        expect(f(n), HarmonicFunction.predominant, reason: n);
      }
      for (final n in ['V', 'V7', 'V65', 'vii°', 'vii°7', 'viiø7']) {
        expect(f(n), HarmonicFunction.dominant, reason: n);
      }
    });

    test('no single function: minor v, subtonic VII, applied chords', () {
      expect(f('v'), isNull);
      expect(f('VII'), isNull);
      expect(f('V7/V'), isNull);
    });
  });

  group('Cadence', () {
    Cadence? c(String numerals) =>
        Cadence.of(numerals.split(' ').map(RomanNumeral.parse).toList());

    test('authentic: V(7) or vii° to I', () {
      expect(c('I IV V I'), Cadence.authentic);
      expect(c('ii7 V7 I'), Cadence.authentic);
      expect(c('iv V i'), Cadence.authentic);
      expect(c('IV vii°6 I'), Cadence.authentic);
    });

    test('half: ends on V', () {
      expect(c('I vi ii V'), Cadence.half);
      expect(c('I IV V'), Cadence.half);
      expect(c('i iv6 V'), Cadence.half); // Phrygian half cadence
      expect(c('V'), Cadence.half);
    });

    test('plagal and deceptive', () {
      expect(c('I V I IV I'), Cadence.plagal);
      expect(c('i iv i'), Cadence.plagal);
      expect(c('I IV V vi'), Cadence.deceptive);
      expect(c('i iv V VI'), Cadence.deceptive);
    });

    test('not a cadence', () {
      expect(c('V I6'), isNull); // tonic not in root position
      expect(c('V6 I'), isNull); // dominant not in root position
      expect(c('I IV'), isNull);
      expect(c('V7/V V7/IV'), isNull);
      expect(c('V7/IV IV'), isNull);
      expect(c('I V7'), isNull); // V7 at the end: not treated as a half cadence
      expect(c('I'), isNull);
      expect(Cadence.of(const []), isNull);
    });
  });

  group('Progression', () {
    test('parses with spaces, commas or dashes', () {
      final k = key('G major');
      final p = Progression.parse(k, 'I–vi–IV–V');
      expect(p.symbol, 'I–vi–IV–V');
      expect(p.chordSymbols, 'G–Em–C–D');
      expect(p.cadence, Cadence.half);
      expect(Progression.parse(k, 'I, vi, IV, V'), p);
      expect(Progression.parse(k, 'I-vi-IV-V'), p);
      expect(Progression.parse(k, 'I vi IV V'), p);
    });

    test('applied chords in a progression', () {
      final p = Progression.parse(key('C major'), 'I V7/V V7 I');
      expect(p.chordSymbols, 'C–D7–G7–C');
      expect(p.cadence, Cadence.authentic);
      expect(p.toString(), 'I–V7/V–V7–I in C major');
    });
  });
}
