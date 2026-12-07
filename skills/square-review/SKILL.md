---
name: square-review
description: Review a Common Lisp test suite for Square conformance — the judgment-level checks a mechanical linter cannot make. Use before accepting a test suite or a pull request that adds/changes tests. Checks suite-hierarchy fit, isolation correctness, docstring-as-spec quality, assertion appropriateness, slow-test segregation, the ASDF test-op contract, and flags non-conforming patterns (homegrown assertion macros, bare sleeps, order dependence).
---

# square-review

Review skill for the **Square** testing standard. It performs the
judgment-level conformance review of `../../Spec.Square.md` §15 — the parts that
require reading intent, not just syntax. It is tracked as
`../../doc/Plan.AuthoringAssistance.md`. Section references (§N) point into
`Spec.Square.md`.

## Reference material

Read from the shared bundle to ground the review in the standard:

- `../reference/conformance.md` — the §15 checklist, the §14 inconsistency
  resolutions, the non-conforming patterns to flag, the ASDF `test-op` contract
  (§11, §14, §15).
- `../reference/stack.md` — the `is`-vs-`assert-that` rule and matcher
  vocabulary (the yardstick for assertion appropriateness; §3, §9).
- `../reference/fixtures.md` — the isolation forms and testing ladder (for
  judging isolation correctness; §7, §13).
- `../reference/layout.md` — layout, package, suite hierarchy, naming (§4, §5,
  §6, §12).
- `../reference/lisp-surface.md` — the CL-specific idioms, for judging whether a
  macro/condition/CLOS test is testing the right surface (§10).

## When to use

- Before accepting a new test suite or merging a PR that touches tests.
- Auditing an existing suite for drift from the standard.
- As the second half of authoring: `square-author` proposes, `square-review`
  disposes.

## What to check

Walk the suite and produce a report structured by these headings. For each,
cite the offending file and form.

### 1. Layout and package (§4, §5)
- Flat `test/`|`tests/` dir with `package.lisp` + `helpers.lisp` + `test-*`.
- Package imports FiveAM explicitly and cl-hamcrest matchers; `:shadow`s
  conflicts with a naming comment; exports exactly `run-all-tests` and
  `run-suite`.

### 2. Suite hierarchy (§6)
- Exactly one root suite named for the project; every child suite `:in` it
  and carrying a **meaningful** `:description` (not a restatement of its name).
- Decomposition matches the code: one child suite per real subsystem, roughly
  one `test-*` file per leaf suite.

### 3. Isolation — the heart of the review (§7)
- Every test touching global/shared state is wrapped in a `with-clean-*`
  fixture; global-state fixtures reset **before and after** via
  `unwind-protect`.
- **No bare `sleep`-then-assert** for async behavior — must use a polling
  helper with a timeout.
- **No order dependence.** Look for tests that read state a *prior* test wrote,
  shared mutable specials left un-rebound, or fixtures that clean up only on
  success. Flag any test whose correctness depends on run order.
- Resources (sockets, processes, temp files) are released under
  `unwind-protect`.

### 4. Test bodies (§8)
- Every `def-test` opens with a docstring that states an **invariant as a
  specification**, not the mechanics. Flag missing, empty, or mechanics-only
  docstrings ("checks byte 2").
- One behavior per test; Arrange–Act–Assert is discernible.
- File preamble declares scope and purity.

### 5. Assertions (§3, §9)
- `is` for scalars/predicates; `assert-that` + matchers for CLOS/structured
  data. Flag three-`is`-on-accessors where one `has-slots` belongs, and
  matcher-wrapping of trivial scalars.
- `signals` used for expected errors (not a `handler-case` with `fail`).
- Report-string assertions use `search` (containment), not exact equality.
- Collection matchers fit the contract: `contains`/`contains-in-any-order` for
  exact contents, `has-item`/`has-items` for inclusion, `every-item` for a
  property of every member. Flag:
  - `(is (member …))` on a field beside an `assert-that` on the same object —
    fold it into the composite matcher as `has-item`. (A lone
    `(is (member x list))` on a scalar is fine.)
  - `(is (every …))` over a collection that may be empty — vacuous; use
    `every-item`, which fails on an empty sequence.
  - `contains` applied to a vector (e.g. parsed JSON) — it signals a
    `type-error`; coerce to a list, or use `contains-in-any-order` or the
    membership matchers.
- The suite loads the phantomics cl-hamcrest fork (§3); depending on the
  Quicklisp release is a defect, not a style note.

### 6. Categories and slow tests (§6, §13)
- Slow tests segregated into `*-slow` suites and excluded by `:skip-slow`.
- Integration/loopback tests are still hermetic (in-image, ephemeral ports);
  nothing requires external orchestration (§2).

### 7. ASDF contract (§11)
- A separate test system depends on the project + `fiveam` +
  `hamcrest/fiveam`, lists components `:serial t` in package→helpers→test-*
  order, and defines `test-op` → `run-all-tests`.
- The main system links via `:in-order-to`.

### 8. Non-conforming patterns (§2, §3, §14)
- **Homegrown assertion macros** (a `check` macro, manual pass/fail counters)
  or **alternative frameworks** (Prove, Parachute, rove, `1am`, `sb-rt`).
  Flag as non-conforming and recommend migration to FiveAM + cl-hamcrest.

## Output

Produce a review report for a human decision-maker: a short verdict
(conforming / conforming-with-nits / non-conforming), then findings grouped by
the headings above, each with file/form citation and a concrete fix. Map the
findings back to the §15 conformance checklist.

## Invariants

- This skill **proposes** findings; it is never the approval authority. A human
  accepts the suite; a future `square-lint` (§18) will automate the mechanical
  checks, leaving judgment here.
- Read-only: it reports, it does not rewrite. Handoff fixes to `square-author`.
