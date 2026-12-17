---
name: project-documentation
description: Keep Melody to Music documentation in step with the code — PRODUCT, ARCHITECTURE, MUSIC_THEORY, DEVELOPMENT, DECISIONS, milestone notes, CLAUDE.md, AGENTS.md and SKILLS.md. Use after features that change architecture, workflows, dependencies, theory coverage or product scope, and when adding or removing agents or skills.
---
# Project documentation

File ownership: `.claude/rules/documentation.md`.

1. **Find what the change affects**:
   | Change | Update |
   |---|---|
   | New/changed theory | `MUSIC_THEORY.md` (status), `docs/theory-conventions.md` (choices) |
   | New lesson | `PRODUCT.md` lesson list, milestone notes |
   | Architecture, packages, persistence | `ARCHITECTURE.md`; ADR via `architecture-decision` |
   | Commands, setup, tooling | `DEVELOPMENT.md`, `tools/check.sh` comments |
   | Scope, roadmap, non-goals | `PRODUCT.md` (ask the product owner first) |
   | Milestone finished | `docs/milestones/Mx-*.md` (criteria + how verified), roadmap line in `CLAUDE.md` |
   | Agent/skill added or removed | `AGENTS.md` / `SKILLS.md` and the CLAUDE.md orchestration list |
2. **Verify facts against the repo**: paths exist, commands run, type names
   match the code (`grep`). Label Built / Planned / Open.
3. **Say it once**: link to the owning file rather than copying.
4. **Check links**: every relative link and referenced path resolves.
5. Keep `CLAUDE.md` under 200 lines; move detail to rules or docs.
