---
paths:
  - "**/*.dart"
---
# Dart code (all packages and the app)

- Strict analysis from the root `analysis_options.yaml` must stay clean with
  `--fatal-infos`. Do not add `// ignore:` without a comment saying why.
- Run Dart through FVM: `fvm dart …` or `.fvm/flutter_sdk/bin/dart …`.
- Immutable value types: `final class` with `const` constructors, `final`
  fields, equality by value (`equatable` in the app; hand-written `==` /
  `hashCode` in pure packages). No code generation except drift (ADR 0009).
- Model closed sets with `sealed` classes or enums and exhaustive `switch`.
- No `dynamic`, no `print` (lint `avoid_print`), no unawaited futures without
  `unawaited(...)`.
- Expected failures are values (`Result`/`Failure` in the app, typed
  `MusicTheoryException`s in the engine), not stray exceptions.
- Doc comments (`///`) on public API say *what and why*, including the musical
  convention when one applies.
- Do not edit generated `*.g.dart` by hand.
