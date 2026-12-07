---
name: r-go-safety
description: Go correctness traps that cause panics or silent corruption - nil maps and interfaces, slice aliasing through append, integer truncation, float comparison, defer in loops, defensive copies and safe zero values. Use when writing or reviewing Go code for these, or when Go code panics on nil or corrupts shared slices.
---

# Go Safety

Mistakes that compile, pass a quick test, and fail later. Attacks are covered by `r-go-security`; goroutines by `r-go-concurrency`.

## Nil

- **Writing to a nil map panics.** Initialise maps in the constructor, or lazily in the method that writes. Reading a nil map is safe.
- **A typed nil in an interface is not nil.** Returning a nil `*T` as an `error` or other interface gives a non-nil value. Return a literal `nil`.
- **A nil channel blocks forever** on send and receive.
- **Type assertions:** use `v, ok := x.(T)`. A bare `x.(T)` panics on mismatch.
- Prefer generics over `any` when the set of types is known.

## Slices and maps

- **`append` can share the backing array.** After `b := append(a, x)`, writing to `b` may change `a` when `a` had spare capacity. Use `slices.Clone` or a full slice expression `a[:len(a):len(a)]` before appending to a slice you do not own.
- **A small subslice keeps the whole array alive.** Clone it before storing it long-term.
- **Return copies** of internal slices and maps from exported methods (`slices.Clone`, `maps.Clone`), or callers can change your state.
- **Map iteration order is random.** Sort keys when the order is visible: output, hashes, tests.
- Deleting map entries during `range` is safe. Removing slice elements during `range` is not; use `slices.DeleteFunc`.

## Numbers

- **Conversions truncate silently:** `int32(v)` wraps when `v` is out of range. Check bounds before converting values that come from input, files or the database.
- **Integer division by zero panics.** Check the divisor when it comes from data.
- **Do not compare floats with `==`.** Compare with a tolerance. For money, use integer minor units (cents) or a decimal type, never `float64`.

## Resources

- **`defer` runs when the function returns, not at the end of a loop iteration.** Move the loop body into a function so each file or row set closes on time.
- Check the error from `Close` on files you wrote to; it can report a failed write.

## Zero values and initialisation

- Design types so the zero value is usable (`sync.Mutex`, `bytes.Buffer`), or provide a constructor and make the zero value impossible to use by mistake.
- Lazy initialisation that may fail: `sync.OnceValues`, which keeps the error.

```go
type Store struct {
	open func() (*sql.DB, error)
}

func NewStore(dsn string) *Store {
	return &Store{open: sync.OnceValues(func() (*sql.DB, error) {
		return sql.Open("sqlite", dsn)
	})}
}
```

- Avoid `init()` with side effects. Use explicit constructors called from `main`.

## Linters

`go vet`, `staticcheck` and `golangci-lint` with `errcheck`, `forcetypeassert`, `nilerr` and `gosec` catch many of these. Run the project's lint command before finishing.
