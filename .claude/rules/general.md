# General working rules

- **Inspect before changing.** Read the relevant code, ADRs
  (`docs/adr/`) and `docs/theory-conventions.md` first. Never invent
  directories, commands, dependencies or decisions; if something is
  uncertain, say so and write it down as *Open*.
- **Smallest change that fits the existing pattern.** Follow the feature,
  package and test layout already used nearby. A new pattern needs a reason
  (and an ADR if it is significant).
- **Built vs planned.** Never describe planned functionality (singing input,
  Composition Studio, backend, rhythm/ticks) as existing.
- **Report what actually happened**: commands run, real test output, what was
  skipped and why.
- **Ask before** architectural commitments, new dependencies, schema changes,
  or anything that changes what a learner is taught.
- **Learner-facing text** is plain and friendly, explains mistakes, and never
  shames. Existing prose uses British spelling (colour, recognise); keep a
  file consistent. Musical symbols in UI text: ♯ ♭ 𝄪 𝄫 ♮ °  ø.
- Do not commit, push or create branches unless asked.
