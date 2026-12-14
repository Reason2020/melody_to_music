# 0002 — Pure Dart theory engine built on spelled notes

**Status:** Accepted (2026-12-14)

## Context
Correct theory is the core of the product. If notes were stored only as MIDI
numbers, the app could not tell C♯ from D♭, would call C–E♯ a perfect fourth
(it is an augmented third), and would spell F♯ major with an F. Such errors
would teach the learner wrong things.

## Decision
- `packages/music_theory` is pure Dart with **no runtime dependencies**, so it
  can be tested in isolation and reused by any client.
- The core value is a **spelled `Note`** (letter + accidental + octave). MIDI
  numbers, pitch classes and frequencies are *derived* from it.
- Intervals are named by **number** (letter distance) and **quality** (exact
  size), and transposition moves the letter first, then picks the accidental.
- Accidentals are limited to double flat … double sharp. Anything beyond
  raises `SpellingOutOfRangeException` instead of being silently re-spelled.
- Expected failures are typed `MusicTheoryException`s; value objects are
  immutable and compared by value; all functions are deterministic.
- Stylistic heuristics (e.g. future chord suggestions) will live in a clearly
  separated module, never mixed with rule-based theory.
- Musical time will use integer ticks (PPQ 480), never floating-point beats.

The conventions the engine follows are in `docs/theory-conventions.md`.

## Consequences
- Every API that produces notes must decide on a spelling; this is extra work,
  and it is exactly the theory the app teaches.
- Context-free spelling (a key tapped on the keyboard) uses
  `Note.fromMidi(prefer: …)`, documented as a display convenience.
