# Component Fallthrough Attributes Best Practices

## Key names in `attrs`

| Parent usage | Access |
|---|---|
| `data-id="1"`, `aria-label` | `attrs['data-id']`, `attrs['aria-label']` (hyphenated names keep their casing) |
| `@click` | `attrs.onClick` |
| `@custom-event` | `attrs.onCustomEvent` |
| `@update:modelValue` | `attrs['onUpdate:modelValue']` |

`attrs.dataId` and `attrs['on-click']` are `undefined`.

## `useAttrs()` is not reactive

It always holds the latest values, but `watch` and `watchEffect` on it never re-run when attrs change. Use `onUpdated()` for attr-driven side effects, or declare the value as a prop if you need to watch it.

## Wrappers

To place attrs on an inner element or run logic before a forwarded listener, turn off inheritance:

```vue
<script setup lang="ts">
defineOptions({ inheritAttrs: false })
const attrs = useAttrs()

function handleClick(event: MouseEvent) {
  // internal handling first
  ;(attrs.onClick as ((e: MouseEvent) => void) | undefined)?.(event)
}
</script>

<template>
  <button @click="handleClick"><slot /></button>
</template>
```

Do not also `v-bind="attrs"` on that button: Vue merges `attrs.onClick` with `@click`, so the parent handler runs twice.

`useAttrs()` is typed `Record<string, unknown>`; cast individual keys.
