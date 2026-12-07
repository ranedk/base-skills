# Strict mode: the dictionary discipline

The official dictionary (about 900 approved words and 1,200 rejected words) is copyrighted by ASD and is not reproduced here. This file gives the rules that depend on it and the rulings that software writers meet most. When you say that no tool guarantees compliance, also say that this index is incomplete and that full compliance needs the official dictionary (free at asd-ste100.org).

## Rules that exist only with the dictionary

| Rule | Instruction |
|---|---|
| 1.1 | Use only approved words, technical nouns, or technical verbs. |
| 1.2 | Use an approved word only as its listed part of speech. |
| 1.3 | Use an approved word only with its approved meaning. |
| 1.4 | Use only the approved forms of verbs and adjectives. |
| 1.6 | Use an unapproved word only when it is a technical noun or part of one. |
| GR-5 | Avoid false friends: words that look like a word in the reader's language but mean something else. |
| GR-8 | Use the possessive apostrophe only when you are sure that it is correct. If unsure, write "the file of the user". |

Rules 3.1 and 9.2 are in `rule-catalog.md`. The dictionary introduction of Issue 9 has a quick-reference list of approved verbs.

## Part-of-speech rulings

| Word | Ruling |
|---|---|
| test, check, work | Noun only. "Do a test", not "test the handler". |
| help | Verb only. For the noun, write "aid": "with the aid of". |
| fall (noun) | Rejected. For a reduction in value, write "decrease": "Latency decreased." |
| follow | "To come after" only, never "obey". Write "obey the instructions". |
| above, below | Physical positions only. For limits, write "more than", "less than". |

## Rulings on common software verbs

| You wrote | Dictionary status | Use instead |
|---|---|---|
| check (verb), verify, confirm, ensure | All rejected as verbs | Route by intent: `make sure that` (a state), `examine` (look for faults: "examine the log"), `measure` (get a value), or the noun: "do a check of". |
| validate | Not in the dictionary | Legal as a technical verb (Rule 1.12), or replace with `make sure that`. |
| delete, drop (verb), destroy | All rejected as dictionary verbs | `erase` (data), `remove` (physical). In computer contexts `delete` is also a legal technical verb (Rule 1.12). Do not use `drop` or `destroy`. SQL `DROP TABLE` stays: it is quoted text. |
| remove | Approved verb | Keep it. |
| run, execute | Both rejected | `operate` for run, `do` for execute. |
| invoke, launch | Not in the dictionary | Legal as technical verbs (Rule 1.12). |
| display (verb), render, present (verb) | All rejected | `show` covers most software cases. Official alternatives: render → `make`, present → `give`. |
| issue | Not in the dictionary | Use as a technical noun, or replace with `problem` (approved). |
| failure | Rejected, except as a technical noun for performance loss | "a failure of the replica". |
| error, problem | Approved nouns | Keep them. |

## Recurring errors the standard names

These are in addition to the swaps in `word-swaps.md` (however, therefore, since, perform, avoid, now).

| You wrote | STE writes |
|---|---|
| any | Delete it, or restructure: "if you have any questions" → "if you have questions" |
| need to, have to | Imperative in procedures ("install"). "It is necessary to" in descriptive text. |
| insert | put (SQL `INSERT` stays: it is quoted text) |
| reach | get, get to |
| repeat | do … again |
| acceptable | permitted. Better, give the limit: "a latency of less than 200 ms" |
| complete (adjective) | completed |
| the example below, the section above | Name the target, or write "the example that follows" |

## Strict self-check

Add these steps to the self-check in SKILL.md:

1. Search the draft for each word in the tables above. Replace each hit with the approved word.
2. Search for phrasal verbs ("set up", "go down"). Replace each with the one-word verb (Rule 9.3).
