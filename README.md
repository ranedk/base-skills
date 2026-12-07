# agent-skills

Skills for Claude Code and Codex, for one stack: Go services on PostgreSQL, Supabase or SQLite, with an optional Vue or Nuxt frontend. Every skill is named `r-<name>` so it never clashes with built-in or plugin skills.

**Nuxt server routes and server-side rendering are not covered yet.** Most projects use the Nuxt app as a client of the Go service and do not need SSR. `r-nuxt` describes both, but no skill decides whether a project uses Nuxt `server/` routes or SSR. Decide that per project and write it in the project's `AGENTS.md` (`templates/AGENTS.md` has a line for it).

## Profiles

| Profile | Skills | Use in |
| --- | --- | --- |
| `core` | `r-create-prd`, `r-grilling`, `r-docs`, `r-simple-english`, `r-go-design`, `r-go-errors`, `r-go-testing`, `r-go-debugging`, `r-go-review`, `r-go-security`, `r-align-entire-repo` | Every project (install globally) |
| `go` | `r-go-concurrency`, `r-go-safety`, `r-go-observability` | Go services |
| `postgres` | `r-go-postgres` | Postgres, Supabase or TimescaleDB |
| `sqlite` | `r-go-sqlite` | SQLite |
| `frontend` | `r-frontend-design`, `r-vue`, `r-nuxt` | Vue or Nuxt frontends |

`skills.json` lists the skills in each profile.

Agents load a skill on their own when a request matches its description, and any skill can be started by name (`/r-go-review` in Claude Code). `r-align-entire-repo` only starts by name: it asks which profiles to install in the project (stack matches are recommended), links them with `bin/skills`, audits the project against them, reports numbered findings, and changes only what you approve.

## Install

Needs `git` and `jq`. Works with the Bash that ships with macOS (3.2) and on Linux.

```bash
git clone <your-remote>/agent-skills ~/agent-skills
~/agent-skills/bin/skills link core --global     # every project

cd ~/code/my-service
~/agent-skills/bin/skills link go postgres       # this project only
```

Each skill is linked for Claude Code (`.claude/skills/`) and Codex (`.agents/skills/`). Project links are symlinks into this repo, so an edit here reaches every project. `link` adds them to `.git/info/exclude`.

| Command | What it does |
| --- | --- |
| `skills link <profile>... [--global] [--copy]` | Link profiles into this project, or into all projects. `--copy` writes real folders to commit for teammates or CI. |
| `skills unlink <profile>... [--global]` | Remove what `link` created, except skills another linked profile uses |
| `skills list` | Show linked profiles and skills, and their description size |

Then copy `templates/AGENTS.md` into the project as `AGENTS.md`, trim it to the stack, and add a `CLAUDE.md` containing `@AGENTS.md`.

`link` and `unlink` never change a file or folder they did not create. On a clash they stop, name the path and change nothing. An edited copy is never removed. To refresh copies after the skills change, delete them and link again. After moving this repo, run `link` again in each project: it re-points links into the old location, which `list` shows as `moved`.

## Rules the skills enforce

- The agent never writes a database migration by hand. In development the schema is one file, such as `db/schema.sql`. In deployment Django owns the schema. Before a schema change the agent asks whether a migration is needed.
- Tests are written after the code works, chosen by risk, against a real database. No mocks of the database or of your own packages.
- JSON field names are `snake_case`. Pagination is keyset in SQL and a cursor in the API.
- Docs describe the latest state only.

## Licenses

This repo is under the MIT license (`LICENSE`). Skills that started from other projects keep the upstream license file, and their `ORIGIN.md` gives the source at a fixed commit.
