---
name: music-theory-feature-development
description: Add or change music theory in the pure Dart engine (packages/music_theory) with proven correctness — notes, intervals, scales, chords, inversions, keys, Roman numerals, function, cadences, progressions, MIDI. Use whenever theory functionality is added or the engine changes.
---
# Music theory feature development

Rules: `.claude/rules/music-engine.md`. Delegate the implementation to the
`dart-music-engine-specialist` agent when the change is more than a few lines.

1. **Establish the theory.** Write down the rule being implemented, with a
   source (Open Music Theory, Kostka/Payne, Aldwell/Schachter) and how
   `docs/theory-conventions.md` already treats it. If sources disagree or
   the conventions file is silent, draft a conventions entry and **get the
   product owner's approval before coding**.
2. **Define the calculation** precisely: inputs (spelled notes, not MIDI),
   letter arithmetic first, then accidentals; outputs; what is rejected and
   with which `MusicTheoryException`.
3. **List edge cases** before coding: enharmonic spellings (E♯, C♭, B♯3),
   double accidentals and the 𝄫/𝄪 limit, octave wrap (B→C), compound
   intervals, minor-key raised 6th/7th, inversions, MIDI 0–127.
4. **Implement** deterministically, pure Dart, no dependencies; export from
   `lib/music_theory.dart`; document conventions in `///` comments.
5. **Prove it**:
   - Oracle: extend `tools/theory_oracle/generate_fixtures.py`, regenerate
     fixtures (`DEVELOPMENT.md` → Theory oracle fixtures), commit the JSON.
   - Hand tests for cases music21 cannot answer or where we differ, each
     with a comment naming the convention.
6. **Show examples** in the report, e.g. "C–E♯ = A3 (not P4)",
   "E major = E G♯ B".
7. **Update docs**: `MUSIC_THEORY.md` status (Planned → Built) and the
   conventions file if a choice was made.
8. **Verify**: `tools/check.sh`; report real output.
