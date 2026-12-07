# Virtualize Large Lists to Avoid DOM Overload

Virtualize lists that can grow past a few hundred rows, or fewer when rows are heavy. Use `@tanstack/vue-virtual` (headless) or `vue-virtual-scroller` (components).

- The scroll container needs a fixed height and `overflow: auto`.
- Rows need a known size or an estimate; for variable heights, measure them (`measureElement` in TanStack, `DynamicScroller` in vue-virtual-scroller).
- Pass `count` as a getter or computed so it follows the data. The example in many docs, `count: items.value.length`, freezes the count at setup.

```vue
<script setup lang="ts">
import { useVirtualizer } from '@tanstack/vue-virtual'

const parent = useTemplateRef<HTMLElement>('parent')
const virtualizer = useVirtualizer(computed(() => ({
  count: users.value.length,
  getScrollElement: () => parent.value,
  estimateSize: () => 80,
  overscan: 5,
})))
</script>

<template>
  <div ref="parent" style="height: 600px; overflow: auto">
    <div :style="{ height: `${virtualizer.getTotalSize()}px`, position: 'relative' }">
      <div
        v-for="row in virtualizer.getVirtualItems()"
        :key="String(row.key)"
        :style="{ position: 'absolute', top: 0, left: 0, width: '100%', transform: `translateY(${row.start}px)` }"
      >
        <UserCard :user="users[row.index]" />
      </div>
    </div>
  </div>
</template>
```

Do not virtualize when the content must all be in the DOM: browser find-in-page, printing, or screen readers that need every row.
