# music_theory

Pure Dart music theory engine for Melody to Music. No Flutter, no runtime
dependencies.

```dart
final e = Note.parse('E4');
e.transpose(Interval.majorThird);                 // G#4 — never Ab4
Interval.between(Note.parse('C4'), Note.parse('F#4')).fullName; // augmented fourth
Note.parse('C#4').isEnharmonicWith(Note.parse('Db4'));          // true
Scale(Note.parse('G#4'), ScaleType.harmonicMinor).degree(7);    // F##5 — never G5
Chord(Note.parse('B3'), ChordType.diminishedSeventh).tones;    // B3 D4 F4 Ab4
Chord.identify([for (final n in ['E4', 'G4', 'C5']) Note.parse(n)]); // [C/E]
```

Currently implemented: spelled notes, accidentals, pitch classes, MIDI and
frequency conversion, enharmonics, intervals (naming, inversion, compound,
transposition), scales (major, minor forms, modes, pentatonic), chords
(triads, sus, seventh chords; inversions, symbols, identification). Keys,
harmony and timing follow in later milestones.

Tests: `fvm dart test` — includes golden fixtures from music21
(see `tools/theory_oracle`).
