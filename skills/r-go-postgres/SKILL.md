---
name: r-go-postgres
description: Go with PostgreSQL, Supabase or TimescaleDB through pgx. Use when writing, reviewing or debugging queries, transactions, concurrent updates (lost updates, double spending, overdrafts, deadlocks), connection pools, the schema file, row-level security, hypertables or database tests in Go. Never writes migrations unless the user asks.
---

# Go with PostgreSQL

Hand-written SQL through `pgx` v5 and `pgxpool`; no ORM. Errors follow `r-go-errors`, tests follow `r-go-testing`.

## Schema

- **Development:** no migrations. The schema is one file, such as `db/schema.sql`, applied by code. To change it, edit the file and rebuild the development database.
- **Deployment** (a Django `migrations/` folder exists): Django models own the schema. The Go service uses the tables and does not own them.
- **Before any schema change, ask: "Does this change need a migration?"** Only if the user says yes, change the Django model and run `python manage.py makemigrations`. Never write or edit a migration by hand, and never run one against a shared or production database.
- Index every foreign key (Postgres does not), `NOT NULL` unless NULL means something, `CHECK` and `UNIQUE` for rules the data must keep.
- Views, triggers, functions, `JSONB`, generated columns, partial indexes, row-level security and hypertables are allowed. Keep them in the schema file. Where Go relies on a trigger or policy, name it in a comment at the call site.

## Connecting

- One `pgxpool` per database, created at start-up and passed in. Pool sizes from configuration; see `references/pgx.md`.
- Behind a transaction-mode pooler (Supabase port 6543, PgBouncer), set `default_query_exec_mode=exec` or `simple_protocol`, because prepared statements do not survive between transactions.
- Never log the connection string.

## Row-level security

Policies do not apply to the table owner or to `BYPASSRLS` roles such as `postgres` and Supabase's `service_role`. A Go service connected as one of these must still filter by user or tenant in every query. To have policies apply, connect as a role without `BYPASSRLS`; see `references/pgx.md` before writing a policy.

## Queries

- Values only as parameters (`$1`). A dynamic column or sort order maps input to a fixed allow-list.
- Scan with `pgx.CollectRows(rows, pgx.RowToStructByName[T])` or `pgx.CollectOneRow`; they close the rows. Iterating by hand needs `defer rows.Close()` and a `rows.Err()` check.
- `errors.Is(err, pgx.ErrNoRows)` becomes a domain `ErrNotFound`. Pointer fields for nullable columns.
- No N+1: use a `JOIN`, `= ANY($1)` with a slice, or `pgx.Batch`.
- Keyset pagination (`WHERE (created_at, id) > ($1, $2) ORDER BY created_at, id LIMIT $3`), not `OFFSET`.
- Bulk inserts with `CopyFrom`, never one round trip per row.

## Transactions

- `tx, err := pool.BeginTx(ctx, opts)` then `defer tx.Rollback(ctx)` on the next line, or `pgx.BeginTxFunc`. Nothing slow inside: no calls to other services.
- Read then change a row: `SELECT ... FOR UPDATE`. Work queue: `FOR UPDATE SKIP LOCKED`.
- Money, stock and other cross-row invariants: Serializable, and retry the whole transaction (`withRetry` in `references/pgx.md`).

## Error codes

Match `pgErr.Code` after `errors.As(err, &pgErr)` with `*pgconn.PgError`:

| Code | Meaning | Action |
| --- | --- | --- |
| `23505` | Unique violation | Conflict error |
| `23503` | Foreign key violation | Not-found or invalid-reference error |
| `23514` | Check violation | Validation error |
| `40001`, `40P01` | Serialization failure, deadlock | Retry the whole transaction, up to 3 times with backoff |

## Logging

A pgx `QueryTracer` logs slow and failed queries with SQL text and duration, never the arguments. See `references/pgx.md`.

## TimescaleDB

For time-series tables (metrics, readings, events), read `references/timescale.md` first. Hypertable on the event time, batched writes, a time range on every query, continuous aggregates for dashboards. Ask the user for retention periods; never guess them.

## Tests

- Never mock the database: no `sqlmock`, no mocked repository.
- Tests use the database named under `Test database` in the project's `AGENTS.md`. If the line is missing, ask the user (`TEST_DATABASE_URL`, a local container, or `testcontainers-go`; helper in `references/pgx.md`) and add the answer there. Never a shared or production database.
- Apply the same schema file. Isolate each test with a rolled-back transaction or its own schema.
- Test what only a real database proves: constraints, NULL round trips, locking, triggers, policies, error-code mapping. For races, run two goroutines on the same rows (two transfers must not overdraw one account).
