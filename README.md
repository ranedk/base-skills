# agent-skills

Skills for Claude Code and Codex, for one stack: Go services on PostgreSQL, Supabase or SQLite, with an optional Vue or Nuxt frontend. Every skill is named `r-<name>` so it never clashes with built-in or plugin skills.

**Nuxt server routes and server-side rendering are not covered yet.** Most projects use the Nuxt app as a client of the Go service and do not need SSR. `r-nuxt` describes both, but no skill decides whether a project uses Nuxt `server/` routes or SSR. Decide that per project and write it in the project's `AGENTS.md`.

## Profiles

| Profile | Skills | Use in |
| --- | --- | --- |
| `core` | `r-create-prd`, `r-grilling`, `r-docs`, `r-simple-english`, `r-go-design`, `r-go-errors`, `r-go-testing`, `r-go-debugging`, `r-go-review`, `r-go-security` | Every project (install globally) |
| `go` | `r-go-concurrency`, `r-go-safety`, `r-go-observability` | Go services |
| `postgres` | `r-go-postgres` | Postgres, Supabase or TimescaleDB |
| `sqlite` | `r-go-sqlite` | SQLite |
| `frontend` | `r-frontend-design`, `r-vue`, `r-nuxt` | Vue or Nuxt frontends |

`skills.json` lists the skills in each profile.

## Install

The `bin/skills` script is not built yet. Until it is, link each skill by hand. For all projects:

```bash
for s in r-create-prd r-grilling r-docs r-simple-english r-go-design r-go-errors \
         r-go-testing r-go-debugging r-go-review r-go-security; do
  ln -s ~/agent-skills/skills/$s ~/.claude/skills/$s
  ln -s ~/agent-skills/skills/$s ~/.agents/skills/$s
done
```

For one project, link into `.claude/skills/` and `.agents/skills/` in the project instead, and add those paths to `.git/info/exclude`.

## Rules the skills enforce

- The agent never writes a database migration by hand. In development the schema is one file, such as `db/schema.sql`. In deployment Django owns the schema. Before a schema change the agent asks whether a migration is needed.
- Tests are written after the code works, chosen by risk, against a real database. No mocks of the database or of your own packages.
- JSON field names are `snake_case`. Pagination is keyset in SQL and a cursor in the API.
- Docs describe the latest state only.

## Licenses

This repo is under the MIT license (`LICENSE`). Skills that started from other projects keep the upstream license file, and their `ORIGIN.md` gives the source at a fixed commit.
