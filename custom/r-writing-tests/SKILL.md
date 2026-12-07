---
name: r-writing-tests
description: Write a small set of relevant tests after code works. Use after implementing a feature or fixing a bug, when asked to add or review tests, or when a suite has duplicate tests, flaky tests or many failures from one cause. Picks tests by risk and gives each one a single reason to fail. Never aims at coverage or test count.
---

# Writing Tests

Write tests after the implementation works. The goal is a suite where each test catches a real risk, and one defect turns exactly one test red. Coverage percentage and the number of tests are not goals. Do not report them as results.

If `GLOSSARY.md` exists, use its terms in test names.

## 1. Choose what to test

List the behaviours the change adds or alters, at the public interface: what a caller sends, what comes back, what errors it returns, and what state it leaves.

Rank them by risk. Test the top of the list first:

1. Behaviour that loses or corrupts data, money or access if wrong
2. Complex logic: branching, parsing, calculation, state changes, concurrency
3. Edges: empty, zero, one, the limit, one past the limit, invalid input
4. Error paths a caller must handle
5. Anything that broke before

Do not test:

- Code with no logic of its own: plain getters, field copies, wiring, generated code
- The language, the standard library or a framework
- Private functions directly. Test them through the public interface that uses them.

Before you write, state the list in your reply: one line per test, saying what it catches. For a small change, write the tests in the same reply. For a large change, wait for the user to agree with the list.

## 2. One defect, one failing test

Each test owns one reason to fail. If one bug would turn several tests red, those tests duplicate each other.

- **Check before you add.** Search the existing tests for this behaviour. If a test covers it, extend that test or its table. Do not write a second one.
- **One behaviour per test.** Assert everything about that behaviour, and nothing about other behaviours. Do not re-check in test B what test A already proves.
- **Table cases must differ in kind.** Each row covers a different class of input, such as empty, normal, at the limit or invalid. Two rows that exercise the same path are one row too many.
- **Setup fails in one place.** If shared setup breaks (a fixture, a database, a server), stop with one clear message, such as `t.Fatalf("setup: open db: %v", err)`. Do not let 20 tests each fail on their own assertions.
- **Layers do not repeat each other.** If a unit test proves the calculation, the integration test proves the wiring and checks one result. It does not repeat every case.

## 3. Write a good test

- **Test through the public interface.** Check results a caller can see. Do not reach inside with a database query or a private field when the interface can show the result.
- **Use known literal values.** The expected value comes from the spec or a worked example, never from the same calculation the code does. `want := 15`, not `want := a + b`.
- **Name the behaviour.** `TestCheckout_RejectsExpiredCard`, not `TestCheckout3` or `TestCallsValidate`.
- **Make it deterministic.** Inject time, randomness and IDs. Do not use sleeps to wait for work. Tests must pass in any order and in parallel.
- **Make the failure message useful.** It says what was expected and what came back, so the reader does not need to open the test to understand the failure.
- **Keep setup short.** Build only what this test needs. Long shared fixtures hide what a test depends on.

## 4. Mock only what you do not own

Mock or fake at the edge of the system: third-party APIs, email, payment providers, the clock and randomness.

Do not mock your own modules or internal collaborators. Prefer a real database or file in a temporary location. Use a fake only where the real thing is slow or unavailable. Always confirm with the user first if its okay to run tests on real database or make your own temporary or sqlite.

A test that only checks that a mock was called with some arguments tests the implementation, not the behaviour. Check the outcome instead.

## 5. Prove each test can fail

A test that cannot fail has no value. For each new test:

- **Bug fix:** run the test against the code without the fix and see it fail. Then apply the fix and see it pass.
- **New behaviour:** break the code under test for a moment (flip a condition, return early, change a constant). Confirm that exactly this test fails, with a clear message. Then restore the code.

If no test fails, the behaviour is not tested. If several fail, apply section 2.

## 6. Remove tests that add no signal

When you touch a test file, delete or merge tests that:

- Duplicate another test's reason to fail
- Pass by construction, because the expected value is computed the same way as the code
- Break on refactors that do not change behaviour
- Are flaky. Fix the cause, or delete the test and say so.

Say what you removed and why.

## Report

End with a short list:

- Each test added or changed, and what defect it catches
- What you chose not to test, and why
- Tests removed or merged
