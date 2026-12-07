---
name: configuration
description: Nuxt configuration files including nuxt.config.ts, app.config.ts, and runtime configuration
---

# Nuxt Configuration

## Aliases

Besides `~`/`@` (app) and `~~`/`@@` (root): `#shared` → `<root>/shared`, `#server` → `<root>/server`. Paths in `nuxt.config.ts` that point at root files need `~~` or `#server`, not `~`:

```ts
export default defineNuxtConfig({
  modules: ['~~/modules/local.ts'],
  serverHandlers: [{ route: '/foo/**', handler: '#server/foohandler.ts' }],
})
```

## Loading nuxt.config (Nuxt 5: no jiti)

Node loads `nuxt.config.ts`, `modules/` files and layer configs directly with native type stripping:

- Relative imports need an explicit extension: `./build/plugin.ts`, not `./build/plugin` (`TS2835`).
- Erasable TypeScript only: no `enum`, `namespace`, constructor parameter properties or decorators (`TS1294`).
- App and `shared/` code go through Vite and are unaffected. Install `jiti` as a dev dependency to restore the old loader; a `nuxt.schema` file always needs it.

## Environment overrides

```ts
export default defineNuxtConfig({
  $production: { routeRules: { '/**': { isr: true } } },
  $development: {},
  $env: { staging: {} }, // nuxt build --envName staging
})
```

## runtimeConfig vs app.config

`runtimeConfig` is set per environment at runtime through `NUXT_*` variables; only keys under `public` reach the client. Each key must exist in `nuxt.config` for its variable to apply. Reading `process.env` in app code does not work at runtime.

```ts
export default defineNuxtConfig({
  runtimeConfig: {
    apiSecret: '',                // NUXT_API_SECRET, server only
    public: { apiBase: '' },      // NUXT_PUBLIC_API_BASE, e.g. the Go API URL
  },
})
```

```ts
const { public: { apiBase } } = useRuntimeConfig()
```

`app/app.config.ts` (`defineAppConfig`, read with `useAppConfig()`) is bundled at build time: no env overrides, supports HMR and non-serializable values. Use it for theme and public constants, never secrets.

With `ssr: false` and `nuxt generate`, there is no server to inject runtime config: `NUXT_PUBLIC_*` values are read at build time.

## Vite

Use `vite.$client` / `vite.$server` to target one build. Vite 8 uses Rolldown and Oxc: `vite.esbuild` → `vite.oxc`, `optimizeDeps.esbuildOptions` → `optimizeDeps.rolldownOptions`, `build.rollupOptions` → `build.rolldownOptions`.

## Nuxt 5 default changes

Former experimental flags now on. Revert with the named option:

| Behavior | Restore old behavior |
|----------|----------------------|
| Payload inlined in HTML; `_payload.json` only for client navigation | `experimental.payloadExtraction: true` |
| `clearNuxtState` resets to the `useState` init value, not `undefined` | `experimental.defaults.useState.resetOnClear: false` |
| `await navigateTo()` returns early from `setup()` | `experimental.navigateToEarlyReturn: false` |
| Client-only SSR placeholder is a comment node, not `<div>` | `experimental.clientNodePlaceholder: false` |
| Page errors render the HTML error page, server route errors return JSON (request headers ignored) | `experimental.inlineErrorRendering: false` |
| `$fetch` not on `globalThis` in the browser; import from `#build/fetch` or provide an instance via a plugin | none |
| `error.data` always parsed | none |
| Options API compiled out of the client bundle | `vue: { optionsApi: true }` |
| `noUncheckedSideEffectImports` in the generated tsconfig | `typescript.tsConfig.compilerOptions.noUncheckedSideEffectImports: false` |

Routing, route rules and server defaults are in core-routing, rendering-modes and features-server.

Removed (delete from config): `experimental.viteEnvironmentApi`, `routeTypedFetch`, `renderJsonPayloads`, `externalVue`. `unhead.legacy` is ignored.

Also on by default: `serverPathFallback`, `templateDiagnostics`, `deferPrefetchHints`, `compilerComponentResolution`.

## Useful opt-in flags

```ts
export default defineNuxtConfig({
  experimental: {
    strictRouteTypes: true,     // fetch to an unknown route path is a type error
    early404: true,             // 404 unmatched paths without loading the app
    prerenderErrorPages: true,  // render error.vue into 404.html
    defaults: {
      useAsyncData: { deep: true }, // data is shallow by default
    },
  },
})
```
