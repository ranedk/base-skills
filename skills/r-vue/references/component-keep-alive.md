# KeepAlive Component Best Practices

Cache only views whose state should survive a switch (tabs, multi-step forms). Do not cache search pages expected to be fresh, memory-heavy views (maps, big tables, media), sensitive flows that must clear on exit, or components with background work you cannot pause.

## Cap and target the cache

```vue
<KeepAlive :max="5" include="Dashboard,Settings">
  <component :is="currentView" />
</KeepAlive>
```

`include`/`exclude` match the component `name`. A `<script setup>` component infers its name from the file name; set `defineOptions({ name: 'Dashboard' })` when the file name differs or you need a stable name.

## Invalidate

There is no API to evict one cached instance. Change its `:key` (for example `${view}-${version}`) or remove it from a reactive `include`.

## Lifecycle

Cached components are not unmounted on switch. Refresh data in `onActivated` and pause timers or listeners in `onDeactivated`; `onUnmounted` does not run on switch.

## Router

```vue
<RouterView v-slot="{ Component, route }">
  <KeepAlive>
    <component :is="Component" :key="route.fullPath" />
  </KeepAlive>
</RouterView>
```

Keying by `fullPath` caches one instance per URL. To reuse one instance with fresh data, omit the key and refetch in `onActivated` when params or query changed.
