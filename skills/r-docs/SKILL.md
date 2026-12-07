---
name: r-docs
description: Project documentation and domain language - GLOSSARY.md, ADRs, Go doc comments, READMEs and stale docs. Use when terms are vague or conflict with the glossary, when a hard-to-reverse decision is made, when writing or reviewing docs or comments, or when a doc may no longer match the code.
---

# Docs

Documentation describes the latest state only. Git keeps the history.

- Keep an alternative only when a decision chose against it for a reason that still guides the current state. Then state the method chosen and the reason.
- Document the method, then only its non-trivial parts. Skip what is obvious from the method or the code.
- No narration of how it got there ("was replaced", "we dropped"). When a doc is corrected, rewrite it; do not append a change log.

## Domain language

Use the terms in `GLOSSARY.md` (or the context `GLOSSARY.md` that `GLOSSARY-MAP.md` points to) in code, tests and docs.

While designing with the user:

- **Challenge conflicts.** "The glossary defines cancellation as X, but you seem to mean Y. Which is it?"
- **Sharpen vague terms.** "By account, do you mean the Customer or the User?"
- **Test with scenarios.** Invent edge cases that force the boundary between two concepts.
- **Check the code.** "The code cancels whole Orders, but you said partial cancellation is possible. Which is right?"
- **Write it down at once.** When a term is settled, update `GLOSSARY.md` in the format in [GLOSSARY-FORMAT.md](./GLOSSARY-FORMAT.md). It holds domain terms only: no implementation detail, no general programming terms.

Create `GLOSSARY.md` and `docs/adr/` only when there is something to write.

## ADRs

Offer an ADR only when the decision is hard to reverse, surprising without context, and the result of a real trade-off. Format in [ADR-FORMAT.md](./ADR-FORMAT.md).

## Go doc comments

- Every exported name in a package other than `main` gets a doc comment that starts with the name: `// ParseAmount converts "12.34" into cents.`
- A package comment in `doc.go` when the package needs more than one sentence.
- Say what a caller cannot see from the signature: units, nil and zero behaviour, which errors it returns (`ErrNotFound`), whether it is safe for concurrent use.
- Inside functions, comment why, not what: a constraint, a workaround with its reason, a known trap. No commented-out code; no `TODO` for something you can do now.
- HTTP APIs: if the project has an OpenAPI file, update it in the same change as the handler.

## README

What the project does in one paragraph, how to run it locally (including the database and the schema file), the test and lint commands, and the configuration variables. Link to ADRs instead of repeating them.

## Stale docs

When a doc may not match the code, check the code, not the doc's confidence. `git log -1 --format=%cs -- <path>` on the doc and the code it describes shows which changed last; a shallow clone cannot answer this, so say "can't tell". Fix the doc in the same change as the code whenever you change behaviour it describes.
