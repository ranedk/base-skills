# TransitionGroup Component Best Practices

- Use `<TransitionGroup>` for `v-for` lists only; for swapping one element use `<Transition>`.
- Every direct child needs a stable unique `key` (an id, never the index), or enter, leave and move animations break.
- It renders no wrapper unless you set `tag` (`tag="ul"`).
- `mode` is not supported.
- Moves animate through the `<name>-move` class. Give leaving items `position: absolute` in `<name>-leave-active` so the others can move into place.
- For staggering, pass the index as a data attribute and delay in a JS hook:

```vue
<script setup lang="ts">
function onEnter(el: Element, done: () => void) {
  const node = el as HTMLElement
  const delay = Number(node.dataset.index) * 80
  node.animate(
    [{ opacity: 0, transform: 'translateY(12px)' }, { opacity: 1, transform: 'none' }],
    { duration: 250, delay, fill: 'backwards' },
  ).finished.then(done)
}
</script>

<template>
  <TransitionGroup tag="ul" :css="false" @enter="onEnter">
    <li v-for="(item, index) in items" :key="item.id" :data-index="index">{{ item.name }}</li>
  </TransitionGroup>
</template>
```
