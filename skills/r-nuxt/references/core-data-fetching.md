---
name: data-fetching
description: useFetch, useAsyncData, and $fetch for SSR-friendly data fetching
---

# Data Fetching

- `useFetch(url, opts)`: component data. Runs on the server during SSR, reuses the payload on hydration.
- `useAsyncData(key, handler)`: same, for any async function.
- `$fetch`: event handlers (clicks, submits). In setup it runs twice under SSR (server, then client).
- `createUseFetch` / `createUseAsyncData`: typed custom composables with baked-in defaults.

## await and lazy

`await` does not change the server HTML; SSR always waits. It changes the client: with `await`, client navigation waits for the data; without it, `data` starts at the default and you handle `status`. Use `lazy: true` (or `useLazyFetch`/`useLazyAsyncData`) to say non-blocking. Awaiting a lazy call does not block navigation.

`data` is a `shallowRef` by default: mutating `data.value.items.push(x)` does not trigger updates. Replace the value, or pass `deep: true`.

## Reactive inputs

Refs in `query`, `body` or a getter URL are watched and refetch on change. A plain value read once in setup is not:

```ts
const page = ref(1)
const route = useRoute()
const { data } = await useFetch(() => `/api/posts/${route.params.id}`, {
  query: { page },
})
```

## Keys

The `useFetch` key is derived from the URL, options and source location, so two identical calls in different components make two requests. To share, pass the same `key` and read it elsewhere with `useNuxtData(key)`. With `useAsyncData`, the key must include every input (route param, filter, locale); use a getter so it updates:

```ts
const { data } = await useAsyncData(
  () => `post-${route.params.id}`,
  (_nuxtApp, { signal }) => $fetch(`/api/posts/${route.params.id}`, { signal }),
)
```

Calls sharing a key must use the same handler, `deep`, `transform`, `pick`, `getCachedData` and `default`, or Nuxt warns and data clashes. `refreshNuxtData(key?)` and `clearNuxtData(key?)` act globally.

## Calling a separate API (Go backend)

Typed routes only cover Nuxt's own server routes. An external API path or full URL resolves to `unknown`, so give the type:

```ts
const { data } = await useFetch<Post[]>('/posts', { baseURL: apiBase })
```

`useFetch` forwards the incoming request's cookies and headers only to Nuxt's own routes during SSR. For an external API, forward them yourself:

```ts
const headers = useRequestHeaders(['cookie', 'authorization'])
const { data } = await useFetch<User>('/me', { baseURL: apiBase, headers })
```

## createUseFetch

Must be an exported declaration in `app/composables/` (Nuxt injects keys at build time). An object sets defaults the caller can override; a function sets options that override the caller's and runs in setup context, so it may call composables:

```ts
// app/composables/useAPI.ts
export const useAPI = createUseFetch(callerOptions => ({
  ...callerOptions,
  baseURL: useRuntimeConfig().public.apiBase,
  onResponseError({ response }) {
    if (response.status === 401) navigateTo('/login')
  },
}))
```

```ts
const { data } = await useAPI<Post[]>('/posts')
```

Use these factories instead of hand-written wrappers around `useFetch`.

### Addons and middleware (4.6+)

Both factories take `addons` built with `defineUseFetchAddon` / `defineUseAsyncDataAddon`. `setup(options)` runs before the call (typed extra options via `UseAsyncDataAddonOptions<{...}>`); its returned function runs after and may extend the result. Addons run in array order; duplicates run once.

```ts
const polling = defineUseAsyncDataAddon({
  setup: (options: UseAsyncDataAddonOptions<{ pollEvery?: number }>) => {
    if (import.meta.server || !options.pollEvery) return
    return (asyncData) => {
      const id = setInterval(() => asyncData.refresh(), options.pollEvery)
      onScopeDispose(() => clearInterval(id))
    }
  },
})
export const usePolledAsyncData = createUseAsyncData({ addons: [polling] })
```

`useAsyncData`/`useFetch` also accept `middleware: [(next, { signal }) => Promise]`, which must match across calls sharing a key.

## getCachedData

Return `undefined` to run the handler. Returning stale data blocks refreshes, so skip the cache on manual refreshes:

```ts
getCachedData(key, nuxtApp, { cause }) {
  if (cause === 'refresh:manual' || cause === 'refresh:hook') return undefined
  return nuxtApp.payload.data[key] ?? nuxtApp.static.data[key]
}
```

## Typed server routes (Nuxt 5)

For Nuxt's own `server/` routes, `$fetch` and `useFetch` are typed from the handler's return type per method; validated `body`/`query` are enforced at the call site.

- The `params` option is removed; use `query`.
- A runtime-built path resolves to `unknown`; pass a type argument.
- `experimental.strictRouteTypes: true` makes unknown paths an error.
- Declare routes Nuxt cannot see by augmenting `ServerRoutes`:

```ts
// shared/server-routes.d.ts
import type { Endpoint } from 'nuxt/app'

declare module '@nuxt/schema' {
  interface ServerRoutes {
    '/api/hello': { [Endpoint]: { GET: { response: { message: string } } } }
  }
}
```

`useFetch` has no top-level `timeout` option (`useAsyncData` does); use `cache` for Fetch cache control. Prefer `status` over `pending`.
