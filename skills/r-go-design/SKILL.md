---
name: r-go-design
description: Design Go packages, interfaces and HTTP APIs - deep modules, where seams and interfaces go, dependency injection, package layout, JSON error shape, validation, pagination, PATCH and idempotency keys. Use when designing or restructuring Go code, adding a package or endpoint, or deciding whether something needs an interface.
---

# Go Design

## Deep modules

A **module** (function, type or package) is **deep** when a lot of behavior sits behind a small interface, and **shallow** when the interface is nearly as complex as what it hides. Aim for deep. The **interface** is everything a caller must know: signature, invariants, errors, ordering, cost.

- **Deletion test:** if deleting a module makes complexity reappear in its callers, it earns its keep. If complexity vanishes, it was a pass-through; inline it.
- **The interface is the test surface.** If a test must reach past it, the module has the wrong shape.
- **A seam is where behavior can be swapped.** One implementation means no seam is needed. Two (production and a test fake for an external service) means a real one.

To compare alternative designs for a module, see [DESIGN-IT-TWICE.md](DESIGN-IT-TWICE.md).

## Packages

- Package by domain (`order`, `billing`), not by layer (`models`, `services`, `utils`). Put non-public packages under `internal/`.
- `cmd/<app>/main.go` builds everything: config, logger, pool, stores, handlers. Pass dependencies through constructors; no package-level globals or `init()` wiring.
- Return concrete types. Define an interface in the package that uses it, with only the methods it calls.
- No interface for your own database store just to mock it; tests use a real database (`r-go-postgres`, `r-go-sqlite`). Interfaces at the edge are for external services: payments, email, third-party APIs.
- Pure logic (calculation, validation, state transitions) in functions that take values and return values, so it tests without any setup.
- `context.Context` is the first parameter of anything that does I/O. Never store it in a struct.

## HTTP APIs

Use `net/http` with `ServeMux` patterns (`mux.HandleFunc("GET /orders/{id}", h.getOrder)`, `r.PathValue("id")`) unless the project already uses a router.

**Contract first.** Write the request and response types, status codes and errors before the handler. If the project has an OpenAPI file, change it in the same change.

**One error shape everywhere:**

```go
type apiError struct {
	Code    string `json:"code"`    // machine-readable: "validation_failed"
	Message string `json:"message"` // safe for end users
	Details any    `json:"details,omitempty"`
}
```

| Status | When |
| --- | --- |
| 400 | Malformed body or parameters |
| 401 / 403 | Not authenticated / not allowed |
| 404 | Not found, including resources the caller may not see |
| 409 | Unique violation, version conflict, idempotency key in flight |
| 422 | Well-formed but invalid |
| 500 | Anything else. Log the detail; never return it. |

Map domain errors (`ErrNotFound`, `*ValidationError`) to statuses in one function used by every handler.

**Validate at the edge.** Limit the body with `http.MaxBytesReader`, decode, then validate into a domain type. Code behind the handler trusts it. Responses from third-party APIs are input too: validate them before use.

**Change by adding.** New optional fields and new endpoints. Never rename, remove or change the type of a field clients use; every observable behavior, including error codes and ordering, becomes part of the contract.

**Lists** use cursor pagination backed by keyset queries: `?limit=50&cursor=<opaque>`, response `{"data": [...], "next_cursor": "..."}`. No page numbers or total counts unless asked; `COUNT(*)` is slow on large tables.

**PATCH** decodes into a struct with pointer fields; `nil` means "not sent". Use a separate type when a field must be settable to `null`.

**JSON field names** are `snake_case` (`created_at`, `next_cursor`), set with `json` struct tags on every exported field.

## Idempotency keys

Accept an `Idempotency-Key` header on requests that create charges, orders or messages. The key comes from the client and stays the same across its retries.

- **Claim it with the unique constraint, not a check-then-act:** `INSERT INTO idempotency_keys (key, request_hash, state) VALUES ($1, $2, 'in_progress') ON CONFLICT (key) DO NOTHING`. Zero rows affected means a duplicate.
- **Same key, different body:** 422 `idempotency_key_reused`.
- **Same key, first request still running:** 409. Never let the second through because the first seems stuck.
- **Finished:** replay the stored status and body.
- Record the intent before calling an external service. A timeout means the outcome is unknown, not failed.
- Keep keys longer than the longest retry or replay path.
