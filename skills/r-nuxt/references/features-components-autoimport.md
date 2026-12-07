---
name: components-auto-imports
description: Auto-imported components, lazy loading, and hydration strategies
---

# Components Auto-imports

## Naming

The name is the path plus the file name, with duplicate segments removed: `components/base/foo/Button.vue` → `<BaseFooButton>`, `components/form/FormInput.vue` → `<FormInput>`. A `(group)/` folder does not add to the name. Set `pathPrefix: false` on a `components` entry to use the file name only.

Custom directories (more specific entries first):

```ts
export default defineNuxtConfig({
  components: [
    { path: '~/domains', pattern: '*/components/**', pathPrefix: false },
    '~/components',
  ],
})
```

`resolveComponent('MyButton')` needs a literal string. For a dynamic `<component :is>`, import from `#components`:

```ts
import { LazyHeavyChart } from '#components'
```

## Lazy loading and lazy hydration

Prefix `Lazy` to split the component into its own chunk, loaded when first rendered (`<LazyHeavyChart v-if="show" />`).

On SSR pages, `Lazy` components also accept a hydration strategy; the HTML renders on the server and hydrates later:

```vue
<template>
  <LazyComments hydrate-on-visible />
  <LazyDropdown hydrate-on-interaction="mouseover" />
  <LazyMobileMenu hydrate-on-media-query="(max-width: 768px)" />
  <LazyAds :hydrate-after="3000" />
  <LazyEditor :hydrate-when="isReady" @hydrated="onReady" />
  <LazyFooter hydrate-never />
</template>
```

Also `hydrate-on-idle`. Strategies apply only when hydrating server HTML; with `ssr: false` or after client navigation the component renders normally. They work only in SFC templates, written as props on the tag (not through a `v-bind` object).

## .client and .server

- `Name.client.vue` renders only in the browser. It is not mounted on the server, so its template refs and DOM are only ready after its own `onMounted`; await `nextTick` in the parent if needed.
- `Name.server.vue` is a server component (island): rendered on the server, never hydrated. A `.server.vue` and `.client.vue` pair with the same name renders the server one during SSR and the client one after hydration.
- `Icon.global.vue` registers the component globally (as an async chunk).
