---
name: server-routes
description: API routes, server middleware, and Nitro server engine in Nuxt
---

# Server Routes

Files under `server/api/` map to `/api/*`, `server/routes/` to `/*`. A method suffix restricts the method: `users.post.ts`, `users/[id].delete.ts`. Other dotted suffixes fail in Nuxt 5 (`hello.world.ts`); add them to `nitro.scanSuffixes`. `server/middleware/` runs on every request before routes and must not return a value unless it ends the request.

## Imports (Nuxt 5)

Import server helpers from `nuxt/server`; they are not auto-imported. Your own `server/utils/` and `shared/utils/` exports still are (top-level files only; nested ones warn `NUXT_B9006`).

```ts
// server/api/posts/[id].get.ts
import { createError, defineEventHandler, getRouterParam } from 'nuxt/server'

export default defineEventHandler(async (event) => {
  const id = getRouterParam(event, 'id')
  const post = await findPost(id)
  if (!post) throw createError({ status: 404, statusText: 'Post not found' })
  return post // this return type types $fetch('/api/posts/1')
})
```

- Shared Nuxt composables in server code come from `#imports/server`, not `#imports`.
- Helpers outside `nuxt/server` (`readMultipartFormData`, `lazyEventHandler`, `defineCachedHandler`, `defineTask`, `useKV`) come from `nitro/h3`, `nitro/cache`, `nitro/task`, `nitro/kv`.
- `nuxt/server` also has `serverFetch(event, path)` (in-process fetch that forwards `cookie`/`authorization`), `matchRouteRules`, `useServerHooks()`, and `getRequestHost`/`getRequestProtocol` (pass `xForwardedHost`/`xForwardedProto` only behind a trusted proxy).
- Do not import `nuxt/server` in `nuxt.config.ts` or module setup; read `nuxt.options` there.
- `experimental.nitroAutoImports: true` restores auto-imports; `nitroLegacy: true` allows h3 v1 / `nitropack` imports (`NUXT_B9005`) while migrating.

## h3 v2 changes

- Handlers return JSON values, a `Response`, or a `ReadableStream` (no `sendStream`).
- Errors use `status`/`statusText`, not `statusCode`/`statusMessage`. `createError` from `nuxt/server` builds a `NuxtError`, which is not an `HTTPError`: check with `isNuxtError(e)` or `HTTPError.isError(e)`, not `instanceof`.
- The event is Web-standard: `event.url.pathname` (not `event.path`), `event.req.method`, `event.req.headers` (a `Headers`), `event.res.status`, `event.res.headers.set(...)`. No `event.node`.
- `useRuntimeConfig()` takes no `event` argument.
- Nitro plugins use `definePlugin` from `nitro`; the `beforeResponse`/`afterResponse` hooks are now one `response` hook.
- KV storage is `useKV()` from `nitro/kv` with `nitro.kv` mounts (was `useStorage()` / `nitro.storage`).

## Validation

`readValidatedBody` and `getValidatedQuery` take any Standard Schema (Zod, Valibot, ArkType). Invalid input returns 400 with `data.issues`, and the schema types the `body` of `$fetch` calls to this route.

```ts
const body = await readValidatedBody(event, z.object({ name: z.string() }))
```

## Sessions

`useSession` from `nuxt/server` seals a cookie (`nuxt-session`) with a secret derived from `appSecret` (`NUXT_APP_SECRET`); pass a `password` of 32+ characters to override. h3's own `useSession` from `nitro/h3` is a separate implementation with a different cookie.

```ts
const session = await useSession<{ visits: number }>(event)
await session.update(d => ({ visits: (d.visits ?? 0) + 1 }))
```

## Proxying to the Go API

To keep one origin and avoid CORS, proxy with a route rule instead of a hand-written handler:

```ts
export default defineNuxtConfig({
  routeRules: { '/api/**': { proxy: 'http://localhost:8080/**' } },
})
```

The rule needs a running Nuxt server. A `nuxt generate` build has none: proxy in the web server that serves it, or call the API's full URL with CORS enabled.
