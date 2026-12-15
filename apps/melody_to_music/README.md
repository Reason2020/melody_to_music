# melody_to_music

The Flutter app (iOS, Android, macOS): lessons, Playground tools and progress.

- `lib/app`: composition root (router, dependency injection, theme).
- `lib/features/learn`: lesson player and the views of every lesson block.
- `lib/features/playground`: keyboard, intervals, scales, chords, progressions.
- `lib/features/progress`: the Progress tab.
- `lib/shared/music_ui`: piano keyboard and other musical widgets.
- `lib/core/database`: SQLite database for saved progressions (ADR 0009).

Architecture: `docs/adr/0003-app-architecture.md`. Setup and commands: the
README at the root of the repository.
