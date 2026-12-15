# 0009 — Saved progressions in SQLite with drift

**Status:** Accepted (2026-12-15)

## Context
The Playground's progression builder needs to keep what the learner makes. ADR
0004 and 0008 planned drift for saved experiments, once there was a list to
sort, change and later sync. M9 is that point.

## Decision
- One SQLite database, `AppDatabase` (`lib/core/database`), opened with
  `drift_flutter`. First table: `saved_progressions`.
- **Musical values are stored as the text the theory engine parses** (tonic
  `Bb4`, mode `minor`, numerals `i V7/iv iv`), not as MIDI numbers or indexes.
  Spelling is kept, and rows do not depend on the order of enums.
- Rows have UUIDs, `createdAt` and `updatedAt` (ADR 0004).
- Features see `SavedProgressionRepository`, which returns `Result`. A row that
  cannot be read is skipped and left in place, so it cannot hide the others.
- Lesson progress stays in shared_preferences (ADR 0008); nothing is migrated.
- **Code generation:** drift needs `build_runner`. This is an exception to "no
  code generation" in ADR 0003, limited to the database. The generated file is
  committed, so building and `tools/check.sh` do not need the generator.

## Consequences
- After changing a table: raise `schemaVersion`, write a migration, and run
  `fvm dart run build_runner build` in `apps/melody_to_music`.
- Repository tests run against a real in-memory SQLite database.
- The app ships a native SQLite library (built by the `sqlite3` package's build
  hook).
