# Melody to Music

An educational music composition platform for people who can sing but don't
yet know music theory. The learning path: **understand → experiment → create
melodies → build harmony → compose songs**.

The first release, **Music Theory Playground**, covers the keyboard, notes,
intervals, major/minor scales and chords, and simple progressions, each taught
as learn → experiment → exercise → apply.

## Repository

| Path | What |
|---|---|
| `apps/melody_to_music` | Flutter app (iOS, Android, macOS) |
| `packages/music_theory` | Pure Dart theory engine with its own test suite |
| `packages/curriculum` | Lessons (typed Dart), exercise generators, answer checking |
| `packages/audio_engine` | Note playback (`AudioEngine` interface, SoLoud + sampled piano) |
| `tools/audio_assets` | Scripts that build and measure the audio assets |
| `tools/theory_oracle` | music21 script that generates independent test fixtures |
| `tools/check.sh` | Format + analyze + test for the whole workspace |
| `docs/adr` | Architecture decisions |
| `docs/theory-conventions.md` | The theory conventions we teach, with references |

## Documentation

[PRODUCT](PRODUCT.md) · [ARCHITECTURE](ARCHITECTURE.md) ·
[MUSIC_THEORY](MUSIC_THEORY.md) · [DEVELOPMENT](DEVELOPMENT.md) ·
[DECISIONS](DECISIONS.md) · Claude Code setup: [CLAUDE.md](CLAUDE.md),
[AGENTS](AGENTS.md), [SKILLS](SKILLS.md).

## Getting started

Requires [FVM](https://fvm.app). The Flutter version is pinned in `.fvmrc`.

```sh
fvm install            # installs the pinned Flutter
fvm flutter pub get    # resolves the whole workspace
tools/check.sh         # format, analyze, unit tests
cd apps/melody_to_music && fvm flutter test integration_test -d macos  # real audio engine
cd apps/melody_to_music && fvm flutter run -d macos
```

Regenerating the database code (only needed when a table changes):

```sh
cd apps/melody_to_music && fvm dart run build_runner build
```

Regenerating the theory fixtures (only needed when the oracle script changes):

```sh
python3 -m venv tools/theory_oracle/.venv
tools/theory_oracle/.venv/bin/pip install -r tools/theory_oracle/requirements.txt
tools/theory_oracle/.venv/bin/python -I tools/theory_oracle/generate_fixtures.py
```
