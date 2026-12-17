# Music theory reference — Melody to Music

What theory the app models, where it lives in code, and what is still
planned. This is a **map**, not a textbook:

- The *choices* between conflicting sources (octave numbering, unison
  direction, Roman-numeral style, …) are defined once in
  [`docs/theory-conventions.md`](docs/theory-conventions.md). If this file and
  that one ever disagree, the conventions file wins; fix this one.
- Sources: Open Music Theory; Kostka, Payne & Almén, *Tonal Harmony*; Aldwell,
  Schachter & Cadwallader, *Harmony and Voice Leading*; music21 as test oracle
  (ADR 0006).

Status: **Built** (engine type exists and is tested) · **Taught** (a lesson
covers it) · **Planned** (named in an ADR or the conventions file; no code).

## Notes and pitch — Built, Taught (lessons 1–2)
| Concept | Engine | Notes |
|---|---|---|
| Letters A–G | `NoteLetter` | Seven letters; the musical alphabet repeats. |
| Accidentals 𝄫 ♭ ♮ ♯ 𝄪 | `Accidental` | Triple accidentals are rejected (`SpellingOutOfRangeException`). |
| Spelled note | `Note(letter, accidental, octave)` | The core value (ADR 0002). Parse with `Note.parse('Bb4')`. |
| Octave numbers | `Note.octave` | Scientific pitch notation: middle C = C4. The octave belongs to the letter: B♯3 sounds as C4. |
| Pitch class | `PitchClass` | 0–11, derived from MIDI. Used only where spelling is unknown (keys pressed). |
| Frequency | `Note.frequency()` | 12-TET, A4 = 440 Hz by default. |
| Enharmonics | `Note.isEnharmonicWith`, `enharmonicSpellings` | Same sound, **different notes**: C♯ ≠ D♭ for naming intervals, scales, chords. |

## MIDI representation — Built
- `Note.midi`: C4 = 60, A4 = 69; `isInMidiRange` checks 0–127 (extreme
  spellings can fall outside).
- MIDI is **derived** from the spelled note, never the reverse, except
  `Note.fromMidi(midi, prefer: …)` for unspelled input (a tapped key). That
  is a documented display convenience.
- `audio_engine` takes MIDI numbers only. Spelling is the theory engine's job.
- Playback in the app still uses fixed `Duration`s (`ScheduledNote`); it
  moves to the engine's ticks and `Tempo` during M10.
- **Planned, undesigned:** reading or writing MIDI files.

## Rhythm and meter — Built, Taught (lesson 11, 2/4 3/4 4/4)
Conventions: `docs/theory-conventions.md` → Rhythm and meter.
| Concept | Engine | Notes |
|---|---|---|
| Ticks | `ticksPerQuarter` = 480 | Integer musical time (ADR 0002); never fractional beats. |
| Note values, dots, rests | `NoteValue`, `RhythmicValue` (`dotted`), `TimedRest` | American names (`americanName`); British in `britishName`. Single dots only. |
| Time signatures | `TimeSignature` (`parse('3/4')`, `ticksPerBar`, `beatCount`, `beatValue`, `isCompound`, `positionOf`) | Compound when the top is a multiple of 3 above 3. 3/8 is simple triple (music21 differs). |
| Tempo | `Tempo(bpm, beat:)`, `Tempo.forMeter` | BPM counts the stated beat (♩. = 60 in 6/8). Whole microseconds, from absolute positions. |
| Melody in time | `TimedSequence` of `TimedNote` / `TimedRest`; `layoutIn(meter)` → `BarLayout` (`fillOf`, `barlineCrossings`) | A note crossing a barline is reported, not split. |
- **Planned:** ties, triplets and other tuplets, 32nd notes, uneven grouping
  (5/8 as 2 + 3). Strong and weak beats are a tendency, taught in lessons,
  not modelled.

## Intervals — Built, Taught (lesson 3)
| Concept | Engine |
|---|---|
| Number (count letters inclusively) + quality (P, M, m, A, d, multiples) | `Interval`, `IntervalQuality`; `Interval.parse('M3')` |
| Size | `Interval.semitones` |
| Between two notes | `Interval.between(a, b)`; unisons measured from the lower-sounding note (conventions) |
| Transposition (letter first, then accidental) | `Note.transpose(interval)` |
| Compound, simple, inversion | `isCompound`, `simple`, `semiSimple`, `inversion` |
| Tritone | A4 or d5 by spelling (C–F♯ vs C–G♭) |

## Scales — Built, Taught (lessons 4, 8, 10)
- `ScaleType` (14): major; natural, harmonic, classical melodic and jazz
  melodic minor; seven modes (Ionian … Locrian); major and minor pentatonic.
- `Scale(tonic, type)`: spelled by interval from the tonic, so seven-note
  scales use every letter once. Ascending/descending forms, `steps`
  (W/H pattern), `degree`, `degreeOf`, `degreeName`, `contains` (by spelling),
  `containsPitchOf` (by sound).
