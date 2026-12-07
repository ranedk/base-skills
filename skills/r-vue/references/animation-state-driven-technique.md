# State-driven Animations with CSS Transitions and Style Bindings

For animations that follow live values (pointer position, progress, theme), bind the value with `:style` and let a CSS `transition` interpolate:

```vue
<template>
  <div class="bar" :style="{ transform: `scaleX(${progress / 100})` }" />
</template>

<style scoped>
.bar { transform-origin: left; transition: transform 0.3s ease; }
</style>
```

- Prefer `transform` and `opacity`; `width`, `height` and `margin` trigger layout. Use `will-change: transform` only on elements that update at high frequency.
- Values driven by scroll or pointer every frame need no CSS transition (it adds lag), or a very short one. Register scroll listeners with `{ passive: true }` and remove them on unmount.
- For tweened numbers (counters), animate a reactive object with a library from a watcher:

```ts
const tweened = reactive({ value: 0 })
watch(target, (n) => gsap.to(tweened, { duration: 0.5, value: Number(n) || 0 }))
```
