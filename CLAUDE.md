# Melody to Music — working notes for Claude

- Read `docs/adr/` and `docs/theory-conventions.md` before changing architecture or theory code.
- Always use the FVM-pinned SDK: `fvm flutter` / `fvm dart` (or `.fvm/flutter_sdk/bin/...`).
- Material widgets come from `package:material_ui/material_ui.dart` (Flutter ≥ 3.50), not `package:flutter/material.dart`. Where `music_theory` is also imported, use `hide Interval` (Flutter has an animation curve called `Interval`).
- `packages/music_theory` must stay pure Dart with no runtime dependencies.
- Theory changes need oracle fixtures (tools/theory_oracle) or hand tests that explain the source/convention.
- Run `tools/check.sh` before reporting a milestone done; report actual results.
- Audio: features use the `AudioEngine` interface only. Device tests: `cd apps/melody_to_music && fvm flutter test integration_test -d macos`.
- Piano keys have fixed colours (`PianoColors`), never theme colours: dark mode inverted them once.
- Lessons live in `packages/curriculum` (typed Dart, ADR 0008). Every musical claim in a lesson gets a test against `music_theory`.
- Saved Playground data is in drift (ADR 0009). After changing a table: raise `schemaVersion`, add a migration, run `fvm dart run build_runner build` in `apps/melody_to_music`, commit the `.g.dart`.
- New screens and lessons must pass `test/accessibility_test.dart` (labels, 2× text, contrast).
- Work milestone by milestone (roadmap below) and ask before major architectural commitments.

## Roadmap
M0 foundation ✅ · M1 engine core (pitch ✅, interval ✅) · M2 audio ✅ (Android untested) · M3 keyboard + note ID ✅ ·
M4 vertical-slice lesson ✅ · M5 intervals ✅ (see docs/milestones) · M6 scales ✅ · M7 chords ✅ · M8 progressions ✅ · M9 lessons + polish ✅
