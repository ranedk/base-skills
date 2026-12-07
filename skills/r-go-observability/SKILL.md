---
name: r-go-observability
description: Logging, metrics, tracing and profiling for Go services - slog setup, request logging, keeping secrets and personal data out of logs, Prometheus, OpenTelemetry trace IDs in logs, and safe pprof. Use when adding or reviewing logs, metrics, traces or profiling in Go, or when moving from zap, logrus or zerolog to slog.
---

# Go Observability

Good logs first. Add metrics, tracing or profiling only when the project already has them or the user asks. Do not add Prometheus, OpenTelemetry, Sentry, analytics or third-party `slog` handlers without asking. `references/code.md` has tested code for each section.

## Logging

- One logger, built in `main`: JSON in deployed environments, text locally, level from `LOG_LEVEL` through a `slog.LevelVar`. Libraries take a `*slog.Logger`; they never build one.
- Use the `*Context` functions so request and trace IDs reach every line.
- Message is a fixed lowercase phrase (`"order created"`); variables go in `snake_case` attributes (`"order_id", id`). Log tools group by message.
- `Warn` for problems the service handled (retry, fallback, slow query); `Error` for failures that need attention. Log errors once, where handled (`r-go-errors`).
- No log line per item in a loop; log once with a count.

## Secrets and personal data

Never log passwords, tokens, keys, cookies, `Authorization` headers, bodies or query arguments. Log user IDs, not emails or names.

- Types that hold secrets implement `LogValue()` returning a redacted value.
- The handler's `ReplaceAttr` redacts known keys (`password`, `token`, `authorization`) as a second defence.

## Request logging

One middleware around the router:

1. Request ID from `X-Request-ID`, or a new one; set on the response and in the context logger.
2. One line when the request ends: method, `r.Pattern` (never the raw path or query string), status, size, duration. `Error` for 5xx, `Info` otherwise.
3. Recover panics: log with the stack, return 500.

## Metrics (Prometheus)

- Per route: `http_requests_total` by `method`, `route`, `status`, and a histogram `http_request_duration_seconds` by `method`, `route`.
- Label values come from small fixed sets. Never user IDs, raw paths or error text.
- The metrics middleware sits inside the request-log middleware and counts a panic as a 500 before re-panicking.
- Serve `/metrics` on an internal listener.

## Tracing (OpenTelemetry)

- `TracerProvider` in `main`, exporter and sampling from configuration, shut down on exit. `otelhttp` for servers and clients. Spans for external calls and major units of work, not every function.
- Trace IDs go into logs through a small wrapper handler that reads the span from the context. **Do not use `otelslog.NewHandler` as the main handler:** it sends logs only to the OpenTelemetry log pipeline and drops them all when none is configured.

## Profiling

`net/http/pprof` only on a separate listener bound to `127.0.0.1` or an internal network, turned on by configuration. Never on the public router.

## Moving from another logger

Ask before migrating from `zap`, `logrus` or `zerolog`. Then migrate package by package and remove the old dependency; never leave two loggers.

## Tests

Build the logger on a `bytes.Buffer` with the JSON handler and decode the lines. Check only lines that are behaviour, such as an audit record or a redacted secret.
