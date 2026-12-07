# Design It Twice

The first interface idea is rarely the best. Use this when the user wants to compare alternative interfaces for a module.

1. **Frame the problem.** Show the user the constraints the interface must meet, its dependencies (pure logic, database, external service), and a rough code sketch that makes the constraints concrete. Continue straight to step 2.
2. **Design in parallel.** Start 3 sub-agents, each with a fresh context and a technical brief: file paths, coupling, dependencies, what sits behind the interface, and the terms from `GLOSSARY.md`. Give each a different constraint:
   - Smallest interface: 1-3 entry points.
   - Most flexible: many use cases.
   - Simplest common case: the default call is trivial.

   Each returns the Go interface (types, functions, errors, invariants), a caller's usage example, what it hides, and its trade-offs.
3. **Compare and recommend.** Present each design, then compare them on depth, where change would concentrate, and where the seams are. Recommend one, or a hybrid, and say why.
