# PRD: agent-skills repo

Dec 7, 2026 · @Dev

## Summary

Build one private git repo, `agent-skills`, that holds every skill used across projects. A small script links the right set into each project for both Claude Code and Codex. Version 1 ships 22 skills: 17 copied from public repos at fixed commits, and five written in-house: `r-writing-tests`, `r-golang-testing`, `r-golang-observability`, `r-golang-postgres` and `r-golang-sqlite`. Every skill this repo adds is named with the prefix `r-`. The repo is under the MIT licence; copied skills keep their own licences.

### Problem

- Good skills are spread across a dozen public repos, and each has its own installer.
- Installing whole packs fills the context window. The Go pack alone has 46 skills.
- Packs overlap. Three popular ones each ship their own TDD, planning and review skills.
- Upstream changes arrive without review, and some skills include scripts that run on the machine.
- No well-maintained public skill covers SQLite with Go.

### Goals

1. **One source of truth.** Every skill in use lives in this repo, with its origin, commit and licence recorded.
2. **Fast setup.** A new project gets its skills with one command, in under a minute.
3. **Small context cost.** A project loads only the skills for its stack.
4. **Same skills in both agents.** Claude Code and Codex read the same files.
5. **Reviewed updates.** An upstream change is read as a diff before it is used.

### Not in version 1

- Publishing the repo or packaging it as a plugin
- A web interface or skill marketplace
- Agents other than Claude Code and Codex
- Automatic updates from upstream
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
├── LICENSE              # MIT, for this repo's own work
├── AGENTS.md              # rules for working on this repo
├── CLAUDE.md              # one line: @AGENTS.md
├── skills.json            # manifest: sources, commits, profiles
├── bin/skills             # the command-line script
├── vendor/                # copied from upstream, never edited by hand
│   ├── r-golang-safety/
│   │   ├── SKILL.md
│   │   ├── references/
│   │   └── LICENSE
│   └── ...
├── custom/                # written here
│   ├── r-writing-tests/
│   ├── r-golang-testing/
│   ├── r-golang-observability/
│   ├── r-golang-postgres/
│   │   ├── SKILL.md
│   │   └── references/    # pgx.md, timescale.md
│   └── r-golang-sqlite/
│       ├── SKILL.md
│       └── references/    # drivers.md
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

Here `<name>` is the prefixed name, such as `r-golang-testing`. Links are symlinks by default, so one edit in `agent-skills` reaches every project. The `--copy` option writes real files instead, for repos shared with teammates or CI.

## Base skills

Skills are grouped into six profiles. `core` goes on globally; each project adds the profiles for its stack. The table gives upstream names; each is installed with the `r-` prefix (see Naming).

| Profile | Skills | Count | Description size (characters) |
| --- | --- | --- | --- |
| `core` | `create-prd`, `grill-me`, `grilling`, `codebase-design`, `domain-modeling`, `api-and-interface-design`, `writing-tests` (custom), `diagnosing-bugs`, `code-review`, `security-review`, `documentation-and-adrs`, `simple-english` | 12 | 3,797 |
| `go` | `golang-error-handling`, `golang-concurrency`, `golang-safety`, `golang-testing` (custom), `golang-observability` (custom) | 5 | 2,881 |
| `postgres` | `golang-postgres` (custom) | 1 | 367 |
| `sqlite` | `golang-sqlite` (custom) | 1 | 352 |
| `design` | `frontend-design` | 1 | 204 |
| `vue` | `vue-best-practices`, `nuxt` | 2 | 483 |

`tdd` from `mattpocock/skills` was reviewed and replaced by the custom `r-writing-tests`: tests are written after the implementation, chosen by risk, and each one has a single reason to fail. Coverage and test count are not goals.

Descriptions matter because agents load them at the start of a session. At about four characters a token, `core` + `go` + `postgres` costs roughly 1,800 tokens.

`golang-observability` covers logging with `slog`, plus metrics, tracing and profiling when a project uses them. `simple-english` covers ASD-STE100: plain mode is the default, and strict mode runs when asked for.

### Sources and starting commits

These commits were the latest on 7 December 2026.

