# M8 — Chords in a key and progressions

**Status:** Done in code; awaiting a check on iPhone (2026-12-15).

## Scope decisions (2026-12-15)
- Engine: keys, diatonic triads and seventh chords, Roman numerals with
  figured-bass inversions, minor keys from all three scale forms, applied
  (secondary) dominants and leading-tone chords, harmonic function, cadences.
- Lesson 6 teaches the triads of a major key, Roman numerals, function (as
  tendencies), common progressions and the four cadences; minor keys are
  previewed. Applied chords are in the engine and the Playground only.
- Playground: a progression builder (key + mode, tap numerals, presets, tempo,
  highlighted playback).
- Conventions are in `docs/theory-conventions.md` → Harmony.

## What was added
- **Engine** (`music_theory`, `src/harmony/`): `MusicalKey` (tonic + mode;
  scale forms, signature, relative/parallel keys, triads and sevenths as
  taught, every diatonic chord of every minor form, tonicizable targets),
  `RomanNumeral` (Kostka/Payne notation with °, ø, +, M; figures 6 64 7 65 43
  42; applied V/x, V7/x, vii°/x, vii°7/x, viiø7/x; parsing; spelling in a key;
  `identify` from a chord, diatonic reading first), `HarmonicFunction`
  (tendency model), `Cadence` (authentic, half, plagal, deceptive) and
  `Progression`.
- **Lesson 6, "Chords in a key"**: triads on every degree of C major;
  numerals and the major-minor-minor-major-major-minor-diminished pattern (also
  in G major); the same progression in two keys; tonic, predominant and
  dominant as tendencies (leading tone); common progressions (I–IV–V–I,
  I–vi–IV–V, I–V–vi–IV, ii7–V7–I); V7; the four cadences and perfect vs
  imperfect; a preview of A minor (harmonic-minor V and vii°, i–iv–V–i).
  Practice: name the numeral, build a chord from a numeral, name the function,
  hear the cadence; quiz. Apply: a melody over I–vi–IV–V–I, played back with
  the chords.
- **Playground → Progressions**: tap a key for the tonic, Major/Minor, ♯/♭
  names, triads or 7ths; tap the key's chords or applied chords to add them
  (up to 8), or load a preset; play at a tempo (♩ = 40–200, two beats per
  chord) with the sounding chord highlighted in the strip and on the keyboard;
  tap a chord to hear and see it. Shows numerals, symbols, functions and the
  cadence.

## Design
- New blocks `DiatonicChordsBlock` and `ProgressionDemoBlock`, with
  `KeyRef`/`ProgressionRef` (numerals written as text, parsed by the engine).
- `ExerciseQuestion.chordSequence`: questions can play a phrase of chords
  (cadence ear training). `CompositionBlock.backing` plays chords under the
  learner's melody (an octave lower, one per note).
- `voiceProgression` (curriculum, not the engine: it is a stylistic habit,
  ADR 0002) voices chords keyboard style: bass C3–B3, close right hand from
  C4–B4, least movement from chord to chord, spelling kept.
- `ProgressionPlayer` (app) schedules all chords on the audio clock in one
  batch; a timer only moves the highlight.
- Explanations are generated (`explainNumeral`, `explainFunction`,
  `explainCadence`), never written by hand.
- New melody rule `FitsProgression` (one chord tone per chord).

## Acceptance criteria
| # | Criterion | Verified by |
|---|---|---|
| 1 | Key signatures and relative keys agree with music21 for 21 tonics × 2 modes | `oracle_test` (`keys.json`, 42 cases) |
| 2 | Every diatonic numeral (all minor forms) in every inversion and every applied chord spells as in music21 in 42 keys; unspellable ones rejected; reading the chord back gives the numeral (or the diatonic one when they coincide) | `oracle_test` (`roman_numerals.json`, 4746 cases) |
| 3 | Naming triads in a key agrees with music21 wherever it writes no accidental | `oracle_test` (`roman_identification.json`, 987 cases) |
| 4 | Notation, parse errors, minor 6th/7th rule, VII/VI without flats, seventh-chord figures, applied-chord identification, function, cadences, progressions | `harmony_test` |
| 5 | Every claim in lesson 6 checked against the engine | `lesson6_content_test` |
| 6 | Every generated question (50 seeds) fits its keyboard, has exactly one right answer, and every chord it plays fits; demos, voicings and backings fit and match | `curriculum_test` |
| 7 | Voicing, explanations, questions and `FitsProgression` | `progression_exercises_test` |
| 8 | Chord sequences and backed compositions are scheduled correctly | `learn_cubits_test` |
| 9 | Lesson 6 can be completed through the UI; progress saved | `all_lessons_flow_test` |
| 10 | Diatonic and progression demos show engine-computed numerals, symbols, functions, cadence; playback steps the highlight | `progression_block_views_test` |
| 11 | Builder: add/remove/clear, 8-chord limit, transposing by tonic, modes and presets, palettes, every preset spellable from every key, tempo and playback, fits a landscape phone | `progression_explorer_test` |

## Notes
- music21 writes ♭VII/♭VI in minor and puts accidentals in some figures;
  those identifications are hand-tested (ADR 0006).
- vii°7 in a major key, ♭VI and other borrowed chords get no numeral yet.
- Applied chords that coincide with chords of the key (V/IV = I, V/III = VII
  in minor) are named by their diatonic numeral.
- The cadential 6/4 (I64 before V) is treated as I64 (tonic) for now.
- Tempo and chord lengths use `Duration`, not the integer-tick time model of
  ADR 0002; that arrives with rhythm.

## Not in M8 (later)
- A lesson on minor keys; a lesson on seventh chords and applied chords.
- Mode mixture, Neapolitan and augmented sixth chords.
- Voice-leading rules (parallel 5ths, doubling) and four-part writing.
- Saving progressions (drift, ADR 0008).
