# Observability code

Needs Go 1.24 or later (`rand.Text`, `r.Pattern`). Tested with `-race`. Adapt the names to the project.

## Logger setup

```go
// NewLogger builds the process logger. format is "json" or "text".
func NewLogger(w io.Writer, format string, level *slog.LevelVar) *slog.Logger {
	opts := &slog.HandlerOptions{
		Level:       level,
		ReplaceAttr: redact,
	}
	var h slog.Handler
	if format == "text" {
		h = slog.NewTextHandler(w, opts)
	} else {
		h = slog.NewJSONHandler(w, opts)
	}
	return slog.New(h)
}

var secretKeys = map[string]bool{
	"password": true, "token": true, "authorization": true,
	"api_key": true, "secret": true, "cookie": true,
}

// redact is a second line of defense: it hides values of known secret keys.
func redact(_ []string, a slog.Attr) slog.Attr {
	if secretKeys[strings.ToLower(a.Key)] {
		return slog.String(a.Key, "[REDACTED]")
	}
	return a
}

// In main:
//
//	var level slog.LevelVar
//	if err := level.UnmarshalText([]byte(cfg.LogLevel)); err != nil { ... } // "debug", "info", "warn", "error"
//	logger := NewLogger(os.Stdout, cfg.LogFormat, &level)
//	slog.SetDefault(logger)
```

## Types that hold secrets

```go
type APIKey string

// LogValue keeps the key out of logs even when it is logged by mistake.
func (APIKey) LogValue() slog.Value { return slog.StringValue("[REDACTED]") }
```

## Request logging, request ID and panic recovery

```go
type ctxKey struct{}

// Logger returns the request-scoped logger, or the default one.
func Logger(ctx context.Context) *slog.Logger {
	if l, ok := ctx.Value(ctxKey{}).(*slog.Logger); ok {
		return l
	}
	return slog.Default()
}

type statusRecorder struct {
	http.ResponseWriter
	status int
	bytes  int
}

func (r *statusRecorder) WriteHeader(code int) {
	if r.status == 0 {
		r.status = code
	}
	r.ResponseWriter.WriteHeader(code)
}

func (r *statusRecorder) Write(b []byte) (int, error) {
	if r.status == 0 {
		r.status = http.StatusOK
	}
	n, err := r.ResponseWriter.Write(b)
	r.bytes += n
	return n, err
}

func (r *statusRecorder) Unwrap() http.ResponseWriter { return r.ResponseWriter }

// RequestLog wraps the whole router (an *http.ServeMux), so r.Pattern is set
// by the time next.ServeHTTP returns.
func RequestLog(base *slog.Logger, next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		id := r.Header.Get("X-Request-ID")
		if id == "" || len(id) > 64 {
			id = rand.Text() // crypto/rand, Go 1.24+
		}
		w.Header().Set("X-Request-ID", id)

		logger := base.With("request_id", id)
		r = r.WithContext(context.WithValue(r.Context(), ctxKey{}, logger))
		rec := &statusRecorder{ResponseWriter: w}

		defer func() {
			if p := recover(); p != nil {
				if p == http.ErrAbortHandler {
					panic(p)
				}
				logger.ErrorContext(r.Context(), "panic", "panic", p, "stack", string(debug.Stack()))
				if rec.status == 0 {
					http.Error(rec, "internal error", http.StatusInternalServerError)
				}
			}
			status := rec.status
			if status == 0 {
				status = http.StatusOK
			}
			level := slog.LevelInfo
			if status >= 500 {
				level = slog.LevelError
			}
			route := r.Pattern
			if route == "" {
				route = "unmatched"
			}
			logger.LogAttrs(r.Context(), level, "request",
				slog.String("method", r.Method),
				slog.String("route", route),
				slog.Int("status", status),
				slog.Int("bytes", rec.bytes),
				slog.Duration("duration", time.Since(start)),
			)
		}()
		next.ServeHTTP(rec, r)
	})
}
```

## Trace IDs in logs (only with OpenTelemetry)

Wrap the normal handler. Logs still go to stdout as before.

