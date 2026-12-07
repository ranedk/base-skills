---
name: r-golang-testing
description: Go mechanics for writing tests - file layout, table-driven subtests, t.Parallel, testify scope, fakes for external services, synctest for time, goleak, -race, fuzzing, httptest, examples and benchmarks. Use when writing, reviewing or fixing Go tests, or when a Go test is flaky or slow. What to test comes from r-writing-tests.
---

# Go Testing

How to write tests in Go. This skill covers mechanics only:

- **What to test**, and how many tests: follow `r-writing-tests`. Do not generate one test per function, and do not use `gotests` or other scaffolding tools.
- **Database tests**: follow `r-golang-postgres` or `r-golang-sqlite`. They use a real database, never a mock.

## Files and names

- One test file per source file: `order.go` → `order_test.go`. Never name a test file after a function.
- Put test functions in the same order as the functions they test.
- Use `package foo_test` (black-box) by default, so tests use only the public API. Use `package foo` only when a test truly needs unexported code.
- Names: `TestParse`, `TestOrder_Cancel` for a method, then a subtest name that says the behaviour: `t.Run("rejects expired card", ...)`.
- Test data files go in `testdata/`. The Go tool ignores that folder when it builds.

## Table-driven tests

Use a table when several cases exercise the same code path with different inputs. Each row needs a `name`, and each row must cover a different kind of input (see `r-writing-tests`).

```go
func TestParseAmount(t *testing.T) {
	tests := []struct {
		name    string
		in      string
		want    int64
		wantErr error
	}{
		{name: "whole number", in: "12", want: 1200},
		{name: "two decimals", in: "12.34", want: 1234},
		{name: "empty", in: "", wantErr: ErrEmpty},
		{name: "three decimals", in: "1.234", wantErr: ErrPrecision},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Parallel()
			got, err := ParseAmount(tt.in)
			if !errors.Is(err, tt.wantErr) {
				t.Fatalf("ParseAmount(%q) error = %v, want %v", tt.in, err, tt.wantErr)
			}
			if got != tt.want {
				t.Errorf("ParseAmount(%q) = %d, want %d", tt.in, got, tt.want)
			}
		})
	}
}
```

- Write the failure message as `Func(input) = got, want want`.
- Use `t.Fatalf` when the rest of the test cannot run, and `t.Errorf` to report and continue.
- Do not use a table for cases that need different setup or different checks. Write separate tests.

## Assertions

The standard library is enough. If the project already uses `testify`:

- Use `require` for checks the rest of the test depends on, and `assert` for the rest.
- Create `assert.New(t)` or `require.New(t)` **inside** each `t.Run`, from the subtest's `t`. One created from the parent `t` reports a subtest failure against the parent, and the failing subtest shows PASS.
- Do not use `testify/mock` or `suite`.

## Helpers and setup

- Mark helpers with `t.Helper()`, so failures point at the caller.
- Use `t.Cleanup` for teardown, not `defer` in a helper.
- Use `t.TempDir()` for files, `t.Setenv` for environment variables, and `t.Context()` (Go 1.24+) for a context that is cancelled when the test ends.
- Setup that fails stops with one clear message: `t.Fatalf("setup: start server: %v", err)`.

## Fakes, not mocks

- Do not mock your own packages. Test through them with real implementations.
- For an external service you do not own (payment provider, email, a third-party API), define a small interface where it is used and write a hand-made fake: a struct that records what it received and returns set values. Check the outcome of the code under test, and what the fake received only when sending it is the behaviour.
- For HTTP clients, prefer a real `httptest.NewServer` that returns fixed responses over a fake interface.
- Inject the clock, random sources and ID generators.

## Parallel tests and races

- Call `t.Parallel()` in tests and subtests that share no state. Do not call it in tests that use `t.Setenv` or change globals.
- Run `go test -race ./...` locally and in CI.
- Packages that start goroutines use `goleak`:

```go
func TestMain(m *testing.M) {
	goleak.VerifyTestMain(m)
}
```

## Time and concurrency

Never wait with `time.Sleep` in a test. For code that uses timers, tickers, timeouts or `context` deadlines, use `testing/synctest` (Go 1.25+). Inside the bubble, time is fake and jumps forward only when every goroutine is blocked.

```go
func TestRetryGivesUpAfterTimeout(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		ctx, cancel := context.WithTimeout(t.Context(), 5*time.Second)
		defer cancel()

		err := RetryUntil(ctx, func() error { return errBusy })
		if !errors.Is(err, context.DeadlineExceeded) {
			t.Fatalf("RetryUntil() error = %v, want DeadlineExceeded", err)
		}
	})
}
```

Call `synctest.Wait()` to let every goroutine in the bubble reach a blocking point before you check state. Do not use the Go 1.24 `synctest.Run` API.

## HTTP handlers

Test a handler with `httptest.NewRecorder` and a request built with `httptest.NewRequestWithContext`. Check the status code, the important headers and the decoded body. Test the whole router (`mux.ServeHTTP`) when routing or middleware is part of the behaviour.

## Fuzzing

Fuzz parsers, decoders and anything that takes untrusted input. Check properties that must always hold: no panic, a round trip gives the input back, output stays valid.

```go
func FuzzParseAmount(f *testing.F) {
	f.Add("12.34")
	f.Add("")
	f.Fuzz(func(t *testing.T, in string) {
		v, err := ParseAmount(in)
		if err != nil {
			return
		}
		if back, err := ParseAmount(FormatAmount(v)); err != nil || back != v {
			t.Fatalf("round trip %q -> %d -> %d, %v", in, v, back, err)
		}
	})
}
```

Commit failing inputs that the fuzzer finds in `testdata/fuzz/`. They then run as normal tests.

## Examples and benchmarks

- Write `ExampleXxx` functions with an `// Output:` comment for public APIs that callers copy. `go test` checks the output.
- Write a benchmark only to answer a performance question. Use `b.Loop()` (Go 1.24+) and `b.Run` for each variant. Compare results with `benchstat`, never from a single run.

## Commands

```bash
go test ./...                       # all tests
go test -run 'TestParseAmount/empty' ./internal/money
go test -race ./...                 # race detector
go test -count=1 ./...              # skip the test cache
go test -shuffle=on ./...           # find order dependence
go test -fuzz=FuzzParseAmount -fuzztime=30s ./internal/money
go test -bench=. -benchmem ./internal/money
go test -coverprofile=c.out ./... && go tool cover -html=c.out   # find untested lines; not a target
```

## Flaky tests

A flaky test is a bug. Reproduce it with `go test -run TestName -count=200 -race`, and add `-shuffle=on` to find order dependence. Common causes are shared state, real time, map iteration order and goroutines that outlive the test. Fix the cause. Do not add retries or longer sleeps.
