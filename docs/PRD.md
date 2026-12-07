# PRD: agent-skills repo

Dec 7, 2026 · @Dev

## Summary

`agent-skills` is one private git repo that holds every skill used across projects. A small script links the right set into each project for both Claude Code and Codex. The skills target one stack: Go services on PostgreSQL, Supabase or SQLite, with an optional Vue or Nuxt frontend. Version 1 has 18 skills, all named with the prefix `r-`. The repo is under the MIT license; skills that came from other projects keep their license files.

### Problem

- Public skill packs are generic. Their examples are TypeScript or Python, and they overlap: three popular packs each ship their own TDD, planning and review skills.
- Installing whole packs fills the context window. The Go pack alone has 46 skills.
- Public skills often conflict with how these projects work: mocked databases, AI-written migrations, coverage-driven tests.
- Upstream changes arrive without review, and some skills include scripts that run on the machine.

### Goals

1. **One source of truth.** Every skill in use lives in this repo, with its origin and license recorded.
2. **Specific to the stack.** Every example and rule is for Go, Postgres, SQLite or Vue. Nothing generic that the agent already knows.
3. **Small context cost.** Short skills, and a project loads only the profiles for its stack.
4. **Same skills in both agents.** Claude Code and Codex read the same files.
5. **Fast setup.** A new project gets its skills with one command, in under a minute.

### Not in version 1

- Publishing the repo or packaging it as a plugin
- Languages other than Go, and databases other than Postgres and SQLite
- Agents other than Claude Code and Codex
- Windows support

## How it works

A Go service that uses Postgres is set up like this:

```bash
git clone <your-remote>/agent-skills ~/agent-skills
~/agent-skills/bin/skills link core --global

cd ~/code/my-service
~/agent-skills/bin/skills link go postgres
```

The first `link` makes the core skills available in every project. The second adds the Go and Postgres skills to this project only.

### Repo layout

```text
agent-skills/
├── README.md
├── LICENSE                # MIT, for this repo's own work
├── AGENTS.md              # rules for working on this repo
├── CLAUDE.md              # one line: @AGENTS.md
├── skills.json            # manifest: skills, origins, profiles
├── bin/skills             # the command-line script
├── skills/
│   ├── r-go-testing/
│   │   └── SKILL.md
│   ├── r-go-errors/
│   │   ├── SKILL.md
│   │   ├── LICENSE        # upstream license, kept
│   │   └── ORIGIN.md      # upstream URL at a fixed commit
│   └── ...
├── templates/
│   └── AGENTS.md          # starter routing rules for a project
├── tests/
└── docs/
    └── PRD.md             # this document
```

### Where links go

| Scope | Claude Code | Codex |
| --- | --- | --- |
| All projects (`--global`) | `~/.claude/skills/<name>` | `~/.agents/skills/<name>` |
| One project | `.claude/skills/<name>` | `.agents/skills/<name>` |

Links are symlinks by default, so one edit in `agent-skills` reaches every project. The `--copy` option writes real files instead, for repos shared with teammates or CI.

## Skills

Every project is a Go project, so `core` holds the Go skills used in every task and goes on globally. Each project adds the profiles for its stack.

| Profile | Skills | Description size (characters) |
| --- | --- | --- |
| `core` | `r-create-prd`, `r-grilling`, `r-docs`, `r-simple-english`, `r-go-design`, `r-go-errors`, `r-go-testing`, `r-go-debugging`, `r-go-review`, `r-go-security` | 2,738 |
| `go` | `r-go-concurrency`, `r-go-safety`, `r-go-observability` | 898 |
| `postgres` | `r-go-postgres` | 258 |
| `sqlite` | `r-go-sqlite` | 274 |
| `frontend` | `r-frontend-design`, `r-vue`, `r-nuxt` | 693 |

`core` + `go` + `postgres` costs about 1,000 tokens of descriptions at the start of a session. All 18 `SKILL.md` files together hold about 10,800 words.

