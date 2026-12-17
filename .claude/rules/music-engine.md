---
paths:
  - "packages/music_theory/**"
  - "tools/theory_oracle/**"
---
# Music theory engine (`packages/music_theory`)

Decisions: ADR 0002 and ADR 0006. Conventions: `docs/theory-conventions.md`.
Concept map: `MUSIC_THEORY.md`.

- **Pure Dart, no runtime dependencies, no Flutter.** `pubspec.yaml` has
  dev dependencies only. Do not add any.
- **Spelling is primary.** Notes are letter + accidental + octave; MIDI,
  pitch class and frequency are derived. Never compute a spelled result from
  semitones alone: move the letter first, then choose the accidental.
- Out-of-range spellings (beyond 𝄫/𝄪) throw `SpellingOutOfRangeException`;
  never re-spell silently.
- **Deterministic:** no `Random`, clocks or I/O in the engine.
- Rule-based theory only. Stylistic heuristics (voicing, suggestions) belong
  in `curriculum` or a separate, clearly named module (ADR 0002).
- **Every change needs proof:** music21 oracle fixtures
  (`tools/theory_oracle/generate_fixtures.py` → `test/fixtures/*.json`,
  committed) or hand tests whose comment names the convention or source.
  Where we deliberately differ from music21, document it in
  `docs/theory-conventions.md` and exclude the case from the oracle with the
  reason.
- New concepts that sources disagree on need a conventions entry *before*
  the code (and a mention in lessons).
- Export new public types from `lib/music_theory.dart`.
- Musical time, when added, uses integer ticks at PPQ 480 (ADR 0002).
