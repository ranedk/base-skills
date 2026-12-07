# TimescaleDB

Check the server first: `SELECT extversion FROM pg_extension WHERE extname = 'timescaledb';`. Not every managed host or Supabase Postgres version offers it. The syntax below is for 2.20+, tested on 2.32.2; older names are at the end.

Use a hypertable for tables that grow by time and are mostly inserted: readings, events, audit records. Not for small tables or rows that change often.

## Table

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

- **Partition column:** when the event happened, as `TIMESTAMPTZ`. Never `updated_at`.
- **Segment by:** the one column most queries filter on, with more than about 100 rows per value per chunk. Otherwise put it first in `orderby`.
- **Chunk interval:** default 7 days. Shorten it for high volume, so recent chunks' indexes fit in about 25% of memory: `SELECT set_chunk_time_interval('readings', INTERVAL '1 day');`.
- **Keys:** a primary key or unique constraint must include the partition column. Many time-series tables need none.
- **Columnstore** (compression) is on by default and compresses chunks older than 7 days. Turn it off (`tsdb.enable_columnstore = false`) for tables with `pgvector` columns.

## Policies

Retention periods come from the user. If they do not know, leave the policy out and say so.

```sql
SELECT add_retention_policy('readings', INTERVAL '90 days');

CALL remove_columnstore_policy('readings');
CALL add_columnstore_policy('readings', after => INTERVAL '1 day');
```

Compress a chunk only after its data stops changing; writes into compressed chunks work but are slow.

## Continuous aggregates

Dashboards and long-range reports read a continuous aggregate, never `GROUP BY` over the raw table.

```sql
CREATE MATERIALIZED VIEW readings_hourly
WITH (timescaledb.continuous) AS
SELECT time_bucket(INTERVAL '1 hour', time) AS bucket,
       device_id,
       count(*)   AS n,
       avg(value) AS avg_value
FROM readings
GROUP BY bucket, device_id;

SELECT add_continuous_aggregate_policy('readings_hourly',
    start_offset      => NULL,
    end_offset        => INTERVAL '15 minutes',
    schedule_interval => INTERVAL '15 minutes');
```

- `end_offset` is longer than late data usually takes to arrive.
- If the raw table has a retention policy, `start_offset` must be that period or less, or a refresh erases aggregated history.
- Aggregates get their own retention policy, also from the user.
- Real-time aggregation is off. Turn it on (`ALTER MATERIALIZED VIEW readings_hourly SET (timescaledb.materialized_only = false);`) only when queries need data newer than `end_offset`.

## Go

- Batch writes with `CopyFrom`, in time order where possible.
- Every query filters on the partition column with `time >= $1 AND time < $2`, so only matching chunks are read.
- Group with `time_bucket`, not `date_trunc`.
- Pass `time.Time` in UTC; store `TIMESTAMPTZ`.
- Treat the table as append-only. Correct data by inserting a correcting row or rewriting a time range in one job.

## Tests

Use the `timescale/timescaledb:latest-pg17` image with the same schema file. Test that a late insert appears after `CALL refresh_continuous_aggregate('readings_hourly', NULL, NULL);`.

## Older versions

| Before 2.20 | 2.20+ |
| --- | --- |
| `SELECT create_hypertable('t', by_range('time'))` | `CREATE TABLE ... WITH (tsdb.hypertable, ...)` |
| `timescaledb.compress`, `compress_segmentby`, `compress_orderby` | `timescaledb.enable_columnstore`, `segmentby`, `orderby` |
| `add_compression_policy()` | `CALL add_columnstore_policy()` |
| `compress_chunk()`, `decompress_chunk()` | `CALL convert_to_columnstore()`, `CALL convert_to_rowstore()` |