```go
import "go.opentelemetry.io/otel/trace"

type traceHandler struct{ slog.Handler }

func (h traceHandler) Handle(ctx context.Context, r slog.Record) error {
	if sc := trace.SpanContextFromContext(ctx); sc.IsValid() {
		r.AddAttrs(
			slog.String("trace_id", sc.TraceID().String()),
			slog.String("span_id", sc.SpanID().String()),
		)
	}
	return h.Handler.Handle(ctx, r)
}

func (h traceHandler) WithAttrs(as []slog.Attr) slog.Handler {
	return traceHandler{h.Handler.WithAttrs(as)}
}

func (h traceHandler) WithGroup(name string) slog.Handler {
	return traceHandler{h.Handler.WithGroup(name)}
}

// logger := slog.New(traceHandler{slog.NewJSONHandler(os.Stdout, opts)})
```

## Prometheus HTTP metrics (only when the project uses Prometheus)

```go
var (
	httpRequests = promauto.NewCounterVec(prometheus.CounterOpts{
		Name: "http_requests_total",
		Help: "HTTP requests by method, route and status.",
	}, []string{"method", "route", "status"})

	httpDuration = promauto.NewHistogramVec(prometheus.HistogramOpts{
		Name:    "http_request_duration_seconds",
		Help:    "HTTP request duration by method and route.",
		Buckets: prometheus.DefBuckets,
	}, []string{"method", "route"})
)

// Metrics goes inside RequestLog, around the router:
// RequestLog(logger, Metrics(mux)). A panic is counted as a 500 and passed
// on, so RequestLog still recovers and logs it.
func Metrics(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		rec := &statusRecorder{ResponseWriter: w}
		defer func() {
			p := recover()
			status := rec.status
			switch {
			case p != nil:
				status = http.StatusInternalServerError
			case status == 0:
				status = http.StatusOK
			}
			route := r.Pattern
			if route == "" {
				route = "unmatched"
			}
			httpRequests.WithLabelValues(r.Method, route, strconv.Itoa(status)).Inc()
			httpDuration.WithLabelValues(r.Method, route).Observe(time.Since(start).Seconds())
			if p != nil {
				panic(p)
			}
		}()
		next.ServeHTTP(rec, r)
	})
}
```

## Internal server for metrics and pprof

```go
import "net/http/pprof"

// InternalServer serves /metrics and, if enabled, pprof. Bind addr to
// 127.0.0.1 or an internal network only, for example "127.0.0.1:6060".
func InternalServer(addr string, enablePprof bool) *http.Server {
	mux := http.NewServeMux()
	mux.Handle("GET /metrics", promhttp.Handler())
	if enablePprof {
		mux.HandleFunc("/debug/pprof/", pprof.Index)
		mux.HandleFunc("/debug/pprof/cmdline", pprof.Cmdline)
		mux.HandleFunc("/debug/pprof/profile", pprof.Profile)
		mux.HandleFunc("/debug/pprof/symbol", pprof.Symbol)
		mux.HandleFunc("/debug/pprof/trace", pprof.Trace)
	}
	return &http.Server{Addr: addr, Handler: mux, ReadHeaderTimeout: 5 * time.Second}
}
```

Import `net/http/pprof` only in this file. Its `init` registers handlers on `http.DefaultServeMux`, so never serve `http.DefaultServeMux` on the public listener.

## Testing log output

```go
func TestRequestLog_RedactsAndRecordsRoute(t *testing.T) {
	var buf bytes.Buffer
	var level slog.LevelVar
	logger := NewLogger(&buf, "json", &level)

	mux := http.NewServeMux()
	mux.HandleFunc("GET /orders/{id}", func(w http.ResponseWriter, r *http.Request) {
		Logger(r.Context()).InfoContext(r.Context(), "order viewed", "token", "abc")
	})
	srv := RequestLog(logger, mux)

	srv.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodGet, "/orders/42", nil))

	var lines []map[string]any
	dec := json.NewDecoder(&buf)
	for dec.More() {
		var m map[string]any
		if err := dec.Decode(&m); err != nil {
			t.Fatalf("decode log line: %v", err)
		}
		lines = append(lines, m)
	}
	if got := lines[0]["token"]; got != "[REDACTED]" {
		t.Errorf("token = %v, want [REDACTED]", got)
	}
	if got := lines[1]["route"]; got != "GET /orders/{id}" {
		t.Errorf("route = %v, want GET /orders/{id}", got)
	}
}
```
