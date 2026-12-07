---
name: composables-auto-imports
description: Auto-imported Vue APIs, Nuxt composables, and custom utilities
---

# Composables Auto-imports

Vue APIs, Nuxt composables, and top-level exports of `app/composables/`, `app/utils/` and `shared/utils/` are auto-imported. Explicit imports come from `#imports`. Scanning rules are in core-directory-structure.

## Calling context

Nuxt composables (`useRuntimeConfig`, `useState`, `useNuxtApp`, `useRoute`, `useCookie`, ...) need the Nuxt instance. They work synchronously inside `<script setup>`, `setup()`, `defineNuxtPlugin`, `defineNuxtRouteMiddleware`, and other composables called from those. They fail ("Nuxt instance unavailable") at module scope and after an `await` in your own async functions:

```ts
export function useApiBase() {
  const config = useRuntimeConfig() // inside the function, not at module scope
  return config.public.apiBase
}
```

The build restores the context after `await` in `<script setup>`, `defineNuxtPlugin` and `defineNuxtRouteMiddleware`, but not in your own async functions. Read composables before the first `await`, or wrap later calls:

```ts
export async function useLoadProfile() {
  const nuxtApp = useNuxtApp()
  const profile = await $fetch<Profile>('/me')
  return nuxtApp.runWithContext(() => useState('profile', () => profile))
}
```

## Useful built-ins

- `useCookie(name, opts)`: SSR-safe reactive cookie; writes during SSR set the response cookie.
- `useRequestHeaders(['cookie'])`, `useRequestURL()`, `useRequestEvent()`: request data during SSR (empty on the client).
- `useHead` / `useSeoMeta`: head tags; reactive values must be refs or getters.
- `onNuxtReady(cb, { timeout })`: client-only, after hydration when the browser is idle. Use for heavy, non-critical setup.
- `useAnnouncer()`: see features-components.

## Third-party presets

```ts
export default defineNuxtConfig({
  imports: {
    presets: [{ from: 'date-fns', imports: ['format', 'parseISO'] }],
  },
})
```

`imports: { scan: false }` stops directory scanning; `autoImport: false` disables all auto-imports.
