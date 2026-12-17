---
paths:
  - "**/*.md"
  - "docs/**"
---
# Documentation

Which file owns what (do not repeat content across them; link instead):

| File | Owns |
|---|---|
| `CLAUDE.md` | Short project instructions for Claude; links only |
| `PRODUCT.md` | Vision, users, journeys, scope, roadmap, non-goals |
| `ARCHITECTURE.md` | Current structure, boundaries, data flow, testing strategy |
| `DECISIONS.md` + `docs/adr/` | Why: one ADR per decision; index and template |
| `MUSIC_THEORY.md` | Map of theory concepts → engine types, built vs planned |
| `docs/theory-conventions.md` | The conventions chosen where sources differ (authoritative) |
| `DEVELOPMENT.md` | Setup and commands |
| `docs/milestones/` | What each milestone delivered and how it was verified |
| `AGENTS.md`, `SKILLS.md` | Indexes of `.claude/agents/` and `.claude/skills/` |

- Label everything **Built**, **Planned** or **Open**; never present plans
  as existing.
- Commands must be ones that work in this repository (FVM paths, `tools/check.sh`).
- Do not edit accepted ADRs' decisions; supersede them (see `DECISIONS.md`).
- When adding or removing an agent or skill, update `AGENTS.md` / `SKILLS.md`
  in the same change.
- Keep `CLAUDE.md` under 200 lines.
