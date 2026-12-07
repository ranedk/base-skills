---
name: r-go-concurrency
description: Go concurrency - goroutine lifetime and leaks, channels and select, mutexes, atomics, errgroup, singleflight, worker pools and pipelines. Use when writing or reviewing Go code that starts goroutines, shares state between them, or chooses between channels and locks.
---

# Go Concurrency

Add concurrency only when it solves a measured problem. Sequential code is easier to get right.

## Every goroutine has an owner and an exit

Before `go`, answer three questions: how does it stop, who tells it to stop, and who waits for it. Pass `ctx` and select on `ctx.Done()` in every loop and blocking send or receive.

```go
g, ctx := errgroup.WithContext(ctx)
g.SetLimit(8)
for _, item := range items {
	g.Go(func() error { return process(ctx, item) })
}
if err := g.Wait(); err != nil {
	return fmt.Errorf("processing items: %w", err)
}
```

| Need | Use |
| --- | --- |
| Run tasks, return the first error, cancel the rest | `errgroup.WithContext` |
| Bound the number of goroutines | `errgroup.SetLimit(n)`, or a buffered channel as a semaphore |
| Wait for tasks that cannot fail | `sync.WaitGroup`; `wg.Go(func(){...})` in Go 1.25+ |
| Deduplicate concurrent calls for the same key | `x/sync/singleflight` |
| One-time lazy initialisation | `sync.OnceValue` / `sync.OnceValues` (Go 1.21+) |

With a plain `WaitGroup` before Go 1.25, call `wg.Add` before `go`, never inside the goroutine.

A long-running goroutine you start (worker, consumer) recovers panics, logs them and stops or restarts cleanly. Short-lived tasks in an `errgroup` turn panics into errors only if the code does so explicitly.

## Channels or locks

| Situation | Use |
| --- | --- |
| Hand work or results from one goroutine to another | Channel |
| Protect fields of a struct | `sync.Mutex`; `sync.RWMutex` only when reads clearly dominate |
| A counter or flag | `atomic.Int64`, `atomic.Bool` |
| A map read far more than written, with stable keys | `sync.Map`; otherwise a mutex and a map |

Channel rules:

- Only the sender closes a channel, and only when the receiver needs to know no more values come.
- Give channel parameters a direction: `chan<- T`, `<-chan T`.
- Use unbuffered channels unless a buffer size has a reason you can state.
- Send values, not pointers to data the sender keeps changing.
- A nil channel blocks forever; use that on purpose in `select` to turn off a case.

Lock rules:

- Keep critical sections short. Never hold a lock during I/O, a channel operation or a call to unknown code.
- Never upgrade an `RLock` to a `Lock`; it deadlocks.
- Put the mutex next to the fields it guards, and do not copy a struct that contains one.

## Pipelines and worker pools

Each stage takes `ctx` and an input `<-chan T`, returns an output `<-chan U`, closes its output when its input is drained, and stops on `ctx.Done()`. For a fixed set of items, prefer `errgroup.SetLimit` over a hand-written pool. For in-process transforms without concurrency, use a loop or an `iter.Seq` instead of channels.

## Timers

`time.After` in a long-running loop allocates a timer each time. Create one `time.NewTimer` or `time.NewTicker`, `Reset` it, and `Stop` it on exit.

## Checking it

- `go test -race ./...` locally and in CI.
- `goleak.VerifyTestMain(m)` in packages that start goroutines.
- `testing/synctest` for code with timers and timeouts (see `r-go-testing`).
- A goroutine dump (`/debug/pprof/goroutine?debug=2`) shows leaks in a running service.
