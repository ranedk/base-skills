---
name: r-golang-postgres
description: Rules for Go code that uses PostgreSQL, Supabase or TimescaleDB through pgx. Use when writing, reviewing or debugging queries, transactions, connection pools, schema files, hypertables or database tests in Go with Postgres. Covers parameters, scanning, NULLs, locking, retries, time-series tables and real-database tests. Never writes migrations unless the user asks.
---

# Go with PostgreSQL

Rules for Go code that talks to PostgreSQL, including Supabase. Write SQL by hand. Do not use an ORM in Go.

For SQLite, use `r-golang-sqlite` instead. MySQL and SQL Server are out of scope.

For errors, follow `r-golang-error-handling`: wrap with `%w` and context, and log or return an error, never both. For tests, follow `r-writing-tests`. The database rules for tests are below.

## Schema and migrations

The project has two phases. Find out which one applies before you change the schema. If a `migrations/` folder from Django exists, the project is in deployment. If you cannot tell, ask.

**Development.** There are no migrations. The schema lives in one file, such as `db/schema.sql`, and code applies it to a new database. To change the schema, edit that file and rebuild the development database. Do not write `ALTER` scripts or keep old versions of the schema.

**Deployment.** Django models own the schema, and Django generates the migrations from them. The Go service uses the tables. It does not own them.

In both phases:

- Never write a migration file by hand.
- Before any schema change, ask the user: "Does this change need a migration?" Make the migration only if the user says yes. Then change the Django model and run `python manage.py makemigrations`. Show the generated file for review. Do not edit it.
- Never run a migration against a shared or production database.

When you design a table, add an index for each foreign key (Postgres does not add one), use `NOT NULL` unless NULL has a meaning, and use `CHECK` and `UNIQUE` constraints for rules the data must keep.

## SQL features

You can use features that Postgres and Supabase support: views, triggers, functions, CTEs, `JSONB`, generated columns, partial indexes, row-level security and TimescaleDB hypertables. Keep each one in the schema file, never created from Go at run time. When Go code depends on a trigger or a policy, add a one-line comment at the call site that names it, because the behaviour is not visible in the query.

Row-level security does not apply to the table owner or to roles with `BYPASSRLS`, such as `postgres` and Supabase's `service_role`. Read `references/pgx.md` before you write a policy or rely on one from Go.

## TimescaleDB

If the project uses TimescaleDB, or a table holds time-series data (metrics, readings, events, logs), read `references/timescale.md` before you design the table or write its queries. In short: use a hypertable partitioned on the event time, write in batches, filter every query on a time range, and serve dashboards from continuous aggregates. Ask the user for retention periods. Never guess them.

## Connecting

Use `pgx` v5 with `pgxpool`. Use `database/sql` with the `pgx/v5/stdlib` driver only when a library needs `*sql.DB`.

- Create one pool per database at startup and pass it in. Do not open connections per request.
- Set `MaxConns`, `MinConns`, `MaxConnLifetime` and `MaxConnIdleTime` from configuration. See `references/pgx.md` for starting values.
- Read the connection string from the environment. Never log it.
- Supabase: connect with the Postgres connection string. Behind a transaction-mode pooler, prepared statements may not work. See `references/pgx.md`.

## Queries

1. Pass every value as a parameter (`$1`, `$2`). Never build SQL with `fmt.Sprintf` or `+` from input.
2. For a dynamic column or sort order, map the input to a fixed list of allowed names. Reject anything else.
3. Pass `ctx` to every call. Set a timeout on the request context, not inside the query helper.
4. List columns by name. Do not use `SELECT *`.
5. Scan with `pgx.CollectRows` and `pgx.RowToStructByName`, or `pgx.CollectOneRow`. They close the rows for you. If you iterate `rows` yourself, call `defer rows.Close()` and check `rows.Err()` after the loop.
6. Use `pool.Exec` for statements that return no rows.
7. A missing row is not a fault. Check `errors.Is(err, pgx.ErrNoRows)` and return a domain error such as `ErrNotFound`, or `found == false`.
8. Use pointer fields (`*string`, `*time.Time`) for nullable columns.
9. Avoid N+1 queries. Use a `JOIN`, `= ANY($1)` with a slice, or a `pgx.Batch`.
10. For lists, use keyset pagination (`WHERE (created_at, id) > ($1, $2) ORDER BY created_at, id LIMIT $3`), not `OFFSET`.
11. For bulk inserts, use `pool.CopyFrom`, or batches of 100 to 1,000 rows. Never insert one row per round trip in a loop.

## Transactions

- Use a transaction when two or more statements must succeed or fail together.
- Start it with `pool.BeginTx` and call `defer tx.Rollback(ctx)` on the next line. The rollback does nothing after `Commit`. Or use `pgx.BeginTxFunc`.
- Keep transactions short. Do not call other services or wait for a user inside one.
- When you read a row to change it, lock it with `SELECT ... FOR UPDATE`. For a work queue, use `FOR UPDATE SKIP LOCKED`.
- Read Committed is the default. Use Serializable for money, stock counts and other invariants across rows. Retry the whole transaction on a serialization failure.

## Error codes

Use `errors.As(err, &pgErr)` with `*pgconn.PgError`, and match on `pgErr.Code`:

| Code | Meaning | Action |
| --- | --- | --- |
| `23505` | Unique violation | Return a conflict error |
| `23503` | Foreign key violation | Return a not-found or invalid-reference error |
| `23514` | Check violation | Return a validation error |
| `40001` | Serialization failure | Retry the whole transaction, up to 3 times with backoff |
| `40P01` | Deadlock | Retry the whole transaction, then look for an inconsistent lock order |

Do not show Postgres error text to end users.

## Logging

Log slow queries and failed queries through `slog`, with a pgx `QueryTracer`. Log the SQL text and the duration. Do not log the arguments, because they can hold personal data. See `references/pgx.md`.

## Tests

- Never mock the database. Do not use `sqlmock`, and do not mock the repository to test SQL.
- Test against a real Postgres: a local container, `testcontainers-go`, or `TEST_DATABASE_URL`. Never use a shared or production database.
- Apply the same schema file the application uses.
- Isolate each test: run it in a transaction that rolls back, or give it its own schema or database.
- Test what only a real database proves: constraints, NULL round trips, transaction boundaries, locking, triggers, row-level security policies and error-code mapping.
- For concurrency, run two goroutines against the same rows and check the result. For example, two transfers from one account must not overdraw it.
