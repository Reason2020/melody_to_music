---
name: architecture-decision
description: Evaluate and record a significant technical decision as an ADR in docs/adr/ — new technology or dependency, architecture or package-boundary change, persistence or schema strategy, platform or audio technology choice. Use when introducing a technology, changing architecture, adding dependencies or modifying domain boundaries.
---
# Architecture decision

Index, rules and template: `DECISIONS.md`.

1. **Is an ADR needed?** Yes for: a new runtime dependency, a new package or
   service, a change to who may depend on whom, persistence/schema strategy,
   platform or audio technology, anything that reverses an existing ADR.
   No for: following an existing pattern, a dev-only tool tweak.
2. **Gather context**: the problem, constraints from existing ADRs (e.g.
   0002 no deps in `music_theory`; 0004 local-first; 0005 FVM/Flutter
   3.50.3; 0007 licence concerns), measurements if any.
3. **Compare at least two real alternatives** (including "do nothing"):
   for each — fit with current architecture, licence, platform support,
   maintenance and version, cost to reverse. Check facts (pub.dev, docs);
   say what you could not verify.
4. **Draft** `docs/adr/NNNN-title.md` with the next free number, status
   **Proposed**, using the template.
5. **Update** the index in `DECISIONS.md`, and `ARCHITECTURE.md` /
   `CLAUDE.md` only if the decision changes them.
6. **Ask the product owner to accept.** Do not implement a Proposed decision
   that commits the project (dependency, schema, boundary) before approval.
7. Superseding: new ADR + mark the old one `Superseded by NNNN`; never
   rewrite the old decision.
