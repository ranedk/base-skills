# pgx details

## Pool

```go
cfg, err := pgxpool.ParseConfig(os.Getenv("DATABASE_URL"))
if err != nil {
	return nil, fmt.Errorf("parsing database url: %w", err)
}
cfg.MaxConns = 10                       // start here; raise only with evidence
cfg.MinConns = 2
cfg.MaxConnLifetime = 30 * time.Minute  // recycle after failover or DNS change
cfg.MaxConnIdleTime = 5 * time.Minute
cfg.ConnConfig.Tracer = &slowQueryTracer{threshold: 200 * time.Millisecond}

pool, err := pgxpool.NewWithConfig(ctx, cfg)
if err != nil {
	return nil, fmt.Errorf("creating pool: %w", err)
}
if err := pool.Ping(ctx); err != nil {
	return nil, fmt.Errorf("pinging database: %w", err)
}
```

The total of `MaxConns` across all running instances must stay below the server's `max_connections`, with room for admin connections. On Supabase, the limit depends on the plan.

Watch `pool.Stat()`: if `EmptyAcquireCount` keeps rising, requests wait for connections. Fix slow queries first, then raise `MaxConns`.

## Supabase and other poolers

Supabase gives two kinds of connection string:

- **Direct or session mode**: works like plain Postgres. Use it for long-running services when the connection limit allows.
- **Transaction mode** (port 6543): a connection is shared between clients after each transaction. Session state does not survive: `SET`, advisory locks, `LISTEN` and, on many poolers, prepared statements.

If prepared statements fail behind a transaction-mode pooler, add `default_query_exec_mode=exec` (or `simple_protocol`) to the connection string. Check the current Supabase documentation for what its pooler supports.

## Slow-query tracer

```go
type slowQueryTracer struct{ threshold time.Duration }

type traceKey struct{}

type traceData struct {
	sql   string
	start time.Time
}

func (t *slowQueryTracer) TraceQueryStart(ctx context.Context, _ *pgx.Conn, d pgx.TraceQueryStartData) context.Context {
	return context.WithValue(ctx, traceKey{}, traceData{sql: d.SQL, start: time.Now()})
}

func (t *slowQueryTracer) TraceQueryEnd(ctx context.Context, _ *pgx.Conn, d pgx.TraceQueryEndData) {
	td, ok := ctx.Value(traceKey{}).(traceData)
	if !ok {
		return
	}
	elapsed := time.Since(td.start)
	switch {
	case d.Err != nil && !errors.Is(d.Err, pgx.ErrNoRows):
		slog.WarnContext(ctx, "query failed", "sql", td.sql, "duration", elapsed, "error", d.Err)
	case elapsed > t.threshold:
		slog.WarnContext(ctx, "slow query", "sql", td.sql, "duration", elapsed)
	}
	// Never log d.Args or the start data's Args: they can hold personal data.
}
```

## Retry on serialization failure or deadlock

```go
func withRetry(ctx context.Context, pool *pgxpool.Pool, opts pgx.TxOptions, fn func(pgx.Tx) error) error {
	var err error
	for attempt := range 3 {
		err = pgx.BeginTxFunc(ctx, pool, opts, fn)
		var pgErr *pgconn.PgError
		if !errors.As(err, &pgErr) || (pgErr.Code != "40001" && pgErr.Code != "40P01") {
			return err
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(time.Duration(10*(attempt+1)) * time.Millisecond):
		}
	}
	return fmt.Errorf("transaction retries exhausted: %w", err)
}
```

`fn` must have no side effects outside the transaction, because it can run more than once.

## Test database with testcontainers-go

```go
func newTestPool(t *testing.T) *pgxpool.Pool {
	t.Helper()
	ctx := context.Background()
	ctr, err := postgres.Run(ctx, "postgres:17-alpine",
		postgres.WithDatabase("test"),
		postgres.WithInitScripts("../../db/schema.sql"),
		postgres.BasicWaitStrategies(),
	)
	if err != nil {
		t.Fatalf("setup: start postgres: %v", err)
	}
	t.Cleanup(func() { _ = ctr.Terminate(ctx) })

	dsn, err := ctr.ConnectionString(ctx, "sslmode=disable")
	if err != nil {
		t.Fatalf("setup: connection string: %v", err)
	}
	pool, err := pgxpool.New(ctx, dsn)
	if err != nil {
		t.Fatalf("setup: open pool: %v", err)
	}
	t.Cleanup(pool.Close)
	return pool
}
```

Start one container per package with `TestMain` when tests are many. Starting one per test is slow.
