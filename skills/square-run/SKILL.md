---
name: square-run
description: Load, run, and triage a Square-conforming Common Lisp test suite. Use to execute a project's tests via the ASDF test-op contract or the run-all-tests/run-suite runners, interpret the FiveAM report, and diagnose failures. Knows the fast-loop (:skip-slow) and single-suite workflows and how to read FiveAM pass/fail/error output.
---

# square-run

Execution and triage skill for the **Square** testing standard. It runs a
suite and makes sense of the result. It is tracked as
`../../doc/Plan.AuthoringAssistance.md`. Section references (§N) point into
`../../Spec.Square.md`.

## Reference material

Read from the shared bundle as needed:

- `../reference/conformance.md` — the runner shape and ASDF `test-op` contract,
  how to read the FiveAM report, and the non-conforming patterns that surface as
  failures (§11, §14).
- `../reference/fixtures.md` — the isolation forms and polling helpers, for
  triaging order-dependence and hang/timeout failures (§7).

## When to use

- Running a project's tests after a change (fast loop or full).
- Running one suite while iterating on a subsystem.
- Diagnosing why a suite fails, errors, or hangs.

## How to run

Prefer the ASDF seam; fall back to the runner functions at the REPL.

### Full run via the ASDF contract (§11)
```lisp
(asdf:test-system :myproj)        ; loads the test system and runs run-all-tests
```
From a shell, the same via the implementation's `--eval`, e.g. SBCL:
```
sbcl --non-interactive \
     --eval '(asdf:load-system :myproj-tests)' \
     --eval '(uiop:quit (if (myproj-tests:run-all-tests) 0 1))'
```
`run-all-tests` returns a boolean; map it to the process exit code for CI.

### Fast development loop (§6, §13)
```lisp
(myproj-tests:run-all-tests :skip-slow t)   ; omit the *-slow suites
```

### A single suite while iterating (§11)
```lisp
(myproj-tests:run-suite :widgets)           ; keyword, string, or symbol
```

### Loading first, if needed
```lisp
(asdf:load-system :myproj-tests)            ; then call the runners directly
```

## Reading the FiveAM report

`explain!` prints one character per test as it runs, then details:

- `.` — pass.
- `f` — **failure**: an assertion's condition was false. The report shows the
  form, the expected, and the actual. This is a real defect in code or test.
- `X`/`E` — **error**: the test body signaled an unhandled condition (often a
  setup problem, a missing fixture, or a genuine crash in the code).
- `s` — skipped (e.g. a test guarded out).

`results-status` (and therefore the runner's return value) is `T` only if there
are zero failures and zero errors.

## Triage

1. **Errors before failures.** An `E` often means a fixture or load problem
   that cascades; fix those first, then re-run.
   - **Wrong cl-hamcrest loaded (§3).** If loading fails with
     `Component "hamcrest/fiveam" not found`, or the test package's
     `defpackage` fails because `HAS-ITEM`, `HAS-ITEMS`, `EVERY-ITEM`,
     `HAS-ACCESSORS`, or `INSTANCE-OF` is not found in `HAMCREST/MATCHERS`, ASDF
     found the Quicklisp release (or a fork older than `03b47a9`) instead of
     the phantomics fork. Check with
     `(asdf:system-source-directory "hamcrest")`, then put the fork where ASDF
     finds it first (local-projects or ocicl). This is an environment problem,
     not a code defect: report it, don't edit the suite.
   - A `type-error` saying a vector "is not of type LIST" inside an
     `assert-that` usually means `contains` was given a vector; route to
     `square-author` (coerce, or use `contains-in-any-order` / the membership
     matchers).
2. **Isolate the failing test.** Re-run just its suite (`run-suite`) or, at the
   REPL, the single `def-test` via `(fiveam:run! 'test-name)`.
3. **Order dependence (§7).** If a test passes alone but fails in a full run,
   suspect shared state: a missing `with-clean-*`, an un-rebound special, or a
   fixture that cleans up only on success. This is a suite defect — route to
   `square-review` / `square-author`, do not "fix" by reordering.
4. **Hang or timeout.** Suspect a bare `sleep` or a real deadlock in async
   code; a conforming suite polls with a timeout (§7). Interrupt, find the
   blocking test, and check for a missing timeout.
5. **Flaky pass/fail.** Almost always isolation or timing; treat as a defect,
   not noise.
6. **Report.** State the command run, the pass/fail/error counts, and — on
   failure — the failing test names with the expected/actual from the report.
   This is exactly what a Compass `Log`'s `## Verification` section records
   (§17): the run command and the pass count.

## Invariants

- Runs are **read-only** with respect to source; fixes are handed to
  `square-author`.
- A green run means zero failures **and** zero errors; a run that errors out
  during load is not a pass.