| Skill | What it covers |
| --- | --- |
| `r-create-prd` | A lean PRD: segments, value propositions, solution, release |
| `r-grilling` | Rounds of numbered questions with recommended answers until a plan is settled. Started with `/r-grilling` or a "grill me" request. |
| `r-docs` | Glossary, ADRs, Go doc comments, READMEs and stale docs. Documentation describes the latest state only. |
| `r-simple-english` | Plain English for documents, based on ASD-STE100, with a strict mode. Chat replies are not affected. |
| `r-go-design` | Deep modules, Go package layout, where interfaces go, HTTP API shape, idempotency keys |
| `r-go-errors` | Wrapping, matching, sentinel and custom errors, log-or-return, panics |
| `r-go-testing` | What to test after the code works, one defect per failing test, Go test mechanics |
| `r-go-debugging` | A red feedback loop first, then hypotheses, `dlv`, `pprof`, `-race` |
| `r-go-review` | Two-axis review (standards and spec) with a checklist drawn from the other skills |
| `r-go-security` | Authorization, injection, SSRF, paths, tokens, RLS, timeouts, `govulncheck` |
| `r-go-concurrency` | Goroutine lifetime, `errgroup`, channels or locks, pipelines |
| `r-go-safety` | Nil maps and interfaces, slice aliasing, numeric conversion, `defer` in loops |
| `r-go-observability` | `slog`, request logging, redaction; Prometheus, OpenTelemetry and pprof when wanted |
| `r-go-postgres` | `pgx` and `pgxpool`, transactions, error codes, RLS, Supabase poolers, TimescaleDB |
| `r-go-sqlite` | Two pools, `BEGIN IMMEDIATE`, busy retries, backups |
| `r-frontend-design` | Distinctive visual direction and interface copy |
| `r-vue` | Vue 3 Composition API, component boundaries, references per feature |
| `r-nuxt` | Nuxt 4 and 5, with references generated from the Nuxt source |

### Writing rules for skills

- Only what the agent would get wrong without the skill. No general advice it already follows.
- Every example in Go (or Vue in the frontend skills). Code in a skill is compiled and run before it is committed.
- One skill owns each topic; others point to it by name instead of repeating it. For example, database tests are in the database skills, and `r-go-testing` points there.
- `SKILL.md` stays under about 1,000 words, with a description under 500 characters. Detail the agent needs only sometimes goes in `references/`.
- No `allowed-tools` lines.

### Rules that resolve conflicts between sources

| Topic | Rule | Where |
| --- | --- | --- |
| Tests | Written after the code works, chosen by risk; no coverage goals | `r-go-testing` |
| Mocks | Never for the database or own packages; hand-written fakes for external services only | `r-go-testing`, `r-go-design` |
| Test database | Ask the user once per project which database tests use | `r-go-testing`, database skills |
| Pagination | Keyset in SQL, cursor in the API; no `OFFSET` or page numbers | database skills, `r-go-design` |
| Docs and ADRs | Latest state only. A changed decision gets a new ADR and the old one is deleted. | `r-docs` |
| Migrations | Never written by hand; see Database rules | database skills |
| JSON field names | `snake_case` | `r-go-design` |
| Spelling | American, in skills and in the documents they produce | `r-simple-english` |

### Database rules

- **No migrations in development.** The schema is one file, such as `db/schema.sql`, applied by code. A schema change edits that file and rebuilds the development database.
- **Django owns the schema in deployment.** Django models define it and `makemigrations` generates the migrations. The Go service uses the tables and does not own them.
- **The agent never writes a migration by hand.** Before a schema change it asks whether a migration is needed, and makes one only if the user says yes.
- **SQL features are allowed:** views, triggers, functions, CTEs, JSON, generated columns, partial indexes, row-level security and TimescaleDB hypertables, kept in the schema file.
- **No mocks in database tests.** Tests run against a real Postgres or a real SQLite file.
- **SQLite has one writer;** Postgres uses a pool.
- **MySQL and SQL Server are out of scope.**

### Non-trivial parts of the database and observability skills

- **SQLite settings** go in the connection string, because a `PRAGMA` sent through a pool reaches only one connection.
- **SQLite writes** use `BEGIN IMMEDIATE` through `_txlock=immediate`, because a read transaction that later writes can fail with `SQLITE_BUSY_SNAPSHOT`, which waiting does not fix. Tested with `modernc.org/sqlite` v1.64.0 and `mattn/go-sqlite3` v1.14.53.
- **Postgres behind a transaction-mode pooler** (Supabase port 6543) needs `default_query_exec_mode=exec`, because prepared statements do not survive between transactions.
- **Row-level security** does not apply to the table owner or `BYPASSRLS` roles such as `postgres` and `service_role`, so the Go service still filters by user or tenant.
- **TimescaleDB** SQL was tested on 2.32.2. Retention periods come from the user.
- **Trace IDs in logs** come from a small wrapper handler, because `otelslog.NewHandler` sends logs only to the OpenTelemetry pipeline and drops them when none is configured.

### Origins

Skills that started from another project keep its license file and have an `ORIGIN.md` with the source URL at a fixed commit. They are edited freely here; upstream changes are not pulled in automatically.

