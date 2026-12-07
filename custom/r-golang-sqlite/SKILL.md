---
name: r-golang-sqlite
description: Rules for Go code that uses SQLite through database/sql. Use when writing, reviewing or debugging SQLite queries, connection setup, transactions, schema files, backups or database tests in Go, or when SQLITE_BUSY or "database is locked" appears. Covers one writer, WAL, BEGIN IMMEDIATE and real-file tests. Never writes migrations unless the user asks.
---

# Go with SQLite

Rules for Go code that uses SQLite through `database/sql`. Write SQL by hand. Do not use an ORM in Go.

For PostgreSQL or Supabase, use `r-golang-postgres` instead. MySQL and SQL Server are out of scope.

For errors, follow `r-golang-error-handling`: wrap with `%w` and context, and log or return an error, never both. For tests, follow `r-writing-tests`. The database rules for tests are below.

SQLite allows one writer at a time. Most rules here exist so that writers wait in Go, not fail with `SQLITE_BUSY`.

## Schema and migrations

The project has two phases. Find out which one applies before you change the schema. If a `migrations/` folder from Django exists, the project is in deployment. If you cannot tell, ask.

**Development.** There are no migrations. The schema lives in one file, such as `db/schema.sql`, and code applies it to a new database file. To change the schema, edit that file and delete and rebuild the development database. Do not write `ALTER` scripts or keep old versions of the schema.

**Deployment.** Django models own the schema, and Django generates the migrations from them. Django rebuilds tables where SQLite's `ALTER TABLE` cannot make a change. The Go service uses the tables. It does not own them.

In both phases:

- Never write a migration file by hand.
- Before any schema change, ask the user: "Does this change need a migration?" Make the migration only if the user says yes. Then change the Django model and run `python manage.py makemigrations`. Show the generated file for review. Do not edit it.
- Never run a migration against a shared or production database.

In the development schema file:

- Make tables `STRICT`, so a column rejects a value of the wrong type. Django does not create `STRICT` tables, so this applies only before deployment.
- Add an index for each foreign key column.
- Use `NOT NULL` unless NULL has a meaning, and use `CHECK` and `UNIQUE` constraints for rules the data must keep.

## SQL features

You can use views, triggers, CTEs, generated columns, partial indexes and the JSON functions. Keep each one in the schema file, never created from Go at run time. When Go code depends on a trigger, add a one-line comment at the call site that names it.

## Connecting

Open the same database file through two `*sql.DB` pools:

| Pool | `SetMaxOpenConns` | Transactions | Use for |
| --- | --- | --- | --- |
| Write | `1` | `BEGIN IMMEDIATE` | Every statement that writes, and any transaction that might write |
| Read | `max(4, runtime.NumCPU())` | Deferred, `query_only` on | Reads only |

- The write pool has one connection, so writers queue in Go and never fight for the lock.
- Set `SetConnMaxLifetime(0)` and `SetConnMaxIdleTime(0)` on the write pool. Do not close and reopen the one connection.
- Pass every setting in the connection string, not with `db.Exec("PRAGMA ...")`. A `PRAGMA` sent through a pool reaches only one connection. Settings in the connection string apply to every new connection.

Settings for both pools:

| Setting | Value | Why |
| --- | --- | --- |
| `journal_mode` | `WAL` | Readers do not block the writer. Stored in the file. |
| `busy_timeout` | `5000` | Wait up to 5 s for a lock before `SQLITE_BUSY` |
| `foreign_keys` | `ON` | Off by default in SQLite, per connection |
| `synchronous` | `NORMAL` | Safe from corruption in WAL mode. A power loss can lose the last commits. Use `FULL` if it cannot. |

`references/drivers.md` has the connection strings for `modernc.org/sqlite` (pure Go, no cgo) and `github.com/mattn/go-sqlite3` (cgo). Use the driver the project already uses. For a new project, prefer `modernc.org/sqlite`.

## Queries

1. Pass every value as a parameter (`?`). Never build SQL with `fmt.Sprintf` or `+` from input.
2. For a dynamic column or sort order, map the input to a fixed list of allowed names. Reject anything else.
3. Pass `ctx` to every call (`QueryContext`, `ExecContext`, `QueryRowContext`).
4. List columns by name. Do not use `SELECT *`.
5. After `QueryContext`, call `defer rows.Close()`, and check `rows.Err()` after the loop. An open `rows` holds the connection.
6. Use `ExecContext` for statements that return no rows.
7. A missing row is not a fault. Check `errors.Is(err, sql.ErrNoRows)` and return a domain error such as `ErrNotFound`, or `found == false`.
8. Use pointer fields or `sql.Null[T]` for nullable columns.
9. For lists, use keyset pagination (`WHERE (created_at, id) > (?, ?) ORDER BY created_at, id LIMIT ?`), not `OFFSET`.
10. For bulk inserts, use one transaction around many inserts, with a prepared statement. One transaction per row is very slow in SQLite.

## Transactions

- Every write transaction runs on the write pool, which starts it with `BEGIN IMMEDIATE`. It takes the write lock at the start.
- Never start a transaction on the read pool and then write in it. In WAL mode the upgrade can fail with `SQLITE_BUSY_SNAPSHOT`, and waiting does not help.
- Call `defer tx.Rollback()` on the line after `BeginTx`. The rollback does nothing after `Commit`.
- Keep write transactions short: milliseconds. Do not call other services, read files or wait for a user inside one. Every other writer waits.
- If a write still fails with `SQLITE_BUSY` after the busy timeout, retry the whole transaction, up to 3 times with backoff. On `SQLITE_BUSY_SNAPSHOT`, roll back and retry the whole transaction. Never retry only the last statement. `references/drivers.md` shows how to detect each code.

## Backups

Never copy a live database file with `cp` or a file copy. The copy can miss the `-wal` file or catch a write half-done.

- Use `VACUUM INTO '/path/backup.db'` from the write pool. It writes a consistent, compacted copy.
- Or use the SQLite online backup API, if the driver exposes it.
- Check each backup: open it and run `PRAGMA integrity_check`.

## Logging

Log slow queries, failed queries and long lock waits through `slog`. Wrap the query helpers and time each call. Log the SQL text, the duration and the pool name. Do not log the arguments, because they can hold personal data. Log a write that waited more than 1 s for the write connection as a lock wait.

## Tests

- Never mock the database. Do not use `sqlmock`, and do not mock the repository to test SQL.
- Use a real file in `t.TempDir()`, opened with the same two pools and settings as production. A `:memory:` database does not show WAL, file locking or two-pool behaviour, so use it only for pure query logic.
- Apply the same schema file the application uses.
- Test what only a real database proves: constraints, `STRICT` type errors, NULL round trips, transaction boundaries, triggers and error mapping.
- Write at least one concurrency test. Run several goroutines that write and read at the same time through the two pools for a fixed count. Check that no call returns `SQLITE_BUSY` and that the final data is correct.
