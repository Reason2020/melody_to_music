---
name: testing-and-validation
description: Choose, write and run the right tests and static analysis for a Melody to Music change — theory and oracle tests, curriculum content tests, cubit/widget/accessibility tests, integration tests — and report real results. Use when implementing business logic, fixing bugs, preparing a release or milestone, or validating music theory calculations.
---
# Testing and validation

Rules: `.claude/rules/testing.md`. For larger test work, delegate to the
`test-engineer` agent.

1. **Pick the suites** by what changed:
   | Changed | Must run |
   |---|---|
   | `packages/music_theory` | its `dart test` (oracle + hand tests); curriculum tests (they depend on it) |
   | `packages/curriculum` | its `dart test`; app `all_lessons_flow_test.dart` and `accessibility_test.dart` |
   | `packages/audio_engine` | its `flutter test`; app integration tests on macOS |
   | app `lib/` | app `flutter test` (incl. accessibility) |
   | drift tables | regenerate `.g.dart`, repository tests |
2. **Bug fix**: write the regression test first and see it fail.
3. **Theory validation**: expected values from music21 fixtures or hand
   tests naming the convention — never copied from the code's own output.
4. **Run the gate**: `tools/check.sh` (format, analyze `--fatal-infos`,
   all unit/widget tests). For audio: also
   `cd apps/melody_to_music && fvm flutter test integration_test -d macos`.
5. **Release/milestone extra**: device checks on iPhone and Android (record
   results or that they are pending, as in `docs/milestones/`).
6. **Report** the exact commands and their real output (counts, failures).
   Never say "should pass".
