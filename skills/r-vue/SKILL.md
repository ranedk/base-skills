---
name: r-vue
description: Vue 3 with the Composition API, `<script setup lang="ts">`, Pinia and Vue Router - reactivity, SFC structure, component boundaries, props and events, composables, and performance. Use for any Vue task or .vue file. For Nuxt apps, also use r-nuxt.
---

# Vue

Default stack: Vue 3, Composition API, `<script setup lang="ts">`. Use the Options API or JSX only where the project already does.

## Read first

Before any Vue task, read and keep in mind: [reactivity](references/reactivity.md), [sfc](references/sfc.md), [component-data-flow](references/component-data-flow.md), [composables](references/composables.md).

## Foundations

- **State:** keep source state minimal (`ref`, `reactive`) and derive the rest with `computed`. Watchers only for side effects. No expensive work in templates.
- **SFCs:** `<script>`, then `<template>`, then `<style>`. Templates stay declarative; branching and derivation go in the script. No `v-html` with user content.
- **Data flow:** props down, events up. `v-model` only for real two-way contracts. Typed `provide`/`inject` with an `InjectionKey` for dependencies that intermediate components only pass through. Type every contract with `defineProps` and `defineEmits`.
- **Composables:** for substantial stateful behaviour, including single-use workflows. Plain functions for pure calculations. Return the state and actions a consumer needs, not internals. DOM work and cleanup stay with the UI or composable that owns them.

## Component boundaries

For a new feature or a structural refactor, sketch the responsibilities, who owns each piece of state, and the contracts between them before coding. For a local fix, keep the existing boundaries.

- Split by behaviour that changes together, not by page or by file length. Single-use components are fine when they hide real complexity.
- If a split needs a lot of prop forwarding or callbacks both ways, move state to the UI that owns it before adding context. Merge only when the boundary hides nothing.
- Pass cohesive groups of inputs, never a whole controller object or a catch-all event.

## Only when needed

Load a reference only when the requirement exists:

- Parent controls child layout: [slots](references/component-slots.md). Wrapper components: [fallthrough attrs](references/component-fallthrough-attrs.md).
- [KeepAlive](references/component-keep-alive.md), [Teleport](references/component-teleport.md), [Suspense](references/component-suspense.md), [async components](references/component-async.md).
- Motion: [Transition](references/component-transition.md), [TransitionGroup](references/component-transition-group.md), [class-based](references/animation-class-based-technique.md), [state-driven](references/animation-state-driven-technique.md).
- [Directives](references/directives.md), [render functions](references/render-functions.md), [plugins](references/plugins.md), [app-wide state](references/state-management.md).

## Performance, after behaviour works

[Large lists](references/perf-virtualize-large-lists.md), [static subtrees](references/perf-v-once-v-memo-directives.md), [components in hot lists](references/perf-avoid-component-abstraction-in-lists.md), [updates that run too often](references/updated-hook-performance.md).

## Before finishing

- Behaviour matches the requirement, checked with the project's tests or by running it.
- Each piece of state has one owner and a clear lifetime; side effects clean up with their owner.
- A typical future change would touch one component or composable, not a chain of forwarding edits.
- Refactors keep existing behaviour, including pending work.
