# M7 — Chords

**Status:** Done in code; awaiting a check on iPhone (2026-12-14).

## Scope decisions (2026-12-14)
- Engine and explorer: triads, sus2/sus4 and six seventh chords. Lesson 5
  teaches the four triads and inversions; seventh chords get a later lesson.
- Lead-sheet symbols everywhere (C, Cm, C°, C+, Cmaj7, C7, Cm7, Cø7, C°7,
  C/E). Conventions are in `docs/theory-conventions.md` → Chords.
- Chords in a key (diatonic triads) wait for M8, together with Roman numerals.

## What was added
- **Engine** (`music_theory`): `ChordType` (major, minor, diminished,
  augmented; sus2, sus4; major, dominant, minor, half-diminished, diminished
  and minor-major sevenths) and `Chord` (tones spelled from the root,
  inversions in close position, bass, lead-sheet symbol with slash for
  inversions, tone names, `identify` from spelled notes, `soundsLike` for
  keyboard input).
- **Lesson 5, "Chords: triads"**: triads as stacked thirds; the four qualities
  (M3+m3, m3+M3, m3+m3, M3+M3); spelling by skipping letters (E major has G♯,
  not A♭); which triads the white keys give; chord symbols and common
  alternatives; root position and inversions, slash chords; a preview of
  seventh chords (G vs G7). Practice: spell a chord tone (enharmonic options),
  build a triad on the keyboard, name the quality, name the inversion, major or
  minor by ear; quiz. Apply: compose a melody from the notes of F major.
- **Playground → Chords**: tap a key for the root, pick any of the 12 types
  and an inversion; Play (together) or Broken. Shows the symbol, spelled notes,
  name and inversion, and the stacked intervals; keys are labelled with the
  chord's own spelling (B♯ in G♯+) and badged R 3 5 7. For sus chords it shows
  the other reading (Csus2 = Gsus4/C).

## Design
- New question kind `KeysQuestion`: the learner selects several keys (tap to
  toggle), then presses Check. Checked by sound, any octave, order or
  doubling; feedback spells the chord and lists missing and extra keys. Every
  `KeysQuestion` gives an `exampleAnswer`, so the integrity tests check that
  each generated question can be answered on its keyboard.
- New block `ChordDemoBlock` (tap a chord: hear it broken then together, see
  tone labels, names and stacked intervals from the engine).
- Explanations are generated (`explainChordQuality`, `explainChordTone`,
  `explainInversion`), never written by hand.
- New melody rules: `StaysInChord`, `UsesEveryChordTone`.
- `Chord.identify` places the root so that the result's close voicing starts on
  the actual bass, so a close-position voicing comes back unchanged.

## Acceptance criteria
| # | Criterion | Verified by |
|---|---|---|
| 1 | Chord spelling agrees with music21's chord symbols for every root 𝄫…𝄪 and all 12 types; unspellable chords rejected | `oracle_test` (`chords.json`, 420 cases) |
| 2 | Root, type and inversion named from the notes agree with music21 for every tertian chord on every root (≤ one accidental) in every inversion | `oracle_test` (`chord_identification.json`, 745 cases) |
| 3 | Sus chords (both readings), symbols, inversions, open voicings, doubling, spelling-decides-root (C E G♯ vs C E A♭; B°7 vs G♯°7/B), keyboard matching | `chord_test` |
| 4 | Every claim in lesson 5 checked against the engine | `lesson5_content_test` |
| 5 | Every generated question (50 seeds) fits its keyboard and has exactly one right answer; every multi-key question is answerable | `curriculum_test` |
| 6 | Explanations are right for every tertian chord on every root; enharmonic wrong answers are "right key, wrong name"; build feedback lists missing/extra keys | `chord_exercises_test` |
| 7 | Multi-key answers: toggle, check, retry, score, play, reset | `learn_cubits_test` |
| 8 | Lesson 5 can be completed through the UI; progress saved | `all_lessons_flow_test` |
| 9 | Chord demo plays the chord and shows engine-computed names, intervals and tone labels | `chord_demo_view_test` |
| 10 | Explorer spells every type and inversion on every key with ♯ and ♭ names, fits it on the keyboard, labels keys with the chord spelling, shows the other sus reading, fits a landscape phone | `chord_explorer_test` |

## Notes
- music21 calls both sus chords a "quartal trichord" and guesses their root,
  so sus identification is hand-tested only. Its name for the minor-major
  seventh is "minor-augmented tetrachord"; only its root and inversion are
  used.
- C E G A is reported as Am7/C: 6th chords are not an engine type yet.
- In the explorer, a chord that would run off the top of the keyboard is
  voiced whole octaves lower.

## Not in M7 (later)
- A lesson on seventh chords; sus chords in a lesson.
- Chords in a key, Roman numerals, figured-bass inversion symbols (M8).
- 6th, extended (9/11/13), added-note and power chords; parsing chord symbols.
