---
name: r-frontend-design
description: Distinctive, intentional visual design for new UI or a redesign - aesthetic direction, typography, layout, motion and interface copy that do not read as templated defaults. Use when building a new screen or page, or reshaping how an existing one looks.
license: Complete terms in LICENSE.txt
---

<!-- Modified by Devendra K Rane from anthropics/skills frontend-design (Apache-2.0): shortened. See ORIGIN.md. -->

# Frontend Design

Design like a studio lead whose client rejected every proposal that felt templated. Make deliberate choices about palette, type and layout that fit this brief, and take risks where they are justified.

## Start from the subject

If the brief does not say what the product is, for whom, and what the screen's main job is, propose all three and confirm. Distinctive choices come from the subject's world: its materials, vocabulary and audience. A toy for 8-year-olds and a dashboard for analysts look nothing alike. Use real content throughout.

## Principles

- **Open with the most characteristic thing** in the subject's world: a headline, image, live demo or interaction. The big-number-plus-stats-plus-gradient hero is the default; use it only if it is truly best.
- **Typography carries the personality.** One or two families, clearly distinct if two, chosen for this project. A clear type scale. Lines under 80 characters; serif body text gets a little more line-height.
- **Avoid the generated-page tells:** one accented word in a headline, all-caps labels, labels above every block, `01 / 02 / 03` markers on content that is not a sequence.
- **Structure is information.** Borders, numbering, dividers and labels must say something about the content.
- **Motion is rare and deliberate.** One orchestrated moment beats fade-ins on every section. Motion that answers a user's action is welcome.

## Defaults to avoid unless the brief asks for them

1. Cream background, high-contrast serif, terracotta accent (near `#D97757`).
2. Near-black background with one acid-green or vermilion accent.
3. Broadsheet layout: hairline rules, zero radius, dense columns.
4. The SaaS card kit: identical rounded cards, one radius and one soft shadow everywhere, gradient washes.
5. Template chrome: tracked all-caps eyebrows, `A · B · C` meta strings, `WORD — fragment` labels, `#111` for black, monospace data labels, `→` on every link.

The brief's own words always win, including when it asks for one of these.

## Process

1. **Plan.** A compact token system: 4-6 named hex colors, typefaces and their roles, a layout concept with ASCII wireframes and alignment, and the principles that make this page unique.
2. **Review the plan against the brief.** Any part you would produce for any similar page gets revised; say what changed and why.
3. **Build.** Watch CSS specificity: type and element selectors canceling each other's spacing is a common bug.
4. **Critique.** Take screenshots if possible. Spend boldness in one place, keep the rest quiet, and remove one accessory before finishing. The quality floor, unannounced: responsive to mobile, visible keyboard focus, reduced motion respected, accessible contrast.

## Words in the interface

- Name things as users understand them: "notifications", not "webhook config".
- A button says what happens: "Save changes", not "Submit". An action keeps its name through the flow: "Publish" leads to "Published".
- Errors say what went wrong and how to fix it, without apology. An empty screen invites the next action.
- Sentence case, plain verbs, no filler. Each piece of text does one job.
