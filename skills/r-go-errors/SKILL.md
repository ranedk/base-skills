---
name: r-go-errors
description: Go error handling - creating, wrapping, matching and logging errors, sentinel and custom error types, errors.Join, panic and recover. Use when writing, reviewing or fixing code that creates, returns, checks or logs errors in Go.
---

# Go Errors

Use the standard library (`errors`, `fmt`, `log/slog`). Add an error library such as `samber/oops` only if the project already uses one.

## Rules

1. **Check every error.** Never discard one with `_` unless a comment says why it cannot fail or does not matter.
2. **Wrap with context:** `fmt.Errorf("charging card: %w", err)`. The prefix says what this function was doing, in lowercase, without "failed to" or a trailing period. Chains read as `creating order: charging card: connection refused`.
3. **Log or return, never both.** Log once, where the error is handled: the HTTP handler, the job runner, `main`. Everywhere else, return it.
4. **Match with `errors.Is` and `errors.As`**, never `==` or a bare type assertion, because wrapping breaks those. In Go 1.26+, `errors.AsType[*T](err)` is shorter.
5. **Keep messages stable.** Put IDs, paths and counts in log attributes, not in the error text that log tools group by: `slog.Error("csv parse failed", "error", err, "line", n)`.
6. **Do not show internal errors to users.** Map them to a safe message and status at the edge, and log the detail.

## Choosing an error

| Caller needs to | Use |
| --- | --- |
| Check for a known condition | Sentinel: `var ErrNotFound = errors.New("not found")` |
| Read fields from the error | Custom type with `Error()`, and `Unwrap()` if it wraps |
| Only report it | `fmt.Errorf` with `%w` |
| Report several independent failures | `errors.Join(errs...)`; it returns nil for no errors |

```go
type ValidationError struct {
	Field, Reason string
}

func (e *ValidationError) Error() string { return e.Field + ": " + e.Reason }

var ve *ValidationError
if errors.As(err, &ve) {
	// respond 422 with ve.Field
}
```

Return `nil` explicitly from a function whose result type is `error`. Returning a nil `*ValidationError` gives a non-nil `error`.

## %w or %v

Use `%w` inside the module so callers can match the cause. Use `%v` at a package API boundary when callers must not depend on the underlying error, such as a driver error leaking from a repository.

## Panic and recover

- Panic only for programmer errors and broken invariants: a nil dependency at start-up, an impossible `switch` case, a `MustCompile` on a constant.
- Never panic for expected failures: bad input, a missing row, a timeout.
- Recover at goroutine boundaries you own (HTTP middleware, worker loops), log with the stack, and turn it into an error or a 500. A panic in a goroutine you started without a recover kills the process.

## Review checklist

- No `_` on an error, and no `if err != nil { return err }` without context where the call site is not obvious
- No log-and-return pairs
- `errors.Is`/`As` instead of `==` and type assertions
- No variable data in error strings that end up as log messages
- No panics for expected conditions
