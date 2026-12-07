# State Management Strategy

Keep state local first. Move it to a Pinia store only when unrelated parts of the app share it (session, cart, settings). A feature composable is enough for state used by one feature.

Never export mutable module-level `reactive()` or `ref()` as shared state: anything can write to it, and with SSR it leaks between requests.

## Pinia

Prefer setup stores:

```ts
export const useCartStore = defineStore('cart', () => {
  const items = ref<CartItem[]>([])
  const count = computed(() => items.value.reduce((n, i) => n + i.qty, 0))

  function add(id: string, qty = 1) {
    const existing = items.value.find(i => i.id === id)
    if (existing) existing.qty += qty
    else items.value.push({ id, qty })
  }

  return { items, count, add }
})
```

- Return every piece of state from a setup store. Unreturned refs are not tracked by DevTools, SSR or plugins.
- Setup stores have no `$reset()`; write your own `reset` action if needed.
- Destructuring a store loses reactivity. Use `storeToRefs` for state and getters; take actions directly:

```ts
const cart = useCartStore()
const { items, count } = storeToRefs(cart)
const { add } = cart
```

- Outside components (router guards, plain modules), call `useXStore()` inside the function that runs after `app.use(pinia)`, not at module top level.
- Change state through actions when the change has rules; components should not reach into a store to rewrite nested data.
