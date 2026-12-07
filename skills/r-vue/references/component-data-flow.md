# Component Data Flow Best Practices

## Props

- Never mutate a prop. Emit, use `v-model`, or copy it into local state.
- Destructure props directly (Vue 3.5+) with native defaults. Reads inside the same `<script setup>` stay reactive, but passing a destructured prop to `watch` or a composable needs a getter:

```vue
<script setup lang="ts">
const { title = 'Untitled', count } = defineProps<{ title?: string; count: number }>()

const heading = computed(() => `${title} (${count})`)
watch(() => count, (value) => console.log(value)) // watch(count, ...) does not track
</script>
```

## Component refs

Prefer props and events over calling child methods through a ref. When a parent must call a method imperatively, the child exposes only that API with `defineExpose`; `<script setup>` components are closed by default:

```vue
<!-- DialogPanel.vue -->
<script setup lang="ts">
function open() {}
defineExpose({ open })
</script>

<!-- Parent.vue -->
<script setup lang="ts">
const panel = useTemplateRef('panel')
onMounted(() => panel.value?.open())
</script>
<template><DialogPanel ref="panel" /></template>
```

## Events

- Component events do not bubble. A wrapper must re-emit an event that is part of its own contract.
- camelCase in `defineEmits` and `emit()`, kebab-case in templates: `emit('updateUser')`, `@update-user`.
- Type payloads: `defineEmits<{ save: [payload: { id: string; draft: boolean }] }>()`.

## `v-model`

Use `defineModel()` (Vue 3.4+) instead of a `modelValue` prop plus `update:modelValue` emit:

```vue
<script setup lang="ts">
const model = defineModel<string>({ required: true })
</script>
<template><input v-model="model" /></template>
```

The parent's value updates after the emit, so read the new value from the event or after `nextTick`, not right after the child changes it.

## Forwarding

When ancestors relay a descendant's private interaction (pointer moves, drag ids), move that state and its cleanup into the component that owns the interaction and expose a feature-level event instead:

```vue
<!-- not: <ItemList :dragging-id="draggingId" @pointer-move="move" @pointer-up="finish" /> -->
<ItemList :items="items" @reorder="reorderItems" />
```

Merge a wrapper only when it adds no UI, policy or encapsulation; do not merge distinct responsibilities just to avoid forwarding.

## provide/inject

- Provide at the nearest ancestor that owns the dependency; create the state per provider instance.
- Expose readonly state plus explicit actions, never a mutable object or a whole app controller.
- Call provide/inject helpers during setup. Throw when a required provider is missing; give defaults only for optional dependencies. Consumers never create a fallback copy.

```ts
// selection-context.ts
interface SelectionContext {
  selectedId: Readonly<Ref<string | null>>
  select: (id: string | null) => void
}
const selectionKey: InjectionKey<SelectionContext> = Symbol('selection')

export function provideSelection() {
  const selectedId = shallowRef<string | null>(null)
  const context = { selectedId: readonly(selectedId), select: (id: string | null) => { selectedId.value = id } }
  provide(selectionKey, context)
  return context
}

export function useSelectionContext() {
  const context = inject(selectionKey)
  if (!context) throw new Error('useSelectionContext requires a selection provider')
  return context
}
```
