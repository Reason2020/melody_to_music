# 0006 — music21 as an independent test oracle

**Status:** Accepted (2026-12-14)

## Context
If the engine's tests only check answers its author wrote by hand, the same
misunderstanding can end up in both the code and the tests.

## Decision
- `tools/theory_oracle/generate_fixtures.py` uses **music21** (BSD-3, MIT
  project, version pinned in `requirements.txt`) to generate JSON fixtures in
  `packages/music_theory/test/fixtures/`. The fixture files are committed, so
  running the Dart tests does not need Python.
- The engine must agree with the oracle except where we deliberately follow a
  different convention (documented in `docs/theory-conventions.md`).
- Where music21 is wrong or cannot answer, the case is excluded from the oracle
  and covered by a hand test, with the reason written down.

## Known music21 limitations found so far
- It cannot name intervals more than ~4× augmented/diminished (raises).
- For some extreme spellings it returns a wrong name (B𝄪4→F𝄫5, 2 semitones,
  is labelled "AAAA5" because of a negative list index). The generator drops
  any result whose name does not match its own semitone count.

Both only affect spellings far beyond anything taught.

- When naming a chord in a minor key, `romanNumeralFromChord` writes the
  subtonic and submediant as ♭VII and ♭VI and adds accidentals to some figures
  (vii°♯6/3), and it reports seventh-chord figures in expanded form
  (viio♭7/5/3). Only triads it names without accidentals are used as fixtures;
  the rest are hand-tested (`harmony_test`). Its *spelling* of Roman numerals
  follows the same Kostka/Payne convention as the engine and is used in full.
- **Meter (added in M10, 2026-12-17):** music21 treats 3/8 and 3/16 as one
  dotted beat per bar, where we follow Kostka/Payne and Open Music Theory
  (simple triple), and it gives 1/x a beat division of 1. Those cases are
  left out of the oracle fixtures and hand-tested (`test/time/time_test.dart`).
