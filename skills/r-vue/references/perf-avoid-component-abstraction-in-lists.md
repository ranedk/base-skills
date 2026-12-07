# Avoid Excessive Component Abstraction in Large Lists

A component instance costs much more than a DOM node, and in a list the cost multiplies: 100 rows each built from `Card`, `CardHeader`, `CardBody`, `Avatar` and `Text` make 500+ instances.

- In rows of large lists, use native elements and classes instead of purely presentational wrappers (`<Button>`, `<Text>`, layout boxes). Keep row components for real behavior.
- Wrappers are fine outside hot paths, in small lists, and in virtualized lists where only the visible rows exist.
- Check instance counts in the Vue DevTools component tree before and after.
