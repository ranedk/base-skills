---
name: r-align-entire-repo
description: Audit a whole project against every r- skill that applies to it, then bring its code, tests, docs and configuration in line, in batches the user approves. Use only when the user asks to align the repo, or a folder of it, with the skills.
disable-model-invocation: true
---

# Align the Entire Repo

Audit first, change second. Nothing changes until the user picks which findings to apply. If the user names a folder (`/r-align-entire-repo ./internal/order`), work only there.

## 1. Check the starting point

- `git status` must be clean. If it is not, ask the user to commit or stash first.
- Read `AGENTS.md`, its project facts (test command, lint command), `README.md`, ADRs in `docs/adr/` and `GLOSSARY.md`.
- Run the build, `go vet ./...`, the tests and the linter. Record what fails before any change, so later failures are not blamed on the alignment.

## 2. Install the project's skills

Find the `agent-skills` repo: resolve this skill's own folder (`readlink ~/.claude/skills/r-align-entire-repo`, or the same under `.claude/skills/` or `~/.agents/skills/`) and go up two folders. Read its `skills.json`; `core` is installed globally, so offer the other profiles.

Detect the stack:

| The repo has | Profile |
| --- | --- |
| `go.mod` | `go` |
| `pgx`, `lib/pq` or a Supabase connection | `postgres` |
| `modernc.org/sqlite` or `mattn/go-sqlite3` | `sqlite` |
| `.vue` files or `nuxt` in `package.json` | `frontend` |

Ask which profiles to install as one multi-select question, with the agent's question tool (`AskUserQuestion` in Claude Code): one option per profile, its skills in the option's description, and "(Recommended)" on profiles the stack matches. A question holds at most 4 options; with more profiles, split them over two questions. Without a question tool, show a numbered list and ask for the numbers.

Run `<repo>/bin/skills link <chosen profiles>` in the project root and show its output. If it stops on a clash, report the path and continue with the skills already installed. Do not unlink profiles the user did not choose.

The audit uses `core` plus the chosen profiles. From `frontend`, `r-frontend-design` checks interface copy only, never a redesign. User-facing docs also get `r-simple-english`. Tell the user the final list of skills.

## 3. Audit in parallel

Start one sub-agent per area, each with a fresh context: Go code (errors, safety, concurrency), design and HTTP API, database, observability, security, tests, docs, frontend. Skip areas the repo does not have. Give each:

- The path of each skill's `SKILL.md` to read first, and its `references/` folder. Sub-agents read skills by path, so skills linked in step 2 work at once.
- The folders to scan, and the project's `AGENTS.md` and ADRs
- This brief: "Find where the code, tests or docs break a rule in these skills. For each finding give file:line, the skill and the rule, what to change, and its kind: `safe` (no change in behavior), `behavior` (changes what the program does), or `decision` (changes an API, the schema, a dependency or a documented choice). Skip anything the formatter or linter already enforces. Where an ADR or `AGENTS.md` deliberately differs from a skill, report it as `kept by decision` and suggest no change. Report real deviations only, most important first, at most 30."

## 4. Report

Merge the findings, remove duplicates, and number them by area. For each: location, rule (skill name), change, kind. Put `decision` items first in each area, and list `kept by decision` items separately at the end. With more than about 60 findings, show counts per area and the top 10 of each, and offer the rest per area.

Then ask which to apply: all `safe`, by area, by number, or none. Do not change anything before the answer.

## 5. Apply in batches

One area at a time:

1. Make the approved changes, and only those.
2. Run the build, `go vet`, the tests and the linter. A new failure stops the batch: fix it or revert that change, and tell the user.
3. Show a short summary of the diff.

Commit only when the user asks. Suggest one commit per area.

## Rules

- **Every change cites a rule.** Do not rewrite working code for taste.
- **Refactors keep behavior.** A change that alters behavior is a `behavior` finding, never folded into a `safe` one.
- **Schema:** never write or edit a migration. A schema change goes into the development schema file only after asking "Does this change need a migration?", and is always a `decision`.
- **Public contracts are `decision`s:** JSON field names (moving to `snake_case` breaks clients), routes, status codes, exported Go APIs used by other modules, and config names.
- **No new dependencies** without asking.
- **Tests:** remove or merge tests that add no signal, and add tests only for risks `r-go-testing` names. Never for coverage.
- **Docs** describe the result as it now stands, with no notes about the alignment itself. Update docs in the same batch as the code they describe.

## Finish

List what changed per area, what was left and why (declined, `kept by decision`, or failing), and anything that needs the user: decisions not yet taken, tests that were already failing.
