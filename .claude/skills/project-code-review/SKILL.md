---
name: project-code-review
description: Review Melody to Music changes against the project's architecture, theory conventions and test rules using the read-only code-reviewer agent, and report findings by severity. Use when reviewing code changes, before declaring a feature or milestone complete, or when preparing a pull request. Makes no code changes.
---
# Project code review

This workflow **does not modify code**. (Named `project-code-review` so it
does not clash with Claude Code's built-in `/code-review`, which can also be
used for a general bug review.)

1. **Collect the change**: `git status`, `git diff` (and `git diff --staged`),
   or `git diff main...HEAD` for a branch. Note the intent of the change from
   the user or the plan.
2. **Delegate** to the `code-reviewer` agent with: the intent, the full diff,
   and the list of changed paths. (It cannot run commands, so the diff must
   be in the prompt.)
3. **Check the gate yourself**: run `tools/check.sh` and include the real
   result (pass/fail with the failing step).
4. **Report** to the user, most severe first:
   `[severity] path:line — problem — why it matters — suggested fix`,
   grouped as blocker / major / minor / nit, followed by the check result
   and any areas not reviewed.
5. Stop. Apply fixes only if the user asks.
