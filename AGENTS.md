# Working on agent-skills

This repo holds skills for Claude Code and Codex, for Go services on PostgreSQL, Supabase or SQLite, with an optional Vue or Nuxt frontend. `skills.json` lists every skill and profile; `README.md` explains the profiles and `bin/skills`. `templates/AGENTS.md` is the starter routing file for projects.

## Writing a skill

- Name it `r-<name>`. The `name:` in `SKILL.md` matches the folder name.
- Write only what the agent would get wrong without the skill. Cut general advice it already follows.
- Every example is in Go, or Vue in the frontend skills. Nothing generic to other languages.
- One skill owns each topic. Others name it (`r-go-errors`) instead of repeating it.
- `SKILL.md` stays under about 1,000 words, with a description under 500 characters that says what the skill covers and when to use it. Detail the agent needs only sometimes goes in `references/`.
- No `allowed-tools` lines, and no scripts or binaries.
- Compile and run every Go example (`go vet`, and `go test -race` where it has behavior) before committing. Type-check Vue and TypeScript examples with `vue-tsc`, and Nuxt examples in a Nuxt app after `nuxi prepare`. Name tested library versions in the skill.

## Rules every skill follows

- Never write database migrations by hand. Ask whether a migration is needed; Django generates them in deployment. In development the schema is one file.
- Tests come after the code works, chosen by risk, against a real database. No mocks of the database or of the project's own packages.
- Mocks only for external services, as hand-written fakes. Tests use the database named under `Test database` in the project's `AGENTS.md`, and ask only when it is missing.
- Keyset pagination in SQL, cursor pagination in APIs. JSON field names in `snake_case`.
- Docs and ADRs describe the latest state; a changed decision gets a new ADR and the old one is deleted.
- `r-simple-english` applies to documents only, not chat replies.
- Postgres, Supabase and SQLite only. No MySQL or SQL Server.

## Changing the repo

- Add, rename or remove a skill in `skills.json` and its profile, and in `README.md`, in the same change.
- A skill that came from another project keeps the upstream license file and an `ORIGIN.md` with the source URL at a fixed commit. A merged skill lists every source.
- Every skill that loads on its own has at least two prompts in `tests/triggers.tsv`. After adding a skill or changing a description, run `tests/triggers.sh -n 3 <skill>`: it starts real Claude Code sessions, so run it by hand, not in CI. A prompt that loads no skill means the description is missing that situation.
- After changing `bin/skills`, run `tests/run.sh`. It must only change files and links it created (a symlink into `skills/`, or a copy holding `.agent-skills-copy`) and must stop without changes on any clash. The script must stay compatible with Bash 3.2: no associative arrays, `mapfile` or `${var,,}`.
- When two skills conflict, ask the user which rule wins, then add the rule to "Rules every skill follows" above.

## Documentation

- Describe the latest state only. Git keeps the history; no "was replaced" or "we dropped".
- Keep an alternative only when a decision chose against it for a reason that still guides the current state. State the method chosen and the reason.
- Document the method, then only its non-trivial parts.
- American spelling.
