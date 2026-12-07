---
name: r-go-debugging
description: Diagnose hard bugs and performance regressions in Go services. Use when the user says "diagnose" or "debug this", or reports something broken, panicking, failing, flaky, leaking or slow.
---

# Go Debugging

Redact secrets in every command and output you show (`<REDACTED>`). Keep credentials in environment variables.

## 1. Build a loop that goes red

Do not form theories before this exists. You need **one command**, already run once with its output shown, that is red on this bug, gives the same verdict each run, takes seconds, and runs without a human.

In order of preference:

1. A failing `go test -run TestX ./pkg` at the seam that reaches the bug, against a real database where the bug involves one.
2. A `curl` script against the service running locally.
3. A replayed request or payload saved to `testdata/` and fed to the handler with `httptest`.
4. A fuzz test (`go test -fuzz`) when the output is "sometimes wrong".
5. `git bisect run <script>` when a known good commit exists.
6. A differential run: same input through the old and new version, diff the output.

For flaky bugs, raise the reproduction rate: `go test -run TestX -count=500 -race -shuffle=on`, `-cpu=1,4,8`, more load. 1% is not debuggable; 50% is.

If no loop is possible, stop and say what you tried. Ask for access to an environment that reproduces it, a redacted log or dump, or permission to add temporary logging.

## 2. Reproduce and minimize

Confirm the loop shows the symptom the user described, not a nearby one. Then cut inputs, data and steps one at a time until every remaining part is needed for it to go red.

## 3. Hypothesize

Write 3-5 ranked hypotheses, each with a prediction: "If X is the cause, changing Y makes it disappear." Show the list to the user before testing; they may know which to rule out. Do not wait if they are away.

## 4. Instrument

Each probe tests one prediction; change one thing at a time.

- **Debugger:** `dlv test ./pkg -- -test.run TestX`, or `dlv attach` to a running process.
- **Logs:** tag every temporary line with a unique prefix such as `[DEBUG-a4f2]` so one grep removes them all.
- **Races:** `-race` output names both goroutines and lines; start there.
- **Panics:** read the first goroutine in the trace; `GOTRACEBACK=all` shows the others.
- **Hangs and leaks:** `/debug/pprof/goroutine?debug=2` or `SIGQUIT` shows where every goroutine is blocked.
- **Slow or memory growth:** measure before changing anything. `go test -bench . -cpuprofile cpu.out -memprofile mem.out`, or `/debug/pprof/profile` and `/heap` from the internal listener; read with `go tool pprof`. For trace-level latency, `go tool trace`.
- **Database:** `EXPLAIN (ANALYZE, BUFFERS)` in Postgres, `EXPLAIN QUERY PLAN` in SQLite, and `pool.Stat()` for waits on connections.

## 5. Fix with a regression test

Turn the minimized repro into a test at a seam where the real bug pattern occurs. Watch it fail, fix, watch it pass, then rerun the original loop. If no such seam exists, say so: the design is preventing the bug from being locked down.

## 6. Clean up

- Original loop no longer reproduces; regression test passes
- No `[DEBUG-` lines left (`grep -rn '\[DEBUG-'`)
- Throwaway harnesses deleted
- The confirmed cause stated in the commit message
