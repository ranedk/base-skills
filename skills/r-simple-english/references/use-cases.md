# Use cases beyond documentation

Each case names the mode and the pattern.

## Error messages and CLI output

Mode: procedural. The reader is in the middle of a failure. State what happened (simple past), the cause if known, then the command or condition that fixes it.

> Before: Oops! Something went wrong while attempting to establish a connection. Please ensure your credentials are properly configured and try again.
> After: Connection to Postgres failed. The password for user `app` was not correct. Set `DB_PASSWORD` and start the server again.

## Runbooks and standard operating procedures

Mode: procedural, with no exceptions. An on-call runbook is the maintenance manual that STE was written for. Put each warning before its step.

## Incident reports and postmortems

Mode: descriptive, simple past only. Present perfect ("we have identified") hides when things happened. State what is known and write "unknown" for the rest. No hedges such as "may have impacted".

> Before: We have identified an issue that may have impacted some users' ability to access the service.
> After: Between 14:02 and 14:31 UTC, 12% of API requests failed. A deploy at 14:00 set the Postgres pool size to 2.

## Commit messages and PR descriptions

Mode: imperative subject line, descriptive body. Apply the word swaps and the 25-word limit to the body. Delete "this PR aims to".

## API changelogs and release notes

Mode: descriptive. One entry, one change, one sentence where possible. A "Breaking:" entry follows the warning pattern: "Update your calls to `/v2/users`. The `name` field is now `first_name` and `last_name`."

## Instructions for AI agents (prompts, AGENTS.md, skills)

Mode: procedural. The reader cannot ask questions.

- One instruction per sentence keeps each rule quotable.
- One word, one meaning stops the model from treating "check", "verify", and "validate" as three operations.
- A model drops a trailing condition more often than a leading one.
- A model reads "should" as optional. Write "must" or delete the rule.

## Support macros and status-page updates

Mode: descriptive. Many readers are non-native speakers.

> Before: We sincerely apologize for any inconvenience this may have caused.
> After: The API was down for 18 minutes. Uploads from this period were saved and will process today.

## Translation and localization prep

Mode: strict. One meaning per word and complete grammar remove the ambiguities that a translator, human or machine, must otherwise guess at.

## UI copy and empty states

Mode: procedural, with hard length limits. Button and label text are technical names and are exempt. Body copy follows the rules: "No projects yet. Create a project to start."
