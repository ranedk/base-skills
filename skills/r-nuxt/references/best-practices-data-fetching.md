---
name: data-fetching-best-practices
description: Patterns and best practices for efficient data fetching in Nuxt
---

# Data Fetching Best Practices

API details are in core-data-fetching; this file lists patterns and mistakes.

## Choose the tool

| Scenario | Use |
|----------|-----|
| Data a component renders | `useFetch` / `useAsyncData` |
| Clicks, form submits, mutations | `$fetch` |
| Several requests for one view | one `useAsyncData` with `Promise.all` |
| Shared base URL, auth header, 401 handling | `createUseFetch` |
| Side effects that fill state or a store | `callOnce` |

## Critical vs non-critical data

Await what the page needs; load the rest lazily so navigation is not blocked:

```ts
const route = useRoute()
const { data: post } = await useFetch(() => `/api/posts/${route.params.id}`)
const { data: comments, status } = useLazyFetch(() => `/api/posts/${route.params.id}/comments`)
```

Lazy data is `undefined` (or the `default`) at first, so templates must handle it.

## Parallel requests

Pass the `signal` so a superseded request is aborted:

```ts
const { data } = await useAsyncData('dashboard', async (_nuxtApp, { signal }) => {
  const [user, stats] = await Promise.all([
    $fetch<User>('/me', { baseURL: apiBase, signal }),
    $fetch<Stats>('/stats', { baseURL: apiBase, signal }),
  ])
  return { user, stats }
})
```

Two separate awaited `useFetch` calls run one after the other.

## Waiting for an input

Use `immediate: false` and `execute()` when a parameter is not known yet:

```ts
const userId = ref<string>()
const { data, execute } = useFetch(() => `/users/${userId.value}`, {
  baseURL: apiBase,
  immediate: false,
  watch: false,
})
```

## Smaller payloads

During SSR, everything in `data` is serialized into the HTML. Reduce it with `pick: ['id', 'name']` or `transform`. `transform` runs before caching, so cached data is already reduced.

## Errors

`useFetch` does not throw; check `error`. To show the error page for a missing resource, throw after the call:

```ts
const { data, error } = await useFetch<Post>(() => `/posts/${id}`, { baseURL: apiBase })
if (error.value?.status === 404) {
  throw createError({ status: 404, statusText: 'Post not found', fatal: true })
}
```

## After a mutation

Refresh the affected data instead of patching it by hand: `await refresh()` from the same call, or `await refreshNuxtData('key')` from elsewhere.

## Custom $fetch instance

For a client with interceptors, provide it from a plugin and call it through `useAsyncData`, or pass it as `$fetch` to `createUseFetch`. Calling it directly in setup fetches twice under SSR.

```ts
// app/plugins/api.ts
export default defineNuxtPlugin(() => {
  const api = $fetch.create({ baseURL: useRuntimeConfig().public.apiBase })
  return { provide: { api } }
})
```

```ts
const { $api } = useNuxtApp()
const { data } = await useAsyncData('modules', () => $api<Module[]>('/modules'))
```
