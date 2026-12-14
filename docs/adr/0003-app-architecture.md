# 0003 — Flutter app architecture

**Status:** Accepted (2026-12-14)

## Decision
- **Feature-first layout**: `lib/features/<feature>/{domain,application,data,presentation}`.
  A feature only creates the layers it actually needs.
- **Composition root** in `lib/app/`: router (`go_router`), dependency
  injection (`get_it`), theme. Only composition-root code reads from GetIt;
  widgets and Cubits get dependencies through constructors.
- **State**: `Cubit` by default; `Bloc` where an explicit event stream helps
  (lesson player, exercise runner, playback). States are immutable, using
  `equatable`. No code generation (`freezed`) for now.
- **Theory is not wrapped in use cases.** The engine is already the domain
  logic for theory; Cubits may call it directly. Use cases exist only where
  they coordinate I/O, persistence or audio.
- **Errors**: repositories return explicit `Failure` types (`lib/core/error`)
  rather than throwing across layers.
- **Shared musical widgets** (piano keyboard, overlays) live in
  `lib/shared/` so lessons and the Playground use the same components.
- Material 3 comes from `package:material_ui`. Since Flutter 3.50 it is
  separate from the framework; import it instead of `package:flutter/material.dart`.

## Consequences
Features stay independent and testable; little boilerplate early on;
layers can be added to a feature when its complexity justifies them.
