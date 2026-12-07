# ADR Format

ADRs live in `docs/adr/` as `0001-slug.md`, `0002-slug.md`: the next number after the highest one there.

```md
# {Short title of the decision}

{1-3 sentences: the context, the decision, and why.}
```

Add these only when they help:

- **Considered options:** when a rejected alternative is likely to be suggested again.
- **Consequences:** when a downstream effect is not obvious.

## When a decision changes

An ADR states the current decision. When the code moves on, write a new ADR for the new decision, list the old approach under Considered options with the reason it no longer fits, and delete the old ADR. Delete any ADR that no longer meets the bar below.

## What qualifies

All three must be true: hard to reverse, surprising without context, and the result of a real trade-off. Examples:

- **Architectural shape:** "The write model is event-sourced; reads are projected into Postgres."
- **Technology with lock-in:** database, message bus, auth provider, deployment target.
- **Boundaries:** "Customer data is owned by the Customer context; others reference it by ID only."
- **Deliberate deviations:** "Hand-written SQL instead of an ORM because X." These stop the next engineer from "fixing" it.
- **Constraints not visible in the code:** compliance, partner API latency limits.
