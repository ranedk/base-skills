# SQLite drivers

Both drivers apply connection-string settings to every new connection. Check the driver's README for the version in `go.mod` before you rely on a parameter.

## modernc.org/sqlite (pure Go, no cgo)

Driver name: `sqlite`.

```go
import _ "modernc.org/sqlite"

const pragmas = "_pragma=journal_mode(WAL)" +
	"&_pragma=busy_timeout(5000)" +
	"&_pragma=foreign_keys(ON)" +
	"&_pragma=synchronous(NORMAL)"

writeDSN := "file:" + path + "?" + pragmas + "&_txlock=immediate"
readDSN := "file:" + path + "?" + pragmas + "&_pragma=query_only(ON)"

w, err := sql.Open("sqlite", writeDSN)
// ...
w.SetMaxOpenConns(1)
w.SetConnMaxLifetime(0)
w.SetConnMaxIdleTime(0)

r, err := sql.Open("sqlite", readDSN)
// ...
r.SetMaxOpenConns(max(4, runtime.NumCPU()))
```

Detect busy errors:

```go
import (
	"modernc.org/sqlite"
	sqlite3 "modernc.org/sqlite/lib"
)

var se *sqlite.Error
if errors.As(err, &se) {
	switch se.Code() {
	case sqlite3.SQLITE_BUSY_SNAPSHOT:
		// roll back, retry the whole transaction
	case sqlite3.SQLITE_BUSY:
		// retry the whole transaction with backoff
	}
}
```

`Code()` returns the extended code. Compare `se.Code()&0xff` with `SQLITE_BUSY` to match every busy variant.

## github.com/mattn/go-sqlite3 (cgo)

Driver name: `sqlite3`. Needs `CGO_ENABLED=1` and a C compiler at build time.

```go
import _ "github.com/mattn/go-sqlite3"

const params = "_journal_mode=WAL" +
	"&_busy_timeout=5000" +
	"&_foreign_keys=on" +
	"&_synchronous=NORMAL"

writeDSN := "file:" + path + "?" + params + "&_txlock=immediate"
readDSN := "file:" + path + "?" + params + "&_query_only=on"
```

Pool settings are the same as above.

Detect busy errors:

```go
import "github.com/mattn/go-sqlite3"

var se sqlite3.Error
if errors.As(err, &se) {
	switch {
	case se.ExtendedCode == sqlite3.ErrBusySnapshot:
		// roll back, retry the whole transaction
	case se.Code == sqlite3.ErrBusy:
		// retry the whole transaction with backoff
	}
}
```

## Retry helper

```go
func withWriteTx(ctx context.Context, w *sql.DB, fn func(*sql.Tx) error) error {
	var err error
	for attempt := range 3 {
		err = runTx(ctx, w, fn)
		if !isBusy(err) { // isBusy uses the driver checks above
			return err
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(time.Duration(20*(attempt+1)) * time.Millisecond):
		}
	}
	return fmt.Errorf("write retries exhausted: %w", err)
}

func runTx(ctx context.Context, w *sql.DB, fn func(*sql.Tx) error) error {
	tx, err := w.BeginTx(ctx, nil) // BEGIN IMMEDIATE through _txlock
	if err != nil {
		return fmt.Errorf("beginning write transaction: %w", err)
	}
	defer tx.Rollback()
	if err := fn(tx); err != nil {
		return err
	}
	if err := tx.Commit(); err != nil {
		return fmt.Errorf("committing write transaction: %w", err)
	}
	return nil
}
```

`fn` must have no side effects outside the transaction, because it can run more than once.

## Test helper

```go
func openTestDB(t *testing.T) (w, r *sql.DB) {
	t.Helper()
	path := filepath.Join(t.TempDir(), "test.db")
	w, r, err := Open(path) // the application's own open function
	if err != nil {
		t.Fatalf("setup: open db: %v", err)
	}
	t.Cleanup(func() { _ = r.Close(); _ = w.Close() })
	schema, err := os.ReadFile("../../db/schema.sql")
	if err != nil {
		t.Fatalf("setup: read schema: %v", err)
	}
	if _, err := w.Exec(string(schema)); err != nil {
		t.Fatalf("setup: apply schema: %v", err)
	}
	return w, r
}
```
