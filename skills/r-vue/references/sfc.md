# Single-File Component Structure, Styling, and Template Patterns

## Structure and naming

- One `.vue` file per component; no separate `.js`/`.css` siblings.
- PascalCase for component file names and in templates: `<UserProfile />`.

## Styles

- `<style scoped>` for component styles; resets, tokens and typography in one global file (for example `src/assets/main.css`). Use `:deep()` only for edge cases.
- In scoped CSS, select by class, not by element (`.article-title`, not `h1`); element selectors with the scope attribute are slower.
- Use camelCase keys in `:style`: `{ fontSize: size + 'px', backgroundColor: bg }`.

## Template refs

Use `useTemplateRef()` (Vue 3.5+):

```vue
<script setup lang="ts">
import { onMounted, useTemplateRef } from 'vue'

const input = useTemplateRef<HTMLInputElement>('input')
onMounted(() => input.value?.focus())
</script>

<template>
  <input ref="input" />
</template>
```

## Lists and conditions

- Every `v-for` gets a stable primitive `:key` (an id, not the index, not an object).
- Never put `v-if` and `v-for` on the same element. To filter, iterate a `computed`; to hide the whole list, put `v-if` on the wrapper.
- `v-show` for frequent toggles; `v-if` for content that is rarely shown.

## `v-html`

Prefer interpolation. Use `v-html` only with trusted or sanitized HTML:

```ts
const safeHtml = computed(() => DOMPurify.sanitize(props.html ?? ''))
```
