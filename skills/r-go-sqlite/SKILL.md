---
name: r-go-sqlite
description: Go with SQLite through database/sql. Use when writing, reviewing or debugging SQLite queries, connection setup, transactions, the schema file, backups or database tests in Go, or when SQLITE_BUSY or "database is locked" appears. Never writes migrations unless the user asks.
---

# Go with SQLite

Hand-written SQL through `database/sql`; no ORM. Errors follow `r-go-errors`, tests follow `r-go-testing`.

SQLite allows one writer at a time. Most rules here make writers wait in Go instead of failing with `SQLITE_BUSY`.

## Schema

- **Development:** no migrations. The schema is one file, such as `db/schema.sql`, applied by code. To change it, edit the file and rebuild the development database.
- **Deployment** (a Django `migrations/` folder exists): Django models own the schema. The Go service uses the tables and does not own them.
- **Before any schema change, ask: "Does this change need a migration?"** Only if the user says yes, change the Django model and run `python manage.py makemigrations`. Never write or edit a migration by hand, and never run one against a shared or production database.
- In the development schema, make tables `STRICT` so columns reject wrong types. Django does not create `STRICT` tables.
- Index every foreign key, `NOT NULL` unless NULL means something, `CHECK` and `UNIQUE` for rules the data must keep.
- Views, triggers, generated columns, partial indexes and JSON functions are allowed. Keep them in the schema file.

## Connecting: two pools on one file

| Pool | `SetMaxOpenConns` | Transactions | Use for |
| --- | --- | --- | --- |
| Write | `1`, never recycled | `BEGIN IMMEDIATE` (`_txlock=immediate`) | Every write, and any transaction that might write |
| Read | `max(4, runtime.NumCPU())` | Deferred, `query_only` on | Reads only |

Settings go in the connection string, because a `PRAGMA` sent through a pool reaches only one connection:

| Setting | Value | Why |
| --- | --- | --- |
| `journal_mode` | `WAL` | Readers do not block the writer |
| `busy_timeout` | `5000` | Wait for a lock instead of failing at once |
| `foreign_keys` | `ON` | Off by default, per connection |
| `synchronous` | `NORMAL` | Safe in WAL; a power loss can lose the last commits. `FULL` if it must not. |

Connection strings for `modernc.org/sqlite` (no cgo, preferred for new projects) and `mattn/go-sqlite3` (where a project already uses it) are in `references/drivers.md`.

## Queries

- Values only as parameters (`?`). A dynamic column or sort order maps input to a fixed allow-list.
- `defer rows.Close()` and a `rows.Err()` check; an open `rows` holds a connection.
- `errors.Is(err, sql.ErrNoRows)` becomes a domain `ErrNotFound`. `sql.Null[T]` or pointers for nullable columns.
- Keyset pagination, not `OFFSET`.
- Bulk inserts: one transaction around many inserts with a prepared statement. One transaction per row is very slow.

## Transactions

- Never start a transaction on the read pool and then write in it. In WAL the upgrade can fail with `SQLITE_BUSY_SNAPSHOT`, which waiting does not fix.
- `defer tx.Rollback()` on the line after `BeginTx`.
- Write transactions take milliseconds: no calls to other services or file reads inside. Every other writer waits.
- On `SQLITE_BUSY` after the timeout, or `SQLITE_BUSY_SNAPSHOT`, roll back and retry the whole transaction, up to 3 times. `withWriteTx` in `references/drivers.md`.

## Backups

Never copy a live database file; the copy can miss the `-wal` file. Use `VACUUM INTO '/path/backup.db'` from the write pool, then open the backup and run `PRAGMA integrity_check`.

## Logging

Time the query helpers and log slow or failed queries through `slog` with SQL text, duration and pool name, never the arguments. A write that waited over 1 s for the write connection is a lock wait.

## Tests

- Never mock the database: no `sqlmock`, no mocked repository.
- Tests use the database named under `Test database` in the project's `AGENTS.md`. If the line is missing, ask the user and add the answer there. The usual answer is a real file in `t.TempDir()` with the same two pools and settings as production (helper in `references/drivers.md`). `:memory:` hides WAL and locking; use it only for pure query logic.
- Apply the same schema file.
- Test what only a real database proves: constraints, `STRICT` type errors, triggers, error mapping. Include one test where several goroutines write and read at once through both pools: no `SQLITE_BUSY`, correct final data.
