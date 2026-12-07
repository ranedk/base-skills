# Use Class-based Animations for Non-Enter/Leave Effects

For elements that stay mounted (shake on error, pulse on save, highlight on change), toggle a CSS animation class from state. `<Transition>` is only for enter and leave.

Remove the class on `animationend` rather than with a `setTimeout` that must match the CSS duration; otherwise the same animation cannot replay:

```vue
<script setup lang="ts">
const shaking = shallowRef(false)

function submit() {
  if (!isValid()) shaking.value = true
}
</script>

<template>
  <form :class="{ shake: shaking }" @animationend="shaking = false" @submit.prevent="submit">
    ...
  </form>
</template>

<style scoped>
.shake { animation: shake 0.4s ease both; }
@keyframes shake {
  25%, 75% { transform: translateX(-4px); }
  50% { transform: translateX(4px); }
}
</style>
```

To replay while the class is still set, set it to `false`, wait for `nextTick()`, then set it to `true` again.
