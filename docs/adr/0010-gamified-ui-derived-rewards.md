# 0010 — Gamified UI; rewards derived from progress, not stored

**Status:** Proposed (2026-12-17)

## Context
The UI moves to a playful, game-like look (palette FF933E · FFCB56 · FFE9A9 ·
73A5CA) with XP, levels, stars and badges, to motivate practice.

## Decision
- **Theme:** `AppPalette` holds the brand colours; `AppTheme` builds explicit
  light and dark `ColorScheme`s from them. The bright colours are too light for
  white text, so text on them uses dark inks (`AppPalette.ink`, `navy`).
  `test/app/app_theme_test.dart` checks every text pair is ≥ 4.5:1.
  Piano keys keep their fixed `PianoColors`.
- **Rewards are computed, not stored.** `GameRules` / `GameStats`
  (`features/learn/domain/game_stats.dart`, next to the progress they read;
  the Progress tab only presents them) derive XP, level, 0–3 stars per
  lesson and badges from the existing `LessonProgress` (finished steps,
  completion, best first-try scores). No new storage, no migration; changing
  a rule re-scores everyone consistently.
- Lessons are **not locked**: the path suggests an order but any lesson can be
  opened, as before (ADR 0008: scores never block progress).

## Consequences
- Rewards that need history (daily streaks, "XP this week") are not possible
  yet: progress keeps only the latest update per lesson. They would need a
  stored activity log (a new decision).
- XP and level thresholds may shift when lessons are added; that is accepted.
