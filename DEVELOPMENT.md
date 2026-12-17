# Development — Melody to Music

All commands run from the repository root unless a `cd` is shown.

## Environment
| Tool | Version / source | Notes |
|---|---|---|
| [FVM](https://fvm.app) | any recent | Pins Flutter via `.fvmrc` |
| Flutter | **3.50.3** (Dart 3.14.3) | Always `fvm flutter …` / `fvm dart …`, or `.fvm/flutter_sdk/bin/…` (what `tools/check.sh` uses) |
| Xcode | for iOS/macOS builds | macOS is the fast development target |
| Android SDK | for Android | Platform **37** (compileSdk, needed by permission_handler) and licences accepted (`fvm flutter doctor --android-licenses`). Debug APK builds and runs on the Pixel 8 Pro emulator (Android 16); not yet tested on a real phone |
| Python 3 | only for `tools/theory_oracle` and `tools/audio_assets` | Not needed to build or test the app |
| Go | **not used yet** | No `backend/` exists (ADR 0004) |

```sh
fvm install            # installs the pinned Flutter into .fvm/
fvm flutter pub get    # resolves the whole pub workspace (one pubspec.lock)
```

## Workspace
Root `pubspec.yaml` is a pub workspace (ADR 0001); members use
`resolution: workspace`. Add a dependency in the member that needs it:
```sh
cd packages/curriculum && fvm dart pub add <pkg>        # pure Dart member
cd apps/melody_to_music && fvm flutter pub add <pkg>    # Flutter member
```
`packages/music_theory` must have **no runtime dependencies**. New
dependencies elsewhere need a reason (see the `architecture-decision` skill).

## Run
```sh
cd apps/melody_to_music && fvm flutter run -d macos      # or an iOS/Android device id
fvm flutter devices                                      # list targets
```
Debug builds show **Playground → Audio Lab** (audio engine test page).

## Quality gate
```sh
tools/check.sh
```
Runs, in order: `pub get` → `dart format --set-exit-if-changed apps packages`
→ `flutter analyze --fatal-infos` (app + 3 packages) → tests for
`music_theory`, `curriculum`, `audio_engine`, and the app. It must pass before
a milestone or feature is reported done; report its actual output.

## Tests, one package at a time
```sh
cd packages/music_theory && fvm dart test                # pure Dart
cd packages/curriculum   && fvm dart test
cd packages/audio_engine && fvm flutter test
cd apps/melody_to_music  && fvm flutter test             # unit, widget, accessibility
cd apps/melody_to_music  && fvm flutter test test/accessibility_test.dart
cd apps/melody_to_music  && fvm flutter test integration_test -d macos   # real audio: timing, tuning, rhythm alignment
```
Filter with `--name '<regex>'` or pass a single file.

## Format and analyze
```sh
fvm dart format apps packages
fvm flutter analyze --fatal-infos apps/melody_to_music packages/music_theory packages/audio_engine packages/curriculum
```
Lints: root `analysis_options.yaml` (flutter_lints + strict-casts,
strict-inference, strict-raw-types, extra rules). Generated `*.g.dart` files
are excluded. In Claude Code, a hook formats each Dart file after it is
edited (`.claude/settings.json`).

## Code generation (drift only)
After changing a table in `lib/core/database`:
1. Raise `schemaVersion` and add a migration.
2. `cd apps/melody_to_music && fvm dart run build_runner build`
3. Commit the regenerated `.g.dart`.

## Theory oracle fixtures
Only when `tools/theory_oracle/generate_fixtures.py` changes:
```sh
python3 -m venv tools/theory_oracle/.venv
tools/theory_oracle/.venv/bin/pip install -r tools/theory_oracle/requirements.txt
tools/theory_oracle/.venv/bin/python -I tools/theory_oracle/generate_fixtures.py
```
Fixtures land in `packages/music_theory/test/fixtures/` and are committed.

## Audio assets
`tools/audio_assets/` holds the scripts that prepare and measure the piano
and metronome samples (`prepare_piano.sh`, `measure_pitch.py`, …). See
ADR 0007 before changing samples or tuning.

## Logo, splash screens and app icons
The logo is drawn in code (`LogoPainter` in
`apps/melody_to_music/lib/shared/widgets/app_logo.dart`). The native launch
images and app icons for iOS, macOS and Android are rendered from it; after
changing the logo, regenerate them:
```sh
cd apps/melody_to_music && fvm flutter test tool/render_brand_assets_test.dart
```
Splash backgrounds follow the app surface: cream in light mode, dark navy in
dark mode (`android/.../values*/colors.xml`, iOS `LaunchBackground` colour).
Android 12+ uses the system splash (`values-v31` styles).

## Build
```sh
cd apps/melody_to_music
fvm flutter build macos
fvm flutter build ios        # needs signing set up in Xcode
fvm flutter build apk        # Android (emulator-tested; real phone pending)
```

## Git workflow
- `main` is the integration branch; work on a branch per milestone or feature
  (e.g. `m9-wip`) and merge when `tools/check.sh` passes.
- Commit messages so far: short, lower-case, type prefix (`add: milestone M8`).
  Keep that style; one logical change per commit.
- Never commit `.fvm/`, `build/`, `.dart_tool/`, the oracle `.venv/`, or
  `.claude/settings.local.json`.
- No CI is configured yet; `tools/check.sh` is the gate.

## Troubleshooting
| Symptom | Fix |
|---|---|
| `Flutter SDK not found at .fvm/flutter_sdk/bin/flutter` | `fvm install && fvm use` |
| `The name 'Interval' is defined in…` | Import material with `hide Interval` where `music_theory` is also imported |
| Material widgets not found | Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart` (Flutter ≥ 3.50) |
| Format check fails | `fvm dart format apps packages` |
| drift `.g.dart` out of date | Rerun build_runner (see above) |
| No sound on iPhone with the silent switch on | Should not happen; the audio session is *playback* (ADR 0007). Report it |
| Semantics assertion about progress bar value | `LinearProgressIndicator.semanticsValue` must be numeric; put text in `semanticsLabel` |
