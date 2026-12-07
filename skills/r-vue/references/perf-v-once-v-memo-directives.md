# Use v-once and v-memo to Skip Unnecessary Updates

## `v-once`

Renders a subtree once and never updates it, even if the data it reads changes. Use it for content that reads runtime data but must not change (terms text, build info). It is not worth it on a single small node.

## `v-memo`

Use only when profiling shows list rendering is the bottleneck. `v-memo="[deps]"` skips VNode creation and diffing for the subtree until one dependency changes:

```vue
<div v-for="item in list" :key="item.id" v-memo="[item, item.id === selectedId]">
  <div :class="{ selected: item.id === selectedId }">
    <ExpensiveRow :data="item" />
  </div>
</div>
```

A selection change now rerenders at most two rows.

- The array must cover every value the subtree renders or passes down. A missing one shows stale data: `v-memo="[selected]"` around `<Input v-model="item.name" />` keeps the old `modelValue`.
- Objects compare by identity. Include `item` so replacing it refreshes the row; include `item.name` too if in-place edits must update text rendered directly in the memoized subtree. A child component still updates on its own when it reads a mutated reactive field.
- Keep unchanged items as the same objects. A computed that maps the list into new objects invalidates every row's memo on each recompute.
- `v-memo="[]"` behaves like `v-once`.
- To debug, put `onUpdated` in the child inside the memoized subtree, not in the component that owns `v-memo`: the owner updates on every render even when every memo hits.
