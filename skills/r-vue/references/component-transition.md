# Transition Component Best Practices

- `<Transition>` takes exactly one direct child (element or component). Wrap several nodes in one element.
- Vue reuses an element of the same tag, so `<p v-if>`/`<p v-else>` swaps do not animate. Give each branch a distinct `key`; for dynamic components use `:key="currentView"`.
- Use `mode="out-in"` when swapping views so the old and new content are not visible at the same time.
- Animate `transform` and `opacity`, not `height`, `margin` or `top`:

```css
.slide-enter-active, .slide-leave-active { transition: transform 0.3s ease, opacity 0.3s ease; }
.slide-enter-from { transform: translateX(-12px); opacity: 0; }
.slide-leave-to { transform: translateX(12px); opacity: 0; }
```
