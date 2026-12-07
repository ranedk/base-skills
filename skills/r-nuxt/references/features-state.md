---
name: state-management
description: useState composable and SSR-friendly state management in Nuxt
---

# State Management

## useState

Shared by key across components, created per request on the server, and serialized into the payload so the client starts with the server value. Wrap it in a composable so the key and type live in one place:

```ts
// app/composables/useUser.ts
export const useUser = () => useState<User | null>('user', () => null)
```

- Never use a module-level `ref` or `reactive` for shared state: on the server it is shared by every request and leaks data between users.
- Values must be JSON-serializable (no functions, class instances, `Map`, circular refs). Nuxt's payload handles `Date`, `Set` and refs, but plain objects are safest.
- Never put secrets in state; the payload ships to the browser.

## Initializing once

`callOnce` runs a function once per request on the server and is skipped on hydration; use it for side effects that fill state or a store. `useAsyncData` is for returning data, not side effects.

```ts
await callOnce(async () => {
  useUser().value = await $fetch<User>('/me', { baseURL: apiBase })
})
```

`callOnce('key', fn, { mode: 'navigation' })` reruns on every navigation.

## clearNuxtState

`clearNuxtState('user')`, an array of keys, or no argument for all. In Nuxt 5 it resets to the `useState` init value; Nuxt 4 sets it to `undefined`.

## Pinia

Install with `npx nuxi module add pinia`. Stores in `app/stores/` are auto-imported. Pinia state is request-scoped and serialized like `useState`. Fill stores with `callOnce`, not `useAsyncData`. In setup stores, return every state ref, or it will not be serialized or hydrated.
