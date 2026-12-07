---
name: built-in-components
description: NuxtLink, NuxtPage, NuxtLayout, and other built-in Nuxt components
---

# Built-in Components

## NuxtLink

Use for internal and external links; it adds `rel="noopener noreferrer"` to external links and prefetches internal pages when visible. `:prefetch="false"` disables, `prefetch-on="interaction"` defers. `external` forces a full page load (needed for links to server routes or files in Nuxt 4; Nuxt 5 falls back to a full load for unmatched paths).

## NuxtPage and NuxtLayout

```vue
<!-- app/app.vue -->
<template>
  <NuxtRouteAnnouncer />
  <NuxtLoadingIndicator />
  <NuxtLayout>
    <NuxtPage />
  </NuxtLayout>
</template>
```

- `<NuxtPage :page-key="route => route.fullPath" />` forces a remount when the query changes; by default pages remount on param changes only.
- A page or layout must have a single root element for route transitions to work.
- Set transitions in `app.pageTransition` / `app.layoutTransition`, or per page in `definePageMeta`.

## NuxtErrorBoundary

Catches client-side errors in its subtree:

```vue
<NuxtErrorBoundary @error="log">
  <Widget />
  <template #error="{ error, clearError }">
    <p>{{ error.message }}</p>
    <button @click="clearError">Retry</button>
  </template>
</NuxtErrorBoundary>
```

`clearError` alone re-renders the same broken subtree; change the state that caused the error first. For full-page errors, use `app/error.vue` with `clearError({ redirect: '/' })`.

## ClientOnly

Renders its slot only after mount; `#fallback` renders on the server. Use it for components that touch `window` or third-party DOM libraries. `<Teleport>` renders during SSR only with `to="#teleports"`; other targets need a `<ClientOnly>` wrapper.

## NuxtIsland

Server components render in an isolated Vue app. Inside an island, `useRoute()` reflects the island request, not the page; pass route data in props. Props travel as GET query parameters (logged, cached by CDNs). `provide`/`inject` does not cross the boundary. Treat props as untrusted: never spread `route.query` onto an island.

## Announcers (accessibility)

`<NuxtRouteAnnouncer>` announces the page `<title>` on navigation. `<NuxtAnnouncer>` (4.4.2+) is a live region for manual messages, driven by `useAnnouncer()`:

```ts
const { polite, assertive } = useAnnouncer()
assertive('Error: form is invalid') // interrupts the screen reader
```

`polite` waits for silence. Add `<NuxtAnnouncer />` once in `app.vue`.
