---
name: ssr-best-practices
description: Avoiding SSR context leaks, hydration mismatches, and proper composable usage
---

# SSR Best Practices

These apply when `ssr` is on (the default). With `ssr: false`, only the composable context rules matter (see features-composables).

## State leaks between requests

The server process handles many users. Anything at module scope is shared by all of them:

```ts
// Wrong: one ref for every request on the server
const user = ref<User | null>(null)
export const useUser = () => user

// Right: per request, hydrated on the client
export const useUser = () => useState<User | null>('user', () => null)
```

The same applies to caches, API clients holding a token, and a Pinia store called at module scope.

## Hydration mismatches

The client's first render must produce the same HTML as the server. Common causes:

- Browser APIs in setup or templates (`localStorage`, `window.innerWidth`, `navigator.language`). Use `useCookie` for preferences the server must know, CSS media queries for layout, or read the value in `onMounted`.
- Values that differ per call: `Math.random()`, `Date.now()`, locale or timezone formatting. Create them once with `useState('k', () => Math.random())`, or format on the client only.
- Data fetched with `$fetch` in setup: the client refetches and may get a different result. Use `useFetch`.
- Invalid HTML nesting (`<div>` inside `<p>`, `<a>` inside `<a>`): the browser repairs it before hydration.
- iOS Safari turns phone numbers, dates and addresses into links. Add `{ name: 'format-detection', content: 'telephone=no, date=no, email=no, address=no' }` to `app.head.meta`.

When content must differ, render it client-only:

```vue
<ClientOnly>
  <LocalTime :at="post.createdAt" />
  <template #fallback><span>{{ post.createdAt }}</span></template>
</ClientOnly>
```

## Browser-only code

- Run DOM and browser-library code in `onMounted`, which runs only on the client.
- Import a library that touches `window` at load time dynamically inside `onMounted`, or wrap its component in `<ClientOnly>` or name it `*.client.vue`. A top-level `import` breaks the server render.
- `import.meta.client` / `import.meta.server` guard code and are tree-shaken. A branch that renders different markup still causes a mismatch.
- Name a plugin `*.client.ts` for browser-only setup (analytics, error reporting).

## Server-only data

`runtimeConfig` keys outside `public` exist only on the server; reading them in a component returns `undefined` on the client. Anything put in `useState` or returned from `useFetch` is serialized into the page, so never put secrets there.

## Prefetch and deferred work

Prefetch hints for lazy chunks render as `data-href` and activate after `onNuxtReady` (`experimental.deferPrefetchHints: false` prefetches at once). To stop a chunk group being prefetched, set `chunk.prefetch = false` in the `build:manifest` hook. Defer heavy client work with `onNuxtReady(() => import('big-lib'), { timeout: 2000 })`.
