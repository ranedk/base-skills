---
name: routing
description: File-based routing, dynamic routes, navigation, and middleware in Nuxt
---

# Routing

`pages/` patterns: `[id].vue` param, `[[opt]].vue` optional, `[...slug].vue` catch-all, `(group)/` folder not in the URL. Route names join segments with `-` (`pages/posts/[id].vue` → `posts-id`).

## Nuxt 5 defaults

- **Case-sensitive matching**: `/About` does not match `pages/about.vue`. Revert with `router: { options: { sensitive: false } }` in `nuxt.config` only (the build fails if `app/router.options.ts` sets it). With `sensitive: false`, route rules match lower-cased paths, so rule regexes must use `[a-z]`.
- **Typed routes**: `useRoute`, `navigateTo`, `router.push` and `<NuxtLink :to>` are checked against real routes. Opt out with `experimental.typedPages: false`.
- **Page component name = route name**: `pages/foo/index.vue` is named `foo`, not `index`. `<KeepAlive :include>` must use route names (`experimental.normalizePageNames: false` reverts).
- **Serializable `definePageMeta` is extracted at build time** into the route record; only functions, refs and spreads resolve at runtime.
- **Unmatched client navigation loads a full document** (`serverPathFallback`), so `<NuxtLink to="/file.pdf">` reaches `public/` or server routes.
- **Build warning `NUXT_B4025`** for a static `<NuxtLink to>` that matches no page.

## Middleware

```ts
// app/middleware/auth.ts
export default defineNuxtRouteMiddleware((to) => {
  const user = useState<User | null>('user')
  if (!user.value) return navigateTo({ path: '/login', query: { next: to.fullPath } })
})
```

Return `navigateTo(...)` to redirect, `abortNavigation()` to stop, nothing to continue. Apply with `definePageMeta({ middleware: ['auth'] })`, inline functions in that array, or a `*.global.ts` file. Middleware runs on the server for the first SSR request and again on the client during hydration; guard with `import.meta.server` if that matters.

## definePageMeta

```ts
definePageMeta({
  middleware: ['auth'],
  layout: { name: 'panel', props: { sidebar: true } }, // typed from the layout's defineProps (4.4+)
  validate: route => 'id' in route.params && /^\d+$/.test(String(route.params.id)), // false → 404
})
```

`definePageMeta` is a compiler macro: it cannot reference local variables of the component. Change layout at runtime with `setPageLayout('panel', { sidebar: true })`.

## Named views

`pages/parent/child@sidebar.vue` renders into `<NuxtPage name="sidebar" />` inside `parent.vue`, next to the default `child.vue`. `definePageMeta` is read from the default file only.