| Source | Commit | License | Used in |
| --- | --- | --- | --- |
| [phuryn/pm-skills](https://github.com/phuryn/pm-skills) | `9af7bfd0bc47fdad43c2eaa7a43cd13918e7aaef` | MIT | `r-create-prd` |
| [mattpocock/skills](https://github.com/mattpocock/skills) | `3e16bfae7f8810fc16e49adce5e7fe0773c79762` | MIT | `r-grilling`, `r-docs`, `r-go-design`, `r-go-debugging`, `r-go-review` |
| [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | `57d90c8b288b6d87787e6451f24af6e095ef4488` | MIT | `r-docs`, `r-go-design` |
| [getsentry/skills](https://github.com/getsentry/skills) | `a582c51ee29d0f35e6ac321340796f77d43da733` | Apache 2.0 | `r-go-security` |
| [AminBlg/SimpleEnglish](https://github.com/AminBlg/SimpleEnglish) | `300432a9e4c473229a7049ab61b8ca2522d9214c` | MIT | `r-simple-english` |
| [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) | `545e9d9aaf00df6a5ac8ff6c7bb3f977a6621bbf` | MIT | `r-go-errors`, `r-go-concurrency`, `r-go-safety` |
| [anthropics/skills](https://github.com/anthropics/skills) | `c82f95bc9d46711013adb11f692bcd915f559ce0` | Apache 2.0 | `r-frontend-design` |
| [vuejs-ai/skills](https://github.com/vuejs-ai/skills) | `198f0cd8f7f9c0a3d9b566ccc16de6677519ee78` | MIT | `r-vue` |
| [antfu/skills](https://github.com/antfu/skills) | `891e3274dce6202665d6ad8bf5c5e629c102f31f` | MIT | `r-nuxt` |

`r-go-testing`, `r-go-observability`, `r-go-postgres` and `r-go-sqlite` were written here.

### Naming

Every skill is named `r-<name>`, so it never clashes with a built-in or plugin skill of the same name, such as Claude Code's own `code-review` and `security-review`. Both agents take the name from the `name:` field in `SKILL.md`, which must match the folder name.

### Later

- `playwright-best-practices`, once a project has a UI to test
- `workers-best-practices` and `wrangler`, for Cloudflare projects
- `semgrep` and `supply-chain-risk-auditor`, before a launch

## Requirements

The tool is one Bash script, `bin/skills`, that depends only on `git` and `jq`. It must run on macOS with the system Bash (3.2) and on Linux.

### Manifest

`skills.json` is the only place that lists skills and profiles.

```json
{
  "budget_chars": 12000,
  "sources": {
    "samber-go": {
      "repo": "https://github.com/samber/cc-skills-golang",
      "commit": "545e9d9aaf00df6a5ac8ff6c7bb3f977a6621bbf",
      "license": "MIT"
    }
  },
  "skills": {
    "r-go-errors": {
      "origin": { "source": "samber-go", "path": "skills/golang-error-handling" }
    },
    "r-go-testing": {}
  },
  "profiles": {
    "core": ["r-go-errors", "r-go-testing"]
  }
}
```

`origin` is a list when a skill merges several sources. A skill whose license differs from its source's has its own `license`.

### Commands

| Command | What it does |
| --- | --- |
| `skills link <profile>... [--global] [--copy]` | Adds the profiles to this project, or to all projects |
| `skills unlink <profile>... [--global]` | Removes only what `link` created, except skills another linked profile still needs |
| `skills list` | Shows linked skills, their scope, and total description size |
| `skills check` | Runs the checks below and exits non-zero on failure |

### Behavior rules

1. `link` gives the same result however many times it runs.
2. `link` and `unlink` never overwrite or delete a file, folder or link they did not create. On a clash, they stop, name the path and change nothing.
3. Project symlinks point into the home folder, so `link` adds them to `.git/info/exclude`. With `--copy`, files are left for the user to commit.

### How `bin/skills` works

- **Linked profiles** are listed in `.claude/agent-skills-profiles`, in the project or in the home folder for `--global`. `unlink` reads it to keep skills that another linked profile still uses.
- **What `link` created:** a symlink that points into this repo's `skills/`, or a folder holding the `.agent-skills-copy` marker whose files still match the repo. Anything else is never changed or removed.
- **An edited copy is never removed.** This includes a copy that differs only because the repo's skill changed later. To refresh copies, delete them and run `link --copy` again.
- **Git exclusion** is one block between `# >>> agent-skills` and `# <<< agent-skills` in `.git/info/exclude`. It is rebuilt from what is on disk after every `link` and `unlink`, and removed when nothing is linked.
- `tests/run.sh` covers every rule above. It passes on Bash 5 and on Bash 3.2 (Docker `bash:3.2`).

### Checks

| Check | Result |
| --- | --- |
| Each skill has a `SKILL.md` with `name` and `description` that parse as YAML | Fail if missing |
| Folder name matches `name`, and both start with `r-` | Fail if different |
| Every skill is in at least one profile, and every profile entry exists | Fail if not |
| A skill with an `origin` has `ORIGIN.md` and a license file | Fail if missing |
| A skill mentions an `r-` skill that does not exist | Fail |
| A link to a file inside the skill points to a file that exists | Fail if missing |
| `core` plus any one project's profiles stays under 12,000 description characters | Warn if over |
| A skill contains a script or binary | List it for review |

12,000 characters is about 3,000 tokens. Codex caps its starting skill list at [2% of the context window, or 8,000 characters when the window is unknown](https://learn.chatgpt.com/docs/build-skills), and shortens descriptions beyond that.

## Project routing template

`templates/AGENTS.md` is copied into a project and trimmed to its stack. It holds short rules only; the detail stays in the skills.

```md
## Skills
- New feature: use `r-create-prd` before writing code.
- After an implementation works: use `r-go-testing`.
- New package, endpoint or interface: use `r-go-design`.
- Postgres, Supabase or TimescaleDB: use `r-go-postgres`. SQLite: use `r-go-sqlite`.
- Schema change: ask whether a migration is needed. Never write a migration by hand.
- Logging, metrics or tracing: use `r-go-observability`.
- New screen: use `r-frontend-design`. Vue code: use `r-vue`; in a Nuxt app also `r-nuxt`.
- Domain terms, ADRs or docs: use `r-docs`. User-facing docs: also `r-simple-english`.
- Login, payments, uploads or user input: run `r-go-security` before merge.

## Project facts
- Issue tracker: <GitHub Issues, Linear, or none>
- Test command: <command>
- Lint command: <command>
```

The project's `CLAUDE.md` starts with `@AGENTS.md`, so both agents follow the same rules.

These rules guide the agent but do not force it. A rule that must never be broken belongs in a hook or CI check in the project.

## Build order

Done: all 18 skills are in `skills/`, with `skills.json`, `README.md`, `AGENTS.md`, `CLAUDE.md` and this PRD in `docs/`. `link`, `unlink` and `list` work, and Claude Code finds and loads symlinked project skills, including files in `references/`.

Each remaining step leaves the repo usable.

1. **Check.** Build `check` and run it and `tests/run.sh` in CI.
2. **Test Codex.** Install Codex and confirm it finds symlinked skills in `.agents/skills`; if not, use `--copy` for Codex.
3. **Write `templates/AGENTS.md`.**
4. **Try it on one real project.** Use it for a week, then remove skills that never trigger or trigger wrongly.

## Acceptance tests

Version 1 is done when all of these pass:

- [ ] On a clean machine, clone plus `link core --global` takes under one minute.
- [ ] After `link go postgres`, Claude Code and Codex both list the 4 project skills and the 10 core skills.
- [x] Running `link` twice changes nothing the second time, and `git status` in the project stays clean.
- [x] `link` stops without changes when a real folder with the same name already exists.
- [x] `unlink go` removes the 3 `go` skills and leaves every other skill in place.
- [ ] `check` fails when a license is removed or a skill names an `r-` skill that does not exist.
- [ ] Asked to add a SQLite write path in Go, each agent picks `r-go-sqlite` unprompted in at least 4 of 5 fresh sessions.
- [ ] The script tests pass on macOS and Linux.

## Risks

| Risk | Response |
| --- | --- |
| A skill has wrong or outdated instructions | Code in skills is compiled before commit; review skills that trigger wrongly after the trial week |
| Codex does not find symlinked skills, as [one user reported in April 2026](https://community.openai.com/t/local-skills-in-agents-skills-are-no-longer-discovered-in-new-codex-sessions/1379522) | Claude Code works with symlinks; test Codex in step 2; use `--copy` for Codex if it fails |
| The wrong skill triggers, or none does | Tighten the description or the routing in `AGENTS.md` |
| Skills fall behind Go, pgx or Nuxt releases | Check the versions named in skills when a project upgrades |

## Open decisions

| Decision | Default if not decided | Needed by |
| --- | --- | --- |
| Which project to try first | A Go service that uses Postgres or SQLite | Step 4 |
| Whether teammates will use the repo | Personal use, with symlinks | Step 2 |
