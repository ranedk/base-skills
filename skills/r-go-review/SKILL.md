---
name: r-go-review
description: Review Go changes since a commit, branch or tag on two separate axes - Standards (this repo's rules and the r-go-* skills) and Spec (does it do what the PRD or issue asked). Use when the user wants a branch, PR or work in progress reviewed, or asks to "review since X".
---

# Go Review

Two separate reviews, run as parallel sub-agents with fresh contexts, reported side by side. A change can follow every standard and build the wrong thing, or the reverse; keeping the axes apart stops one hiding the other.

## 1. Pin the change

Use the commit, branch or tag the user gave; ask if none. Check `git rev-parse <ref>` resolves and the diff is not empty before starting sub-agents.

- Diff: `git diff --merge-base <ref>` plus untracked files (`git ls-files --others --exclude-standard`)
- Commits: `git log <ref>..HEAD --oneline`

## 2. Find the spec

In order: issue references in commit messages (use the tracker named in `AGENTS.md`), a path the user gave, a PRD or spec under `docs/` matching the branch. If none, ask. If there is none, skip the Spec axis and say so.

## 3. Run both sub-agents in parallel

Give each the diff commands and the commit list.

**Standards.** Also give it `AGENTS.md`, `CONTRIBUTING.md` or other style docs, and the checklist below. Brief: "Report each place the diff breaks a documented rule (cite file and rule) and each checklist item it hits (quote the hunk). Mark documented-rule breaches as violations and checklist hits as judgement calls; a documented rule overrides the checklist. Skip anything `gofmt`, `go vet` or the project's linter enforces. Under 400 words."

**Spec.** Also give it the spec. Brief: "Report requirements missing or partial, behaviour not asked for, and requirements that look implemented but wrong. Quote the spec line for each. Under 400 words."

### Checklist

- **Errors** (`r-go-errors`): ignored errors, missing context, log-and-return, `==` on errors, panics for expected failures
- **Concurrency** (`r-go-concurrency`): goroutines with no exit or owner, missing `ctx`, locks held over I/O, unbounded fan-out
- **Safety** (`r-go-safety`): writes to possibly nil maps, appends to shared slices, unchecked conversions, `defer` in loops
- **Database** (`r-go-postgres`, `r-go-sqlite`): SQL built from input, unclosed rows, N+1 queries, `OFFSET` pagination, long transactions, hand-written migrations, mocked databases in tests
- **Security** (`r-go-security`): missing authorization on a new endpoint, secrets or personal data in logs
- **Tests** (`r-go-testing`): duplicate tests, tests that cannot fail, `time.Sleep`
- **Design** (`r-go-design`): unclear names, pass-through layers, interfaces with one implementation, abstractions for needs the spec does not have, the same change scattered across many files

## 4. Report

Print the two reports under `## Standards` and `## Spec`, lightly cleaned. Do not merge or rerank across axes. End with one line: the number of findings and the worst one in each axis.
