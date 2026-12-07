# Suspense Component Best Practices

Suspense is still experimental. Keep boundaries few and documented.

- **One root per slot.** Default and `#fallback` each take a single immediate child; wrap multiple nodes in one element.
- **Re-triggering.** Once resolved, Suspense returns to pending only when the default slot's root node is replaced. Async work deeper in the tree shows no fallback. Swap the root with a key: `<component :is="tabs[tab]" :key="tab" />`.
- **`timeout`.** On a revert to pending, old content stays visible until `timeout` elapses; without it the fallback never shows on reverts. Use `:timeout="0"` for an immediate fallback or a short delay to avoid flicker.
- **Nested boundaries.** Add `suspensible` to an inner `<Suspense>` (Vue 3.3+) so the parent handles its async dependencies; otherwise the inner content can render empty nodes.
- **Events.** `@pending`, `@resolve` and `@fallback` drive loading indicators outside the boundary.
- **Nesting order** with the router:

```vue
<RouterView v-slot="{ Component }">
  <Transition mode="out-in">
    <KeepAlive>
      <Suspense>
        <component :is="Component" />
        <template #fallback>Loading...</template>
      </Suspense>
    </KeepAlive>
  </Transition>
</RouterView>
```
