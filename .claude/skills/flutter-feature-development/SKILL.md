---
name: flutter-feature-development
description: Implement Flutter app work in apps/melody_to_music the project's way — screens, features, Cubits/Blocs, repositories and data sources, routes, DI registration, shared widgets. Use when adding or changing app screens, state management, repositories, persistence or navigation.
---
# Flutter feature development

Conventions are in `.claude/rules/flutter.md` (loaded for app files) and
ADR 0003. This is the order of work.

1. **Find the template**: the most similar existing feature under
   `apps/melody_to_music/lib/features/` and its tests. Mirror its structure.
2. **Domain first** (if needed): entities, repository interface returning
   `Result<T>`, pure rules. Theory comes from `music_theory`; do not
   re-implement it.
3. **Data** (if needed): repository implementation; drift tables in
   `lib/core/database` (raise `schemaVersion`, migration, build_runner,
   commit `.g.dart`).
4. **Application**: Cubit (or Bloc) with an immutable `equatable` state;
   dependencies via constructor.
5. **Wiring**: register in `lib/app/di/injection.dart`; add the path to
   `AppRoutes` and the route (with `BlocProvider`) in `app_router.dart`.
6. **Presentation**: widgets from `package:material_ui`, colours from the
   theme/`AppPalette`, `PianoColors` for keys, semantic labels, layouts that
   survive 2× text on 320 px.
7. **Tests**: `bloc_test` for the Cubit; widget tests with
   `registerTestDependencies()` and fakes; make sure the route is covered by
   `test/accessibility_test.dart`.
8. **Verify**: `tools/check.sh`. If audio behaviour changed, also
   `cd apps/melody_to_music && fvm flutter test integration_test -d macos`.
   Report the real output.
9. For a substantial feature, run the `project-code-review` skill before
   calling it done.