- **Not modelled:** blues scale (spelling of the added note differs between
  sources), other exotic scales.

## Chords and inversions — Built, Taught (lessons 5, 9)
- `ChordType`: major, minor, diminished, augmented; sus2, sus4; major,
  dominant, minor, half-diminished, diminished and minor-major sevenths.
- `Chord(root, type, inversion:)`: tones spelled by interval from the root;
  close position from the bass; lead-sheet `symbol` (C, Cm, C°, C+, Cmaj7, C7,
  Cm7, Cø7, C°7, Cm(maj7)); slash chords for inversions (C/E).
- Inversion is decided by the **bass note only** (1st = 3rd, 2nd = 5th,
  3rd = 7th in the bass).
- `Chord.identify(notes)` names chords by spelling (C E G♯ = C+, C E A♭ =
  A♭+/C); `soundsLike` checks keyboard input by pitch class.
- **Not modelled:** 6th chords, extended chords (9, 11, 13), added-note chords,
  power chords.

## Keys and key signatures — Built, Taught (lessons 6–8)
- `MusicalKey(tonic, KeyMode.major | minor)`: `scale`, `scaleForms`,
  `signature`, `signatureCount`, `relative` (minor tonic a minor 3rd below),
  `parallel`.
- Signatures from 7♭ to 7♯; a minor key's signature is natural minor's.
- **Built (M11, not yet in the app):** `MusicalKey.spellMidi(midi)` names a
  MIDI note (e.g. a sung pitch) in a key: notes of the key (minor: natural +
  raised 6th and 7th) take the key's spelling; other notes the fewest
  accidentals, sharps or flats by the signature. Conventions → "Naming a MIDI
  note in a key".
- Circle of fifths: taught in lesson 7 (curriculum), not an engine type.

## Diatonic harmony and Roman numerals — Built, Taught (lessons 6, 8, 9)
- `MusicalKey.triads`, `sevenths`, `diatonicNumerals`; `chord(numeral)`.
- `RomanNumeral`: Kostka/Payne notation. Case shows the 3rd; °, ø, +, M marks;
  figures 6, 64, 7, 65, 43, 42; `RomanNumeral.parse('V7/V')`, `chordIn(key)`,
  `identify` (diatonic reading first).
- Minor keys draw on all three minor forms (V and vii° use the leading tone).
- Applied (secondary) V, V7, vii°, vii°7, viiø7 of diatonic targets
  (`secondaryTargets`).
- **Planned (conventions → "To be decided"):** mode mixture/borrowed chords,
  Neapolitan, augmented sixths, cadential 6/4 as dominant function.

## Harmonic function and cadences — Built, Taught (lessons 6, 8)
- `HarmonicFunction` is a **tendency model**: tonic (I, vi, iii), predominant
  (ii, IV), dominant (V, vii°). Lessons present T → PD → D → T as a common
  path, not a rule.
- `Cadence.of(numerals)`: authentic, half, plagal, deceptive (from the last
  two chords). Perfect vs imperfect authentic needs the melody, so the engine
  does not decide it.

## Chord progressions — Built (engine, Playground), Taught (lessons 6, 8, 9)
- `Progression` (key + numerals + `cadence`). Saved in drift as text
  (ADR 0009).
- Voicing for playback is a **stylistic** helper in `curriculum`
  (`voiceProgression`: bass C3–B3, close position C4–B4, least motion), not
  engine theory.

## Melody construction — partly Built (curriculum), mostly Planned
- **Built:** composition challenges in lessons check a melody against
  constraint rules (`packages/curriculum/lib/src/exercises/melody_rule.dart`:
  length, white keys only, starts/ends on a letter, steps only, includes a
  leap, stays in a scale or chord, uses every chord tone, fits a progression).
  These are exercise constraints, not theory claims.
- Stylistic tendencies (stepwise motion is common; a leap is often followed by
  a step back) are taught as **habits of many styles, never as rules**.
- **Built (M10):** compositions can carry a rhythm (`RhythmSpec`) checked by
  `RhythmRule`s: fills N bars, ends on a long note, uses a value, includes a
  rest; a note crossing a barline is always reported (no ties yet).
- **Planned, undesigned:** phrases, motifs, harmonisation suggestions. Per ADR 0002, any suggestion heuristics go in a
  module kept separate from rule-based theory.

## Classifying a claim (for lessons and code)
| Kind | Example | How to present |
|---|---|---|
| **Fact of the system** | C–E is a major 3rd; F major has B♭ | State it; test it against the engine |
| **Convention** (sources differ) | Middle C = C4; Kostka/Payne numerals | State our choice and mention the alternative (conventions file) |
| **Stylistic tendency** | V → I is strong; leaps resolve by step | "Often", "in many styles"; never "must" |
