---
paths:
  - "apps/melody_to_music/lib/**"
  - "packages/audio_engine/lib/**"
---
# Flutter app code

Architecture: ADR 0003 and `ARCHITECTURE.md`.

- **Imports:** Material from `package:material_ui/material_ui.dart`, never
  `package:flutter/material.dart`. With `music_theory` also imported, use
  `import 'package:material_ui/material_ui.dart' hide Interval;`.
- **Layout:** `lib/features/<feature>/{domain,application,data,presentation}`;
  create only the layers a feature needs. Shared musical widgets go in
  `lib/shared/music_ui/`, other shared widgets in `lib/shared/widgets/`.
- **Dependency injection:** register in `lib/app/di/injection.dart`. Only the
  composition root (DI and route builders in `lib/app/router/`) reads
  `getIt`. Cubits and widgets take dependencies through constructors.
- **State:** `Cubit` by default; `Bloc` only when an explicit event stream
  helps. States are immutable and `equatable`. Call the theory engine
  directly; no use-case wrappers around pure theory.
- **Errors:** repositories return `Result<T>` (`Ok` / `Err(Failure)` from
  `lib/core/error`); the UI shows a message and keeps working.
- **Navigation:** add paths to `AppRoutes` and routes in `app_router.dart`;
  full-screen pages use `parentNavigatorKey: rootKey`.
- **Audio:** features use the `AudioEngine` interface only, never SoLoud.
- **Colours:** from `Theme.of(context).colorScheme` or `AppPalette`
  (`lib/app/theme/`). Text on bright palette colours uses `AppPalette.ink` /
  `navy`. Piano keys always use `PianoColors`, never theme colours.
- **Accessibility:** every new screen and lesson block must pass
  `test/accessibility_test.dart` (labels, tap targets, contrast in light and
  dark, 2× text on a 320×640 phone). Give custom tappables a semantic label;
  wrap decorative icons in `ExcludeSemantics`. No endlessly repeating
  animations (they break `pumpAndSettle`).
- **Persistence:** lesson progress via `ProgressRepository` (ADR 0008);
  saved data via drift (ADR 0009). After a table change: raise
  `schemaVersion`, add a migration, run build_runner, commit the `.g.dart`.
