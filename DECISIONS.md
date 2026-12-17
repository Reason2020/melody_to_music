# Decisions — Melody to Music

Architecture Decision Records (ADRs) live in **[`docs/adr/`](docs/adr/)**.
This is their index.

> They stay in `docs/adr/` (not `docs/decisions/`) because `CLAUDE.md`,
> the README, milestone notes and the ADRs themselves already link there.

## Rules
- One file per significant decision: `docs/adr/NNNN-short-title.md`, next free
  number, never reused.
- Write one when adding a dependency or technology, changing a boundary
  between packages or layers, changing persistence, or choosing between
  credible alternatives (see the `architecture-decision` skill).
- **History is not edited.** To change a decision, add a new ADR that
  supersedes the old one and mark the old one `Superseded by NNNN`.
  Fixing a typo or adding a "verified on device" note is fine.
- Only record decisions that have been **made**. Open questions go in
  `PRODUCT.md`/`ARCHITECTURE.md` as *Open*, not as ADRs.
- New ADRs start as `Proposed` and become `Accepted` when the product owner
  agrees.

## Template
```markdown
# NNNN — Title

**Status:** Proposed | Accepted (YYYY-MM-DD) | Superseded by NNNN

## Context
What forces the decision; constraints; what was measured.

## Alternatives considered
| Option | For | Against |
|---|---|---|

## Decision
What we do, stated so code can be checked against it.

## Consequences
What becomes easier, harder, or must now be done.
```
ADRs 0001–0009 predate this template; several record alternatives inside
Context or Options instead of a separate section.

## Index
| # | Decision | Status |
|---|---|---|
| [0001](docs/adr/0001-monorepo-pub-workspace.md) | Monorepo with Dart pub workspaces | Accepted |
| [0002](docs/adr/0002-spelled-note-theory-engine.md) | Pure Dart theory engine built on spelled notes | Accepted |
| [0003](docs/adr/0003-app-architecture.md) | Flutter app architecture (feature-first, Cubit, get_it, go_router) | Accepted |
| [0004](docs/adr/0004-local-first-no-backend.md) | Local-first; no backend in the MVP | Accepted |
| [0005](docs/adr/0005-platforms-and-toolchain.md) | Target platforms (iOS, Android; macOS for dev) and toolchain (FVM, Flutter 3.50.3) | Accepted |
| [0006](docs/adr/0006-theory-oracle.md) | music21 as an independent test oracle | Accepted |
| [0007](docs/adr/0007-audio-playback.md) | Audio playback: SoLoud with a sampled piano | Accepted (Android: emulator only) |
| [0008](docs/adr/0008-curriculum-and-progress.md) | Lesson content as typed Dart; progress in shared_preferences | Accepted |
| [0009](docs/adr/0009-saved-progressions-drift.md) | Saved progressions in SQLite with drift | Accepted |
| [0010](docs/adr/0010-gamified-ui-derived-rewards.md) | Gamified UI; rewards derived from progress, not stored | Proposed |
| [0011](docs/adr/0011-singing-input.md) | Singing input: record, then analyse; pYIN in a pure-Dart package; `record` for capture | Proposed (device check pending) |
| [0012](docs/adr/0012-rhythm-display-and-music-font.md) | Rhythm shown as a beat grid plus Bravura note symbols | Accepted |

## Not yet decided (no ADR until they are)
- Singing input: see the Proposed ADR 0011 and its open questions.
- Composition Studio scope and data model; musical time model in code
  (ADR 0002 fixes PPQ 480 but nothing implements it).
- Backend: when, API style, auth, hosting (ADR 0004 only says Go/PostgreSQL
  when needed).
- CI provider and pipeline.
