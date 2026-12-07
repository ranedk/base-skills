# Avoid Expensive Operations in Updated Hook

`onUpdated` runs after every rerender of the component, whatever caused it.

- Never mutate reactive state in it: that triggers another render and can loop.
- No requests or heavy computation in it. Watch the specific source instead, and debounce if needed:

```ts
const syncToServer = useDebounceFn((items: Item[]) => {
  fetch('/api/sync', { method: 'POST', body: JSON.stringify(items) })
}, 500)

watch(items, (value) => syncToServer(value), { deep: true })
```

- Derived values belong in `computed`, not in state assigned from `onUpdated`.
- Use `onUpdated` only for DOM synchronization that must follow any render, such as refreshing a third-party widget or keeping a log scrolled to the bottom. For DOM work after one specific change, use `watch(source, fn, { flush: 'post' })`.
