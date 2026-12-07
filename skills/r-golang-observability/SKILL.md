---
name: r-golang-observability
description: Logging, metrics, tracing and profiling for Go services - slog setup and levels, request logging, keeping personal data out of logs, Prometheus basics, optional OpenTelemetry tracing with trace IDs in logs, and safe pprof. Use when adding or reviewing logs, metrics, traces or profiling in Go, or when moving from zap, logrus or zerolog to slog.
---

# Go Observability

Instrument what the task needs, and no more. A small service needs good logs first. Add metrics, tracing or profiling when the project already has them or the user asks.

- **Dependencies:** use `log/slog` from the standard library. Do not add Prometheus, OpenTelemetry, Sentry, product analytics or third-party `slog` handlers without asking the user. If the project already uses one, follow its setup.
- **Errors:** follow `r-golang-error-handling`. Log an error once, where it is handled, not at every layer that returns it.
- **Out of scope:** product analytics and user tracking, dashboards and alert rules. Help with them only when asked.

`references/code.md` has tested code for every section below.

## Logging

Set up one logger in `main`, and pass it in or set it as the default with `slog.SetDefault`. Libraries take a `*slog.Logger` or use `slog.Default()`. They never create their own.

- **Format:** JSON (`slog.NewJSONHandler`) in deployed environments, text (`slog.NewTextHandler`) for local development. Choose it from configuration.
- **Level:** from configuration (`LOG_LEVEL`), through a `slog.LevelVar` so it can change at run time.
- **Context:** use the `*Context` functions (`slog.InfoContext(ctx, ...)`), so request IDs and trace IDs reach every line.
- **Message:** a fixed, lowercase phrase: `"order created"`. Put every variable in attributes: `"order_id", id`. Never build the message with `fmt.Sprintf`. Log tools group lines by message.
- **Keys:** `snake_case`, the same name for the same thing everywhere: `user_id`, `order_id`, `duration`, `error`.
- **Groups:** use `logger.With(...)` for attributes that every line in a component needs, such as `"component", "billing"`.

| Level | Use for |
| --- | --- |
| `Debug` | Detail for development. Off in production by default. |
| `Info` | Normal events worth a record: start-up, shutdown, a job finished, a state change |
| `Warn` | Something wrong that the service handled: a retry, a fallback, a slow query |
| `Error` | A failure that needs attention: a request failed with a 5xx, a job failed |

Do not log in a loop for each item. Log once with a count.

## Personal data and secrets

Never log passwords, tokens, API keys, session cookies, `Authorization` headers, full request or response bodies, or query arguments. Log user IDs, not email addresses or names.

- Give types that hold secrets a `LogValue()` method that returns a redacted value, so they are safe even when logged by mistake.
- Use the handler's `ReplaceAttr` to redact known keys (`password`, `token`, `authorization`) as a second line of defence.

## Request logging

Wrap the router with one middleware that, for each request:

1. Takes the request ID from `X-Request-ID`, or creates one, and adds it to the response header and to the logger in the context.
2. Records the method, the route pattern (`r.Pattern`, Go 1.23+), the status code, the response size and the duration.
3. Logs one line when the request ends: `Info` for 2xx to 4xx, `Error` for 5xx. Log a 4xx at `Warn` only when it signals a problem, such as many 401s.

Log the route pattern (`/orders/{id}`), not the raw path, and never the query string.

Recover panics in the same middleware: log at `Error` with the stack, and return 500.

## Metrics

Use Prometheus only if the project already does, or the user asks. Then:

- For each HTTP route: a counter of requests by `method`, `route` and `status`, and a histogram of duration in seconds by `method` and `route`.
- Use a histogram for durations, not a summary.
- Label values must come from a small, fixed set: method, route pattern, status code, outcome. Never use user IDs, raw paths, email addresses or error messages as label values.
- Names: `snake_case` with the unit at the end: `http_request_duration_seconds`, `jobs_processed_total`.
- Serve `/metrics` on an internal port, not on the public listener.
- Register metrics once, at start-up. Do not create them per request.

## Tracing

Add OpenTelemetry only when the project already uses it or the user asks, usually when requests cross several services.

- Set up the `TracerProvider` in `main`, with the exporter and sampling from configuration. Shut it down on exit.
- Use `otelhttp` for HTTP servers and clients. Start a span for each external call and each important unit of work, not for every function.
- On failure, call `span.RecordError(err)` and `span.SetStatus(codes.Error, ...)`.
- Put trace IDs in logs with a small handler that reads the span from the context. **Do not** replace the default handler with `otelslog.NewHandler`: it sends records only to the OpenTelemetry log pipeline, and with no `LoggerProvider` configured, every log line is lost.

## Profiling

- Serve `net/http/pprof` on a separate listener bound to `127.0.0.1` or an internal network, turned on by configuration. Never register it on the public router.
- Continuous profiling (Pyroscope and similar) only when the user asks.

## Database and slow operations

Log slow queries and lock waits as `Warn`, with the SQL text and the duration and without the arguments. `r-golang-postgres` and `r-golang-sqlite` show where to hook this in.

## Moving from another logger

If the project uses `zap`, `logrus` or `zerolog`, ask before you migrate. To migrate, set up `slog` in `main`, replace call sites package by package, then remove the old dependency. Do not keep two loggers writing different formats.

## Tests

To test logging, build the logger on a `bytes.Buffer` with `slog.NewJSONHandler`, run the code, and decode the lines. Check only lines that are part of the behaviour, such as an audit record or a redacted secret. Do not check every log line.
