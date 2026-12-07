<!-- Copy into a project as AGENTS.md, delete lines that do not apply, and fill in the facts.
     Add a CLAUDE.md containing only "@AGENTS.md" so Claude Code reads the same rules. -->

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
- Test database: <TEST_DATABASE_URL | testcontainers-go | SQLite file in t.TempDir()>
- Nuxt server routes and SSR: <not used: the Nuxt app only calls the Go API | used for ...>