| Source | Path to skills | Commit | Licence |
| --- | --- | --- | --- |
| [phuryn/pm-skills](https://github.com/phuryn/pm-skills) | `pm-execution/skills/` | `9af7bfd0bc47fdad43c2eaa7a43cd13918e7aaef` | MIT |
| [mattpocock/skills](https://github.com/mattpocock/skills) | `skills/engineering/`, `skills/productivity/` | `3e16bfae7f8810fc16e49adce5e7fe0773c79762` | MIT |
| [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | `skills/` | `57d90c8b288b6d87787e6451f24af6e095ef4488` | MIT |
| [getsentry/skills](https://github.com/getsentry/skills) | `skills/` | `a582c51ee29d0f35e6ac321340796f77d43da733` | Apache 2.0; `security-review` references are CC BY-SA 4.0 (from OWASP) |
| [AminBlg/SimpleEnglish](https://github.com/AminBlg/SimpleEnglish) | `skills/` | `300432a9e4c473229a7049ab61b8ca2522d9214c` | MIT |
| [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) | `skills/` | `545e9d9aaf00df6a5ac8ff6c7bb3f977a6621bbf` | MIT |
| [anthropics/skills](https://github.com/anthropics/skills) | `skills/` | `c82f95bc9d46711013adb11f692bcd915f559ce0` | Apache 2.0 (`frontend-design`) |
| [vuejs-ai/skills](https://github.com/vuejs-ai/skills) | `skills/` | `198f0cd8f7f9c0a3d9b566ccc16de6677519ee78` | MIT |
| [antfu/skills](https://github.com/antfu/skills) | `skills/` | `891e3274dce6202665d6ad8bf5c5e629c102f31f` | MIT |

### Naming

Every skill this repo adds is named `r-<name>`: `r-code-review`, `r-golang-testing`, `r-golang-sqlite`. This keeps them apart from built-in and plugin skills with the same name, such as Claude Code's own `code-review` and `security-review`.

Both agents take the skill's name from the `name:` field in `SKILL.md`, so renaming the folder is not enough. `sync` applies one fixed rewrite to each copied skill, and nothing else:

1. The folder becomes `vendor/r-<name>/`.
2. The `name:` line becomes `name: r-<name>`.
3. In `.md` files, a mention of another installed skill in quotes or backticks (`"grilling"`, `` `code-review` ``) gets the prefix. Mentions of skills that are not installed stay as they are.

The manifest key is the prefixed name, and `upstream_name` keeps the original.

### Dependencies and exclusions

- **`grill-me` needs `grilling`.** It only calls that skill, so both are in `core`. `grill-me` can only be started by the user (`/r-grill-me`).
- **`code-review` and `security-review` clash with Claude Code built-ins.** The `r-` prefix solves this.
- **`domain-modeling` owns ADRs and `GLOSSARY.md`.** `documentation-and-adrs` also has ADR rules (another folder and template, and it keeps old ADRs). The project `AGENTS.md` routes ADRs to `r-domain-modeling`.
- **`golang-database` is replaced by two custom skills.** It forbade schema work and SQL features such as triggers and row-level security, required mocks in database tests, and covered MySQL. `r-golang-postgres` and `r-golang-sqlite` keep its good rules and follow the database rules below.
- **`golang-testing` is replaced by a custom skill.** It mocked the database with `testify/mock`, scaffolded a test per function with `gotests`, and used a separate schema and `time.Sleep` in integration tests. `r-golang-testing` keeps its Go mechanics and leaves what to test to `r-writing-tests`.
- **`golang-observability` is replaced by a custom skill.** Its definition of done required metrics, spans, dashboards and product-analytics events for every feature, it promoted the author's `slog` handler libraries, and its `otelslog` example drops all log output when no OpenTelemetry log pipeline is set up. `r-golang-observability` starts with `slog` and adds Prometheus, OpenTelemetry or pprof only when the project uses them or the user asks.
- **`supabase-postgres-best-practices` is left out.** Almost all of it is general Postgres advice that `r-golang-postgres` already covers, and it asks to be loaded before writing migrations. Its Supabase-specific advice on row-level security is in `r-golang-postgres/references/pgx.md`.
- **`postgres-database-migration` (timescale/pg-aiguide) is left out.** It writes migrations, which the database rules forbid. TimescaleDB practices are in `r-golang-postgres/references/timescale.md` instead.
- **`code-review` expects an issue tracker.** Upstream sets this up with `/setup-matt-pocock-skills`, which is not included. The project `AGENTS.md` names the tracker instead.
- **`nuxt` describes Nuxt 5.** Some projects use Nuxt 4, so the project `AGENTS.md` states the version.
- **Svelte is left out.** The `svelte` profile was dropped; add it back later if a project needs it.
- **`golang-how-to` is left out.** It routes to the full Go pack, most of which is not installed here. `AGENTS.md` does the routing.
- **Impeccable is not copied.** It includes an engine binary and an optional hook, so install it per frontend project with `npx impeccable install`.

### Added after version 1

- `playwright-best-practices`, once a project has a UI to test
- `workers-best-practices` and `wrangler`, for Cloudflare projects
- `semgrep` and `supply-chain-risk-auditor`, before a launch
- `copywriting`, `seo-audit` and `pricing`, for a marketing site

## Requirements

The tool is one Bash script, `bin/skills`, that depends only on `git` and `jq`. It must run on macOS with the system Bash (3.2) and on Linux.

### Manifest

`skills.json` is the only place that lists skills. The script reads everything from it.

```json
{
  "budget_chars": 12000,
  "sources": {
    "samber-go": {
      "repo": "https://github.com/samber/cc-skills-golang",
      "commit": "545e9d9aaf00df6a5ac8ff6c7bb3f977a6621bbf",
      "license": "MIT",
      "license_files": ["LICENSE"]
    }
  },
  "skills": {
    "r-golang-safety": {
      "source": "samber-go",
      "path": "skills/golang-safety",
      "upstream_name": "golang-safety"
    },
    "r-grill-me": {
      "source": "mattpocock",
      "path": "skills/productivity/grill-me",
      "upstream_name": "grill-me",
      "requires": ["r-grilling"]
    },
    "r-golang-testing": { "source": "custom" }
  },
  "profiles": {
    "go": ["r-golang-safety", "r-golang-testing"]
  }
}
```

This sample is shortened. The real file holds every source, skill and profile listed above. A skill whose licence differs from its source's lists its own `license` and `license_files`, where `license_files` maps each local file name to its upstream path.

### Commands

| Command | What it does |
| --- | --- |
| `skills sync` | Fetches each source at its fixed commit and rebuilds `vendor/`, including licence files, and applies the `r-` rewrite |
| `skills link <profile>... [--global] [--copy]` | Adds the profiles to this project, or to all projects |
| `skills unlink <profile>... [--global]` | Removes only what `link` created, except skills another linked profile still needs |
| `skills list` | Shows linked skills, their scope, and total description size |
| `skills outdated` | Shows which sources have newer commits that touch skills in use |
| `skills diff <source>` | Shows the upstream changes to those skills since the fixed commit |
| `skills check` | Runs the checks below and exits non-zero on failure |

### Behaviour rules

1. `link` gives the same result however many times it runs.
2. `link` and `unlink` never overwrite or delete a file, folder or link they did not create. On a clash, they stop, name the path and change nothing.
3. Project symlinks point into the home folder, so `link` adds them to `.git/info/exclude`. With `--copy`, files are left for the user to commit.
4. `link` also links each skill named in `requires`.
5. `sync` stops if `vendor/` has uncommitted changes.
6. No command runs a script that came from upstream.
7. An update is always manual: read `skills diff`, change the commit in `skills.json`, run `sync`, run `check`, then commit.

### Checks

| Check | Result |
| --- | --- |
| Each skill has a `SKILL.md` with `name` and `description` | Fail if missing |
| Folder name matches `name`, and both start with `r-` | Fail if different |
| Skill names are unique across `vendor/` and `custom/` | Fail if repeated |
| Each skill in `requires` and in a profile exists | Fail if missing |
| Each copied skill has its licence, and NOTICE where upstream has one | Fail if missing |
| `vendor/` matches the fixed commits plus the `r-` rewrite | Fail if edited by hand |
| `core` plus any one project's profiles stays under 12,000 description characters | Warn if over |
| A skill mentions another skill that is not installed | Warn |
| A skill contains a script or binary | List it for review |

The 12,000-character limit is a starting value, about 3,000 tokens. Codex caps its starting skill list at [2% of the context window, or 8,000 characters when the window is unknown](https://learn.chatgpt.com/docs/build-skills), and shortens descriptions beyond that.

## Custom skills

| Skill | Profile | What it does |
| --- | --- | --- |
| `r-writing-tests` | `core` | Writes a small set of tests after the code works, chosen by risk, each with one reason to fail |
| `r-golang-observability` | `go` | `slog` setup, request logging, no personal data in logs, and Prometheus, OpenTelemetry and pprof only when wanted |
| `r-golang-testing` | `go` | Go test mechanics: layout, table tests, `t.Parallel`, fakes for external services, `synctest`, `goleak`, `-race`, fuzzing, `httptest` |
| `r-golang-postgres` | `postgres` | Go with PostgreSQL, Supabase and TimescaleDB through `pgx` |
| `r-golang-sqlite` | `sqlite` | Go with SQLite through `database/sql` |

Each `SKILL.md` stays under 2,500 tokens, with a description under 500 characters. Detail goes in `references/`. Custom skills have no `allowed-tools` line.

### Database rules

Both database skills apply the same rules:

- **No migrations in development.** The schema is one file, such as `db/schema.sql`, applied by code. A schema change edits that file and rebuilds the development database.
- **Django owns the schema in deployment.** Django models define it and `makemigrations` generates the migrations. The Go service uses the tables and does not own them.
- **The agent never writes a migration by hand.** Before a schema change it asks whether a migration is needed, and makes one only if the user says yes.
- **SQL features are allowed:** views, triggers, functions, CTEs, JSON, generated columns, partial indexes, row-level security and TimescaleDB hypertables, kept in the schema file.
- **No mocks in database tests.** Tests run against a real Postgres (container or `TEST_DATABASE_URL`) or a real SQLite file.
- **Errors** follow `r-golang-error-handling`. **Tests** follow `r-writing-tests`.
- **MySQL and SQL Server are out of scope.**

### r-golang-sqlite

Written from the SQLite and driver docs, not copied from the public SQLite skills, because the two reviewed have no top-level licence. It covers:

- **Connections:** one write pool with `SetMaxOpenConns(1)` and a separate read pool with `query_only`
- **Settings:** WAL mode, `busy_timeout`, `foreign_keys` and `synchronous`, set in the connection string so they reach every new connection
- **Transactions:** `BEGIN IMMEDIATE` for writes through `_txlock=immediate`, short transactions, and retries on `SQLITE_BUSY` and `SQLITE_BUSY_SNAPSHOT`
- **Schema:** `STRICT` tables in the development schema file
- **Backups:** `VACUUM INTO` or the backup API, never a plain copy of a live database file
- **Logging:** slow queries and lock waits through `slog`, with no query arguments in logs
- **Tests:** a concurrent read and write test against a real file, not only `:memory:`
- **Drivers:** `modernc.org/sqlite` for new projects, and `mattn/go-sqlite3` where a project already uses it. `references/drivers.md` has both.

The connection strings, `_txlock=immediate`, `STRICT` and `VACUUM INTO` were tested with `modernc.org/sqlite` v1.64.0 and `mattn/go-sqlite3` v1.14.53.

### r-golang-postgres

Covers `pgxpool` setup, parameters, scanning, NULLs, keyset pagination, `CopyFrom` and batches, transactions with `FOR UPDATE`, Serializable with retries, Postgres error codes, a slow-query tracer, Supabase poolers, row-level security and tests with `testcontainers-go`. `references/timescale.md` covers hypertables, columnstore, retention, continuous aggregates and time-series queries from Go. Its SQL was tested on TimescaleDB 2.32.2.

## Project routing template

`templates/AGENTS.md` is copied into a project and trimmed to its stack. It holds short rules only; the detail stays in the skills.

```md
## Skills
- New feature: use `r-create-prd` before writing code.
- After an implementation works: use `r-writing-tests`.
- Go code: use the matching `r-golang-*` skill.
- Go with Postgres, Supabase or TimescaleDB: use `r-golang-postgres`.
- Go with SQLite: use `r-golang-sqlite`.
- Schema change: ask whether a migration is needed. Never write a migration by hand.
- Logging, metrics or tracing: use `r-golang-observability`.
- New screen: use `r-frontend-design`.
- Vue code: use `r-vue-best-practices`. Nuxt app: also use `r-nuxt`.
- Architecture decision (ADR) or domain terms: use `r-domain-modeling`. It owns `docs/adr/` and `GLOSSARY.md`; do not use the ADR rules in `r-documentation-and-adrs`.
- User-facing docs: use `r-simple-english` in strict mode.
- Login, payments or user input: run `r-security-review` before merge.

## Project facts
- Issue tracker: <GitHub Issues, Linear, or none>
- Nuxt version: <4 or 5>. `r-nuxt` describes Nuxt 5. On Nuxt 4, follow the project's code and the Nuxt 4 docs where they differ: Nitro v2, auto-imported server utilities, untyped routes.
- Test command: <command>
- Lint command: <command>
```

The project's `CLAUDE.md` starts with `@AGENTS.md`, so both agents follow the same rules.

These rules guide the agent but do not force it. A rule that must never be broken belongs in a hook or CI check in the project.

## Build order

Each step leaves the repo usable.

1. **Set up the repo.** Create the layout, `README.md`, `AGENTS.md`, `CLAUDE.md` and a complete `skills.json`. Save this PRD as `docs/PRD.md`.
2. **Copy the skills.** Build `sync` and `check`, then commit the 17 upstream skills with their licences, and `r-writing-tests`.
3. **Link them.** Build `link`, `unlink` and `list`, and test both agents.
4. **Write `r-golang-testing`, `r-golang-observability`, `r-golang-postgres` and `r-golang-sqlite`.** Add them to their profiles and finish `templates/AGENTS.md`.
5. **Try it on one real project.** Use it for a week, then remove skills that never trigger or trigger wrongly.
6. **Handle updates.** Build `outdated` and `diff`, and run `check` in CI.

## Acceptance tests

Version 1 is done when all of these pass:

- [ ] On a clean machine, clone plus `link core --global` takes under one minute.
- [ ] After `link go postgres`, Claude Code and Codex both list the 6 project skills and the 12 core skills.
- [ ] Running `link` twice changes nothing the second time, and `git status` in the project stays clean.
- [ ] `link` stops without changes when a real folder with the same name already exists.
- [ ] `unlink go` removes the 5 Go skills and leaves every other skill in place.
- [ ] `sync` on a fresh clone reproduces `vendor/` exactly.
- [ ] `check` fails when a file in `vendor/` is edited or a licence is removed.
- [ ] Asked to add a SQLite write path in Go, each agent picks `r-golang-sqlite` unprompted in at least 4 of 5 fresh sessions.
- [ ] The script tests pass on macOS and Linux.

## Risks

| Risk | Response |
| --- | --- |
| An upstream skill contains harmful or poor instructions | Fixed commits, a read-through before first use, and a diff before each update |
| Codex does not find symlinked skills, as [one user reported in April 2026](https://community.openai.com/t/local-skills-in-agents-skills-are-no-longer-discovered-in-new-codex-sessions/1379522) | Test in step 3; use `--copy` for Codex if it fails |
| The wrong skill triggers, or none does | Tighten the routing in `AGENTS.md`, then remove or replace the skill |
| The repo grows until context cost matters again | The size check, and a review of unused skills after the trial week |
| Copied skills go stale | Run `skills outdated` monthly |

## Open decisions

| Decision | Default if not decided | Needed by |
| --- | --- | --- |
| Which project to try first | A Go service that uses Postgres or SQLite | Step 5 |
| Whether teammates will use the repo | Personal use, with symlinks | Step 3 |
