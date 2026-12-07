# Component Slots Best Practices

- Use `#header`, not `v-slot:header`.
- Render wrapper elements for optional slots only when content exists, so empty headers do not add spacing or borders:

```vue
<header v-if="$slots.header" class="card-header"><slot name="header" /></header>
```

- Give optional slots fallback content: `<slot>Submit</slot>`.
- Type scoped slots with `defineSlots`:

```vue
<script setup lang="ts">
defineProps<{ products: Product[] }>()
defineSlots<{
  default(props: { product: Product; index: number }): any
  empty(): any
}>()
</script>

<template>
  <ul v-if="products.length">
    <li v-for="(product, index) in products" :key="product.id">
      <slot :product="product" :index="index" />
    </li>
  </ul>
  <slot v-else name="empty" />
</template>
```

- For logic reuse without markup (mouse position, timers), write a composable, not a renderless component that only exposes slot props.
