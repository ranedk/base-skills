---
name: r-go-testing
description: Write a small set of relevant Go tests after the code works, and fix flaky, slow or duplicate tests. Use after implementing a feature or fixing a bug, when asked to add, review or fix tests, when tests are flaky or fail in CI but pass locally, or when many tests fail for one cause. Picks tests by risk, gives each one a single reason to fail, and never aims at coverage.
---

# Go Testing

Write tests after the implementation works. Each test catches a real risk, and one defect turns exactly one test red. Coverage and test count are not goals; do not report them.

Database tests follow `r-go-postgres` or `r-go-sqlite`.

## 1. Choose what to test

List the behaviors the change adds or alters at the public API: inputs, results, returned errors, state left behind. Test in this order of risk:

1. Loss or corruption of data, money or access
2. Branching, parsing, calculation, state changes, concurrency
3. Edges: empty, zero, one, the limit, one past it, invalid input
4. Error paths a caller must handle
5. Anything that broke before

Do not test code with no logic of its own, the standard library, or unexported functions directly.

Before writing, state the list: one line per test, saying what it catches. For a small change, write the tests in the same reply. For a large change, wait for the user to agree.

## 2. One defect, one failing test

- **Check before you add.** If a test already covers the behavior, extend it or its table.
- **One behavior per test.** Do not re-check in one test what another proves.
- **Table rows differ in kind:** empty, normal, at the limit, invalid. Two rows on the same path are one too many.
- **Setup fails once:** `t.Fatalf("setup: open db: %v", err)`, not 20 failed assertions.
- **Layers do not repeat.** A unit test proves the calculation; the integration test proves the wiring with one case.

## 3. Write the test

- Use `package foo_test` so tests use the public API. Use `package foo` only when a test needs unexported code.
- One test file per source file (`order.go` → `order_test.go`), tests in the same order as the code.
- Name the behavior: `TestCheckout_RejectsExpiredCard`, and subtests `t.Run("rejects expired card", ...)`.
- Expected values are literals from the spec or a worked example: `want := 1500`, never `want := a * b`.
- Failure message: `ParseAmount(%q) = %d, want %d`. `t.Fatalf` when the test cannot go on, `t.Errorf` otherwise.
- Mark helpers with `t.Helper()`. Use `t.Cleanup`, `t.TempDir()`, `t.Setenv` and `t.Context()`.

```go
func TestParseAmount(t *testing.T) {
	tests := []struct {
		name    string
		in      string
		want    int64
		wantErr error
	}{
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

Use a table only when the cases share setup and checks. With `testify`, create `assert.New(t)` inside each `t.Run` from the subtest's `t`; one built from the parent reports subtest failures against the parent. Do not use `testify/mock` or `suite`, and do not scaffold tests with `gotests`.

## 4. Fakes only for what you do not own

- Do not mock your own packages. Test through real implementations.
- For an external service (payments, email, a third-party API), define a small interface where it is used and write a hand-made fake that records what it got and returns set values. For HTTP clients, prefer `httptest.NewServer`.
- Check the outcome, not that a fake was called, unless sending the call is the behavior.
- Inject the clock, randomness and ID generators.
- Tests that need a database use the one named under `Test database` in the project's `AGENTS.md`. If the line is missing, ask the user (an existing test database, a container, or a temporary SQLite file) and add the answer there.

## 5. Time, concurrency and races

- Never wait with `time.Sleep`. For timers, tickers, timeouts and deadlines, use `testing/synctest` (Go 1.25+): time is fake and jumps when every goroutine is blocked. Call `synctest.Wait()` before checking state.
- `t.Parallel()` in tests that share no state; not with `t.Setenv` or globals.
- Run `go test -race ./...`. Packages that start goroutines use `goleak.VerifyTestMain(m)` in `TestMain`.

```go
func TestRetryGivesUpAfterTimeout(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		ctx, cancel := context.WithTimeout(t.Context(), 5*time.Second)
		defer cancel()
		if err := RetryUntil(ctx, alwaysBusy); !errors.Is(err, context.DeadlineExceeded) {
			t.Fatalf("RetryUntil() error = %v, want DeadlineExceeded", err)
		}
	})
}
```

## 6. Other kinds of test

- **HTTP handlers:** `httptest.NewRecorder` and `httptest.NewRequestWithContext`. Serve through the router when routing or middleware is part of the behavior.
- **Fuzzing:** for parsers and untrusted input. Check properties (no panic, round trip). Commit inputs it finds in `testdata/fuzz/`.
- **Examples:** `ExampleXxx` with `// Output:` for public APIs that callers copy.
- **Benchmarks:** only to answer a performance question. `b.Loop()`, compared with `benchstat`.

## 7. Prove each test can fail

- **Bug fix:** run the test without the fix and see it fail, then with it.
- **New behavior:** break the code for a moment (flip a condition, return early). Exactly this test must fail, with a clear message. Restore the code.

## 8. Remove tests that add no signal

When you touch a test file, delete or merge tests that duplicate another's reason to fail, pass by construction, break on refactors that keep behavior, or are flaky. A flaky test is a bug: reproduce with `go test -run TestName -count=200 -race -shuffle=on`, then fix the cause. Never add retries or longer sleeps.

## Report

End with: each test added or changed and what defect it catches, what you chose not to test and why, and tests removed or merged.
