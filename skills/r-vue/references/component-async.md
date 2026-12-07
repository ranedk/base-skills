# Async Component Best Practices

## Loading UI without flicker

Keep `delay` around the default 200 ms so fast loads never flash a spinner, and set `timeout` so a stalled load shows the error component:

```ts
const AsyncDashboard = defineAsyncComponent({
  loader: () => import('./Dashboard.vue'),
  loadingComponent: LoadingSpinner,
  errorComponent: ErrorDisplay,
  delay: 200,
  timeout: 30000,
})
```

`delay: 0` shows the spinner on every load, even cached ones.

## Lazy hydration (SSR only)

With server rendering (Vue 3.5+), defer hydration of non-critical trees. Import only the strategies you use:

```ts
const Comments = defineAsyncComponent({
  loader: () => import('./Comments.vue'),
  hydrate: hydrateOnVisible({ rootMargin: '100px' }),
})
```

Other strategies: `hydrateOnIdle(timeout)`, `hydrateOnMediaQuery(query)`, `hydrateOnInteraction(events)`. They have no effect in a client-only SPA.
