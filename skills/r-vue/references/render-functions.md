# Render Function Patterns and Performance

Use templates unless they cannot express the logic. Render functions skip the compiler's optimizations (static hoisting, patch flags).

Template features that `h()` does not do for you:

```ts
import { h, withDirectives, withKeys, withModifiers } from 'vue'

h('ul', items.value.map(item => h('li', { key: item.id }, item.name))) // keys are still required

h('button', { onClick: withModifiers(save, ['stop', 'prevent']) }, 'Save')
h('input', { onKeyup: withKeys(submit, ['enter']) })

h(CustomInput, {                     // v-model is a prop plus an update listener
  modelValue: text.value,
  'onUpdate:modelValue': (v: string) => { text.value = v },
})

withDirectives(h('input'), [[vFocus]]) // custom directives
```

- Pass slots to a component as functions: `h(Comp, null, { default: () => 'text', header: () => h('h1', title) })`.
- Read reactive values inside the render function, not outside it, or they stop updating.
- For stateless presentational pieces, a functional component is a plain function:

```ts
import type { FunctionalComponent } from 'vue'

const Badge: FunctionalComponent<{ variant?: string }> = (props, { slots }) =>
  h('span', { class: ['badge', props.variant] }, slots.default?.())
```
