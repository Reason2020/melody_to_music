---
paths:
  - "backend/**"
  - "services/**"
  - "**/*.go"
  - "**/go.mod"
---
# Go backend — not started

There is **no backend** in this repository. ADR 0004: the Go/PostgreSQL
backend is introduced only when a feature needs it (accounts, sync, sharing).
ADR 0001 reserves `backend/` (Go) and `services/` for it.

- Do not create Go code, `go.mod`, a database or a deployment until the
  product owner has approved a milestone that needs it **and** an ADR records
  the API style, auth, hosting and data model.
- When it starts: the app keeps working offline; sync arrives as a new data
  source behind the existing repository interfaces. Persisted entities
  already carry UUIDs and `updatedAt` (ADR 0004).
- Musical values travel as the text the theory engine parses (`Bb4`,
  `V7/V`), as in the drift schema (ADR 0009); never as bare MIDI numbers
  where spelling matters.
- Then also: standard Go tooling (`gofmt`, `go vet`, `go test ./...`) added
  to `tools/check.sh`, table-driven tests, explicit error wrapping, input
  validation at the API boundary, and no secrets in the repository.
