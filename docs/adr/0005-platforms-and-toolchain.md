# 0005 — Target platforms and toolchain

**Status:** Accepted (2026-12-14)

## Decision
- **Platforms**: iOS and Android are the targets; macOS desktop is kept for
  fast development. Web is deferred because its audio latency is different.
- **Flutter 3.50.3 (stable, Dart 3.14.3)**, pinned with FVM (`.fvmrc`).
  Always run Flutter/Dart through FVM: `fvm flutter …`, `fvm dart …`.
- **Lints**: `flutter_lints` plus strict analyzer modes (`strict-casts`,
  `strict-inference`, `strict-raw-types`) and extra rules, shared from the
  root `analysis_options.yaml`.
- **Quality gate**: `tools/check.sh` runs format check, analysis and all tests;
  it must pass before a milestone is reported done.
