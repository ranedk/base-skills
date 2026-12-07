# Teleport Component Best Practices

- Teleport modals, toasts and tooltips to `body` or a dedicated container outside the app root. An ancestor with `transform`, `filter` or `perspective` makes `position: fixed` relative to that ancestor, so an overlay rendered in place breaks.

```vue
<Teleport to="body">
  <div v-if="open" class="modal">Modal</div>
</Teleport>
```

- The target must exist in the DOM when the Teleport mounts. For a target rendered by Vue itself, use `defer` (Vue 3.5+).
- `:disabled="isMobile"` renders the content inline instead.
- Teleport moves DOM only: props, emits, slots and provide/inject work as if the content were in place. Scoped styles still apply.
- Several teleports to one target append in mount order; use a shared container per kind (`#modals`, `#notifications`) and set z-index only when you need explicit layering.
