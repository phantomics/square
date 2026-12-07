# Square runners, ASDF contract, conformance, and non-conforming patterns

Extracted from `../../Spec.Square.md` §2, §11, §14, §15. Derived reference data;
`Spec.Square.md` is the source of truth.

## Runner functions (§11)

`helpers.lisp` defines exactly two exported runner functions, both following the
shape **`run` → `explain!` → `results-status`**:

```lisp
(defun run-all-tests (&key skip-slow)
  "Run all <Project> tests. Return T if all pass."
  (let ((results (run (if skip-slow '<fast-suite-list> '<project>))))
    (explain! results)
    (results-status results)))

(defun run-suite (suite-name)
  "Run a single named suite. Return T if all pass."
  (let ((results (run suite-name)))
    (explain! results)
    (results-status results)))
```

`run` executes and collects without printing; `explain!` prints the human
report; `results-status` reduces to a single boolean (the CI gate). `run-suite`
SHOULD accept a keyword, string, or symbol and resolve it to the interned suite
symbol. `run-all-tests` accepts `:skip-slow` to exclude the `*-slow` suites.

## The ASDF `test-op` contract (§11)

Tests are packaged as a **separate ASDF system** — either `<project>-tests` (a
sibling `.asd`) or `<project>/test` (a secondary system). Either is conforming;
be consistent within a project. The test system:

- `:depends-on` the project plus `"fiveam"` and `"hamcrest/fiveam"`. The latter
  comes from the phantomics cl-hamcrest fork at `03b47a9` or later, not the
  Quicklisp release (§3); the fork must be where ASDF finds it.
- Declares components `:serial t` in the order package → helpers → `test-*`.
- Defines `:perform (test-op (o s) (uiop:symbol-call :<project>-tests :run-all-tests))`.
- The main system links via `:in-order-to ((test-op (test-op #:<project>/test)))`.

```lisp
(asdf:defsystem #:<project>/test
  :description "Test suite for <Project> (FiveAM + cl-hamcrest)."
  :depends-on ("<project>" "fiveam" "hamcrest/fiveam")
  :serial t
  :components ((:module "test"
                :components ((:file "package")
                             (:file "helpers")
                             (:file "test-<subsystem>"))))
  :perform (asdf:test-op (o s)
             (uiop:symbol-call '#:<project>-tests '#:run-all-tests)))
```

The single CI/REPL seam: `(asdf:test-system :<project>)` for everything,
`(<project>-tests:run-suite :<subsystem>)` for one part.

## Reading the FiveAM report

`explain!` prints one character per test, then details:

- `.` — pass.
- `f` — **failure**: an assertion was false; the report shows form, expected,
  actual. A real defect in code or test.
- `X`/`E` — **error**: the body signaled an unhandled condition (often a setup
  problem, a missing fixture, or a genuine crash).
- `s` — skipped.

`results-status` (and thus the runner's return value) is `T` only when there are
zero failures **and** zero errors.

## Conformance checklist (§15)

A suite conforms to Square when:

- [ ] Tests live in a flat `test/`|`tests/` dir with `package.lisp` +
      `helpers.lisp` + `test-*.lisp` (§4).
- [ ] The `<project>-tests` package imports FiveAM and cl-hamcrest per §5 and
      exports exactly `run-all-tests` and `run-suite`; the cl-hamcrest is the
      phantomics fork that provides the §3 vocabulary.
- [ ] A single root suite with described child suites is defined centrally in
      `helpers.lisp` (§6).
- [ ] Every test touching shared state is isolated via a `with-clean-*` fixture;
      async waits use polling helpers, never bare `sleep` (§7).
- [ ] Every `def-test` opens with a docstring stating its invariant (§8).
- [ ] Assertions follow the `is`-vs-`assert-that` rule of §3/§9.
- [ ] Slow tests are segregated into `*-slow` suites and excluded by
      `:skip-slow` (§6, §13).
- [ ] A separate test system defines `test-op` → `run-all-tests` and the main
      system links via `:in-order-to` (§11).
- [ ] No homegrown assertion framework is used (§3, §14).

## Non-conforming patterns to reject (§2, §3, §14)

- **Homegrown assertion macros** (a `check` macro, manual pass/fail counters).
- **Alternative frameworks**: Prove, Parachute, rove, `1am`, `sb-rt`.
- **Bare `sleep`-then-assert** for async behavior (use polling with a timeout).
- **Order dependence**: tests that read state a prior test wrote, shared mutable
  specials left un-rebound, fixtures that clean up only on success.
- **Missing/mechanics-only docstrings** ("checks byte 2" rather than the
  invariant).
- **Exact-string assertions on report strings** (use `search` containment).
- **Vacuous `(is (every …))`** over a collection that may be empty — it passes
  with nothing to check; use `every-item`, which fails on an empty sequence (§9).
- **A split membership contract**: `(is (member …))` on a field beside an
  `assert-that` on the same object; fold it in as `has-item` inside the
  composite matcher (§3, §9).

## Inconsistency-resolution reference (§14)

Concrete inconsistencies observed across the corpora (classic, origin,
lightdrive, lexter) and their resolution:

| # | Area | Resolution |
|---|---|---|
| 1 | Assertion library | Mandate FiveAM + cl-hamcrest; homegrown macros non-conforming — migrate (§3) |
| 2 | FiveAM import style | Explicit `:import-from` recommended; `:use` tolerated absent conflicts (§5) |
| 3 | Test directory name | `test/` or `tests/`; be consistent per project (§4) |
| 4 | Test system form | Sibling `<project>-tests` or secondary `<project>/test`; consistent per project (§11) |
| 5 | Runner reporting | Canonical `run → explain! → results-status`; returns a boolean (§11) |
| 6 | Suite descriptions | Required on every suite (§6) |
| 7 | Slow-test handling | `*-slow` suites + `:skip-slow` (§6, §13) |
| 8 | Test docstrings | Docstring-as-spec required on every `def-test` (§8) |
| 9 | Test-body helpers | File-local for one-file use; `helpers.lisp` for shared (§7, §8) |
| 10 | Isolation cleanup | Both canonical: reset-macro for globals, binding-macro for objects (§7) |
| 11 | Async assertions | Polling helpers with timeout mandatory (§7) |
| 12 | Runner exports | Export exactly `run-all-tests` + `run-suite` (§5, §11) |

Rows 10 and 11 are two faces of the **Erratic Test**: Square's resolution is
Meszaros' Fresh Fixture made mandatory (§7) — every test builds its own state
and waits on conditions, not the wall clock, so order and scheduling can never
change an outcome.
