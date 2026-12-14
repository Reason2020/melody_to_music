# 0004 — Local-first; no backend in the MVP

**Status:** Accepted (2026-12-14)

## Decision
- The MVP runs fully offline. Progress and saved experiments are stored on the
  device behind repository interfaces (M4: `shared_preferences`, see ADR 0008;
  drift/SQLite planned for saved compositions).
- Persisted entities get UUIDs and `updatedAt` timestamps from day one so
  cloud sync can be added without migrating data.
- The Go/PostgreSQL backend is introduced only when a feature needs it
  (accounts, sync, sharing).

## Consequences
No server cost or auth complexity in the MVP; sync later is mostly a new data
source behind existing repositories.
