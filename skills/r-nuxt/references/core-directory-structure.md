---
name: directory-structure
description: Nuxt project folder structure, conventions, and file organization
---

# Directory Structure

```
app/
├── app.vue, app.config.ts, error.vue
├── spa-loading-template.html
├── assets/        # processed by Vite (~/assets/...)
├── components/    # auto-imported, see features-components-autoimport
├── composables/   # auto-imported, top-level files only
├── layouts/
├── middleware/    # route middleware; *.global.ts runs on every route
├── pages/         # file routes; without pages/ no vue-router is bundled
├── plugins/       # auto-registered; 01.name.ts orders; .client/.server suffixes
└── utils/         # auto-imported, top-level files only
server/            # api/, routes/, middleware/, plugins/, utils/, see features-server
shared/            # utils/ and types/ auto-imported in app and server
public/            # served as-is at /
layers/            # local layers, auto-scanned
modules/           # local modules
```

## Auto-import scanning

Only top-level files in `composables/`, `utils/`, `server/utils/`, `shared/utils/` and `shared/types/` are scanned. Re-export nested files from a top-level `index.ts`, or add globs:

```ts
export default defineNuxtConfig({
  imports: { dirs: ['composables/**'] },
})
```

## shared/

Code for both app and server. It cannot import Vue or Nitro code. Import non-scanned files with `#shared/...`:

```ts
import lower from '#shared/formatters/lower'
```

## spa-loading-template.html

Plain HTML with inline `<style>` (no Vue, no auto-imports), shown for `ssr: false` pages until the app mounts. It renders in `<div id="__nuxt-loader">` next to `#__nuxt` (keep the `id` if you change `app.spaLoaderTag`/`app.spaLoaderAttrs`). Set `spaLoadingTemplate: 'file.html'` (relative to `app/`), `true` for the built-in screen, or `false`. `experimental.spaLoadingTemplateLocation: 'within'` renders it inside `#__nuxt`. For route changes use `<NuxtLoadingIndicator>`.
