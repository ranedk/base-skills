# Composable Organization Patterns

## Extraction boundary

- Extract a composable for a substantial stateful responsibility with a focused contract, even with one caller. Keep together the state, actions and cleanup that maintain one invariant.
- Reactive state alone does not justify extraction: a single `expanded` toggle stays in its component.
- A `useProductPage()` that returns loading, cancellation, drafts, pointer handlers and dialog focus as one controller is the whole component script in another file, not a boundary. Split by responsibility instead.
- If an extraction needs most of the caller's refs or callbacks both ways, fix ownership first. Put sequencing across capabilities in their common caller, not in a universal controller.
- Calling a stateful composable in each consumer creates separate state. For shared state, create it once per scope and pass or provide that instance.

Example of a focused request workflow; the component keeps input and rendering:

```ts
export function useProductSearch(query: Readonly<Ref<string>>, search: (q: string, signal: AbortSignal) => Promise<Product[]>) {
  const products = shallowRef<readonly Product[]>([])
  const pending = shallowRef(false)
  const error = shallowRef<string | null>(null)

  watch(query, async (value, _prev, onCleanup) => {
    const controller = new AbortController()
    let current = true
    onCleanup(() => { current = false; controller.abort() })
    pending.value = true
    error.value = null
    try {
      const result = await search(value, controller.signal)
      if (current) products.value = result
    } catch (cause) {
      if (current) error.value = cause instanceof Error ? cause.message : String(cause)
    } finally {
      if (current) pending.value = false
    }
  }, { immediate: true })

  return { products, pending, error }
}
```

The `current` flag matters: an aborted request still reaches `catch`/`finally` and must not overwrite newer state.

## API shape

- Take optional configuration as one options object, not positional flags: `useFetch(url, { method: 'POST', retries: 3 })`. Do not use it to hide unrelated dependencies.
- Return `readonly()` state when mutations must go through actions:

```ts
export function useCart() {
  const items = ref<CartItem[]>([])
  const total = computed(() => items.value.reduce((s, i) => s + i.price * i.quantity, 0))
  function removeItem(id: string) { items.value = items.value.filter(i => i.id !== id) }
  return { items: readonly(items), total, removeItem }
}
```

- Nesting internals under objects (`{ drag: {...}, request: {...} }`) changes names, not ownership.
- Stateless helpers (formatters, parsers) are plain exported functions, not `useX()` composables.
