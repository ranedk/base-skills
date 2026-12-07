# Directive Best Practices

Use a custom directive only for low-level DOM access. If a normal binding works, use it; if the behavior affects structure, state or rendering, write a component or composable.

- In `<script setup>`, a variable named `vSomething` is a directive: `const vFocus` is `v-focus`. Use the function form when you only need `mounted` and `updated`: `const vFocus = (el: HTMLElement) => el.focus()`.
- Treat `binding` and its arguments as read-only.
- Do not use directives on components. They attach to the root element and break or warn with multi-root components. Put the directive on the element inside the component.
- Clean up observers, listeners and timers in `unmounted`. Keep per-element state in a `WeakMap`, not on `el`:

```ts
const observers = new WeakMap<HTMLElement, ResizeObserver>()

export const vResize: Directive<HTMLElement, () => void> = {
  mounted(el, binding) {
    const observer = new ResizeObserver(() => binding.value())
    observer.observe(el)
    observers.set(el, observer)
  },
  unmounted(el) {
    observers.get(el)?.disconnect()
  },
}
```

- Type values with `Directive<Element, Value>`. For globally registered directives, augment the template types:

```ts
declare module 'vue' {
  interface GlobalDirectives {
    vHighlight: typeof vHighlight
  }
}
```

- With SSR, `mounted`/`updated` do not run on the server. If the directive sets attributes or classes, return them from `getSSRProps(binding)` to avoid hydration mismatches.
