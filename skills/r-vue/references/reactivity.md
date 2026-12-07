# Reactivity Core Patterns (ref, reactive, shallowRef, computed, watch)

## Choose the primitive

- `shallowRef()` for primitives, and for opaque or large values you replace whole (SDK clients, class instances, big immutable data). Mutating inside a `shallowRef` does not trigger: `user.value.age = 31` is ignored; `user.value = { ...user.value, age: 31 }` works.
- `ref()` for objects you often replace whole but still mutate deeply.
- `reactive()` for one state object you mutate in place (forms). Never reassign the variable.
- `shallowReactive()` when only top-level keys should be tracked.

## `reactive` traps

Destructuring loses reactivity, and `watch` needs a getter, ref or reactive object, not a property value:

```ts
const state = reactive({ count: 0 })
const { count } = state                  // plain number, not reactive
watch(state.count, fn)                   // wrong: passes a number

const { count: countRef } = toRefs(state) // ref
watch(countRef, fn)
watch(() => state.count, fn)
```

## `computed`

- Derive with `computed`, never with a watcher that assigns a ref.
- Filtering, sorting and nontrivial class/style objects go in a `computed`, not in the template or a method called from it (methods rerun on every render; `computed` caches).
- Getters are pure: no mutation, requests, storage writes or emits. Put side effects in `watch`.

## Watchers

- Use `{ immediate: true }` instead of calling the same loader in `onMounted` and in the watcher.
- Cancel stale async work with `onCleanup`:

```ts
watch(query, async (q, _prev, onCleanup) => {
  const controller = new AbortController()
  onCleanup(() => controller.abort())
  const res = await fetch(`/api/search?q=${encodeURIComponent(q)}`, { signal: controller.signal })
  results.value = await res.json()
})
```
