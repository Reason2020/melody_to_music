---
paths:
  - "**/test/**"
  - "**/integration_test/**"
---
# Tests

Strategy and where each kind lives: `ARCHITECTURE.md` → Testing strategy.

- Put a short header comment on each test file saying what it covers.
- **Theory tests** name the convention or source in a comment when the
  expected value is not obvious; oracle fixtures are never edited by hand
  (regenerate them with `tools/theory_oracle`).
- Cover the edges that bite: enharmonic spellings (E♯, C♭, B♯3 vs C4),
  double accidentals, out-of-range spellings, compound intervals, octave
  boundaries (B→C), minor-key raised 6th/7th, inversions, MIDI 0/127.
- **App tests** use the fakes in `apps/melody_to_music/test/helpers/`
  (`registerTestDependencies`, `FakeAudioEngine`, in-memory stores); never
  the real audio engine or disk. Cubits: `bloc_test`.
- Widget tests find widgets by visible text or type; when a UI change
  renames text, update the test deliberately, never loosen it.
- New screens and lesson blocks are added to `test/accessibility_test.dart`
  coverage (it iterates tabs, tools and every lesson automatically; check
  that a new route is in its lists).
- Exercises: seed generators so tests are reproducible.
- Device-only checks (`integration_test/`, real audio) run with
  `fvm flutter test integration_test -d macos`; say when they were not run.
- A bug fix comes with a test that failed before the fix.
