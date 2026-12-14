# Melody to Music — working notes for Claude

- Read `docs/adr/` and `docs/theory-conventions.md` before changing architecture or theory code.
- Always use the FVM-pinned SDK: `fvm flutter` / `fvm dart` (or `.fvm/flutter_sdk/bin/...`).
- Material widgets come from `package:material_ui/material_ui.dart` (Flutter ≥ 3.50), not `package:flutter/material.dart`.
- `packages/music_theory` must stay pure Dart with no runtime dependencies.
- Theory changes need oracle fixtures (tools/theory_oracle) or hand tests that explain the source/convention.
- Run `tools/check.sh` before reporting a milestone done; report actual results.
- Work milestone by milestone (roadmap below) and ask before major architectural commitments.

## Roadmap
M0 foundation ✅ · M1 engine core (pitch ✅, interval ✅) · M2 audio spike · M3 keyboard + note ID ·
M4 vertical-slice lesson · M5 intervals · M6 scales · M7 chords · M8 progressions · M9 lessons + polish
