---
name: r-create-prd
description: Write or review a lean Product Requirements Document before building a feature - summary, background, objective with key results, segments, value propositions, solution and release. Use when writing a PRD or feature spec, or reviewing an existing one.
---

# Create a PRD

The shortest document that lets the team decide what to build first and start: about one to two pages. Write a longer version only when asked.

## Before writing

If the problem, the target users or the success measure is missing, ask about them first: up to three short questions in one message, and no PRD in that reply. Ask only what only the user knows; research the rest, and cite sources next to the claims they support. Write without answers only if the user says to, and mark the gaps as assumptions.

## Sections

1. **Summary** (2-3 sentences): what, for whom, why now.
2. **Contacts:** only if known. Never list roles "to fill in".
3. **Background:** the context, and what changed to make this worth doing now.
4. **Objective:** why it matters, and 1-3 measurable key results.
5. **Segments:** who has the problem, defined by their job or problem, not demographics. Two or three at most for the first version.
6. **Value propositions,** one per segment:
   - **Who:** the segment
   - **Why:** the job and the problem in the way
   - **What before:** how they do it today, and what hurts
   - **How:** the key capability that does the job
   - **What after:** the better outcome
   - **Alternatives:** what they would use without us, and why they would choose us

   End each with a one- or two-sentence statement. The Solution must deliver the How, and the key results must measure the What after; fix any mismatch first.
7. **Solution:**
   - Key flow, if there is one
   - Must-have features, a line or two each
   - Technical shape when it matters: services, new tables or columns, external services. Do not write migrations; note "schema change" and leave the migration question to implementation.
   - Assumptions and open questions, marked as such
8. **Release:** what is in the first version, what comes later, what is explicitly not done, and relative timeframes.

## Rules

- A section with little to say gets a line. No "TBD", no padding.
- Never invent facts. Unknowns go under assumptions.
- A number or a named user group beats an adjective.
- Short sentences, no jargon.
- Describe the plan as it stands, not how the discussion got there.
- Save as `docs/PRD-<name>.md` unless the project keeps PRDs elsewhere.
- In the reply, not the document, list in one line what you left out on purpose.

## Reviewing a PRD

Return the gaps first, then the cuts: anything that blocks a decision on the first version, missing segments or value propositions, a Solution that does not deliver the How, key results that do not measure the What after, assumptions stated as facts, and text the team does not need.
