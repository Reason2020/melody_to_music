# 0001 — Monorepo with Dart pub workspaces

**Status:** Accepted (2026-12-14)

## Context
The product needs a Flutter app, a Flutter-independent theory engine, and later
an audio package, curriculum content, a Go backend and possibly Python audio
services. These must evolve together without version-juggling.

## Decision
- One git repository: `apps/`, `packages/`, `backend/`, `services/`, `tools/`, `docs/`.
- Dart packages are members of a **pub workspace** (root `pubspec.yaml`,
  `resolution: workspace` in each member): one shared lockfile and one
  dependency resolution.
- No Melos until scripting across packages becomes painful.
- Packages are created when their milestone needs them (`audio_engine` in M2,
  `curriculum` in M4), not speculatively.

## Consequences
- `flutter pub get` at the root resolves everything.
- All members share SDK constraints and the root `analysis_options.yaml`.
- Non-Dart parts (Go, Python) live in the same repo but use their own tooling.
