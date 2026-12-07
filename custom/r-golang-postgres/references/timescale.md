# TimescaleDB

Read this when a project uses the TimescaleDB extension, or when a table holds time-series data: metrics, sensor readings, events, logs or append-only records.

TimescaleDB is a Postgres extension. Every rule in `SKILL.md` still applies. The schema rules also apply: hypertables, policies and continuous aggregates go in the schema file, and the agent never writes a migration for them unless the user asks.

Check what the server offers before you plan on TimescaleDB: `SELECT extversion FROM pg_extension WHERE extname = 'timescaledb';`. Managed hosts differ. Supabase, for example, does not offer it on every Postgres version. The syntax below is for TimescaleDB 2.20 or later. Older versions use `create_hypertable()` and the `compress` names listed at the end.

## When to use a hypertable

Use one for a table that grows by time and is mostly inserted, not updated: readings, events, audit records, transactions. A hypertable splits the table into chunks by time, so recent data stays small and old data can be compressed or dropped by policy.

Do not use one for small tables, or for tables where rows change often (users, settings, carts).

## Create the table

```sql
CREATE TABLE readings (
    time       TIMESTAMPTZ      NOT NULL,
    device_id  BIGINT           NOT NULL,
    kind       TEXT             NOT NULL,
    value      DOUBLE PRECISION NOT NULL
) WITH (
    tsdb.hypertable,
    tsdb.partition_column = 'time',
    tsdb.segmentby        = 'device_id',
    tsdb.orderby          = 'time DESC'
);

CREATE INDEX readings_device_time ON readings (device_id, time DESC);
```

- **Partition column:** the time the event happened (`time`, `created_at`), as `TIMESTAMPTZ`. Never `updated_at`. Use an ingestion time only if queries filter by it.
- **Segment by:** the column most queries filter on (`device_id`, `symbol`, `service`). Use one column. It needs more than about 100 rows per value in each chunk. If a column has fewer, put it first in `orderby` instead.
- **Order by:** usually `time DESC`. Rows next to each other in this order must have similar values, because that is what compresses well.
- **Chunk interval:** the default is 7 days. Make it shorter for high volume. The indexes of the recent chunks must fit in about 25% of memory. Change it with `SELECT set_chunk_time_interval('readings', INTERVAL '1 day');`.
- **Keys:** a primary key or unique constraint must include the partition column, for example `PRIMARY KEY (device_id, time)`. Many time-series tables need no primary key.
- **Columnstore** (compression): on by default for a hypertable in recent versions, with a policy that compresses chunks older than 7 days. Turn it off (`tsdb.enable_columnstore = false`) for tables with `pgvector` columns.

## Policies

Ask the user for retention periods. Never guess them. If the user does not know, leave the policy out and say so.

```sql
-- Drop raw data after a period the user chose.
SELECT add_retention_policy('readings', INTERVAL '90 days');

-- Change when chunks move to the columnstore (default 7 days).
CALL remove_columnstore_policy('readings');
CALL add_columnstore_policy('readings', after => INTERVAL '1 day');
```

Move a chunk to the columnstore only after its data stops changing. Updates and late inserts into compressed chunks work, but they are slow.

## Continuous aggregates

Use a continuous aggregate for dashboards and reports over long periods. Do not run `GROUP BY` over the raw table for them.

```sql
CREATE MATERIALIZED VIEW readings_hourly
WITH (timescaledb.continuous) AS
SELECT time_bucket(INTERVAL '1 hour', time) AS bucket,
       device_id,
       count(*)   AS n,
       avg(value) AS avg_value,
       min(value) AS min_value,
       max(value) AS max_value
FROM readings
GROUP BY bucket, device_id;

SELECT add_continuous_aggregate_policy('readings_hourly',
    start_offset      => NULL,
    end_offset        => INTERVAL '15 minutes',
    schedule_interval => INTERVAL '15 minutes');
```

- `end_offset`: longer than the time late data usually takes to arrive.
- `start_offset`: `NULL` refreshes everything. If raw data has a retention policy, set `start_offset` to that period or less. Otherwise a refresh can erase aggregated history.
- Aggregates usually keep data longer than the raw table. Give them their own retention policy, again from the user.
- Real-time aggregation is off by default. Turn it on with `ALTER MATERIALIZED VIEW readings_hourly SET (timescaledb.materialized_only = false);` only when queries need data newer than `end_offset`.
- Index aggregates on the filter columns plus the bucket: `(device_id, bucket DESC)`.

## Go code

- **Writes:** insert in batches with `pool.CopyFrom` or a `pgx.Batch`. Never insert one row per round trip. Send rows in time order where you can.
- **Time ranges:** use `time >= $1 AND time < $2`, never `BETWEEN`. Always filter on the partition column, so Postgres reads only the matching chunks.
- **Buckets:** use `time_bucket(INTERVAL '5 minutes', time)` for grouping, not `date_trunc` on raw data for long ranges.
- **Dashboards:** query the continuous aggregate, not the raw table.
- **Times in Go:** pass `time.Time` in UTC. Store `TIMESTAMPTZ`, never `TIMESTAMP`.
- **Updates:** treat the table as append-only. To correct data, insert a correcting row or rewrite a whole time range in one job. Do not update single rows in old chunks.

## Tests

Use the `timescale/timescaledb` image (for example `timescale/timescaledb:latest-pg17`) in place of plain `postgres`, with the same schema file. Test the queries against the aggregate, and test that a late insert appears after a manual refresh: `CALL refresh_continuous_aggregate('readings_hourly', NULL, NULL);`.

## Check the configuration

```sql
SELECT * FROM timescaledb_information.hypertables;
SELECT * FROM timescaledb_information.jobs ORDER BY job_id;
SELECT * FROM hypertable_compression_stats('readings');
```

## Old names

| Old | Current |
| --- | --- |
| `SELECT create_hypertable('t', by_range('time'))` | `CREATE TABLE ... WITH (tsdb.hypertable, tsdb.partition_column = 'time')` |
| `timescaledb.compress` | `timescaledb.enable_columnstore` |
| `timescaledb.compress_segmentby`, `compress_orderby` | `timescaledb.segmentby`, `timescaledb.orderby` |
| `add_compression_policy()` | `CALL add_columnstore_policy()` |
| `compress_chunk()`, `decompress_chunk()` | `CALL convert_to_columnstore()`, `CALL convert_to_rowstore()` |

Use the names the installed version supports. Check the version first.
