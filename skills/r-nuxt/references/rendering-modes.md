---
name: rendering-modes
description: Universal rendering, client-side rendering, and hybrid rendering in Nuxt
---

# Rendering Modes

- **Universal (default, `ssr: true`)**: server renders HTML, client hydrates. Setup code runs on both sides.
- **Client-side (`ssr: false`)**: no server render; build with `nuxt generate` and serve static files. `useFetch` runs only in the browser, payload extraction is off, and SSR hydration rules do not apply. Show a loader with `app/spa-loading-template.html` (see core-directory-structure).
- **Hybrid**: per-route rules.

## Route rules

```ts
export default defineNuxtConfig({
  routeRules: {
    '/': { prerender: true },
    '/blog/**': { isr: 3600 },
    '/products/**': { cache: { swr: true, maxAge: 600, allowQuery: ['page'] } },
    '/admin/**': { ssr: false },
    '/old': { redirect: { to: '/new', status: 301 } },
    '/api/**': { proxy: 'https://api.example.com/**' },
  },
})
```

Per page: `defineRouteRules({ prerender: true })` (needs `experimental.inlineRouteRules`).

Nuxt 5 / Nitro v3 changes:

- Keys use URLPattern: `'/blog/*'` matches nested paths; use `'/blog/:slug'` for one segment. Only one `*` or `**` per key. Regex constraints cannot match `%`-encoded characters or use `\b`.
- Redirects use `status`, not `statusCode`.
- Cached routes (`cache`, `swr`, `isr`) key on the path only and drop the query string. Keep it with `allowQuery: true` or a list of names.
- `isr` and `swr` cache at the server or CDN; a page cached for everyone must not render user-specific data.

## Prerendering

`nuxt generate` (or `nuxt build --prerender`) writes `200.html` (SPA fallback) and `404.html` to `.output/public/`. Add dynamic routes with the `prerender:routes` hook, or call `prerenderRoutes([...])` from app code during prerender:

```ts
export default defineNuxtConfig({
  hooks: {
    async 'prerender:routes'({ routes }) {
      for (const slug of await fetchPostSlugs()) routes.add(`/posts/${slug}`)
    },
  },
})
```

- Nuxt 5 inlines the payload in the HTML and fetches `_payload.json` only on client navigation.
- With `experimental.prerenderErrorPages: true`, `error.vue` is prerendered into `404.html`. One file serves every missing path, so guard request-specific data with `import.meta.prerender` and wrap request-specific markup in `<ClientOnly>`.
- Prerendered pages share `useAsyncData` results by key at build time, so route-dependent data needs route-dependent keys.
