---
name: square-author
description: Scaffold and write Square-conforming Common Lisp tests. Use when creating a test suite for a CL project, adding a test file for a new subsystem, or writing individual def-tests. Generates the package/helpers/test-* tripartite and the test-op ASDF wiring from templates, and writes docstring-as-spec tests using FiveAM + cl-hamcrest.
---

# square-author

Authoring skill for the **Square** testing standard (Software QUality
Assurance Regimen & Ethos). It scaffolds new test systems and writes
conforming tests. Read `../../Spec.Square.md` for the full standard; this skill is
the operational procedure, tracked as `../../doc/Plan.AuthoringAssistance.md`.
Section references below (§N) point into `Spec.Square.md`.

## Reference material

Read these from the shared bundle as needed; do not re-derive rules from the
full standard on every invocation:

- `../reference/stack.md` — the two-library stack, FiveAM operators, cl-hamcrest
  matchers, the `is`-vs-`assert-that` rule, assertion idioms (§3, §9).
- `../reference/layout.md` — project layout, the test package, suite hierarchy,
  naming conventions (§4, §5, §6, §12).
- `../reference/fixtures.md` — isolation and the fixture forms; the testing
  ladder (§7, §13).
- `../reference/lisp-surface.md` — idioms for macros, conditions/restarts,
  CLOS/MOP, reader/printer round-trips, packages, mgl-pax (§10).
- `../reference/conformance.md` — runner shape, ASDF `test-op` contract, the
  conformance checklist, non-conforming patterns (§11, §14, §15).

The copyable source templates live in `../../templates/`.

## When to use

- Bootstrapping a test suite for a project that has none.
- Adding a `test-<subsystem>.lisp` file for a new subsystem.
- Writing or revising individual `def-test`s.

## Inputs to establish first

- **Project name** (`<project>`) — the package/system short name.
- **Test directory** — `test/` or `tests/`; match the project if one exists,
  else default to `test/` (§4).
- **Test-system form** — sibling `<project>-tests.asd` or secondary
  `<project>/test`; match the project, else default to sibling (§11).
- **Subsystems under test** — one child suite + one `test-*` file per
  subsystem (§6).

## Procedure

### A. Bootstrapping a new suite

1. Copy the four files from `../../templates/` into `<project>/<test-dir>/`
   and the `.asd` beside the project's main system.
2. Substitute names throughout: `myproj` → `<project>`, `widgets`/`gadgets` →
   real subsystems, and the domain types (`widget`, `make-test-widget`) → the
   project's real types.
3. In `package.lisp` (§5): keep the explicit `:import-from #:fiveam`; trim the
   hamcrest matcher import to those actually used; add `:shadow` entries for
   any symbol that clashes with the system under test, each with a comment
   naming the clash; export exactly `run-all-tests` and `run-suite`.
4. In `helpers.lisp` (§6, §7, §11): define the root suite named `<project>`
   and a described child suite per subsystem; keep the canonical
   `run-all-tests`/`run-suite` bodies (`run` → `explain!` → `results-status`);
   keep only the fixture forms the project needs (state macro, factory,
   polling, resource wrapper, builders).
5. In the `.asd` (§11): set `:depends-on ("<project>" "fiveam"
   "hamcrest/fiveam" …)`, list components `:serial t` as package → helpers →
   `test-*`, and keep the `test-op` → `run-all-tests` perform. Add
   `:in-order-to ((asdf:test-op (asdf:test-op #:<test-system>)))` to the main
   system. `"hamcrest/fiveam"` must resolve to the phantomics cl-hamcrest fork
   (§3), not the Quicklisp release: confirm the fork is checked out where ASDF
   finds it (local-projects or ocicl), and record it in the next step.
6. **Offer the AGENTS snippet.** Offer to install `../../templates/AGENTS.snippet.md`
   (the Square testing block) into the project's root `AGENTS.md`, so a fresh
   OpenCode session routes test work to the `square-*` skills. If the project has
   no `AGENTS.md`, create it from the snippet; if one exists, **append** the
   Square section rather than overwriting. Fill the project-specific facts
   (namespace, test dir, test-system form, run command, and the cl-hamcrest the
   tests need — the fork and its commit). If the project also uses
   Compass, `compass-author` installs the matching documentation block; the two
   sections concatenate in one `AGENTS.md`.
7. Verify it loads and runs with the `square-run` skill.

### B. Adding a subsystem test file

1. Add a described child suite to `helpers.lisp` (and a `<subsystem>-slow`
   suite if any test is slow; §6, §13).
2. Create `test-<subsystem>.lisp` from `../../templates/test-subsystem.lisp`.
   Open with the `;;;;` preamble stating scope and **purity** (§8), then
   `(in-package #:<project>-tests)` and `(in-suite <subsystem>)`.
3. Register the new file in the `.asd` component list, in load order.

### C. Writing a def-test

1. **Docstring first (§8).** Open every `def-test` with a docstring stating the
   *invariant* in prose — the specification, not the mechanics.
2. **Arrange–Act–Assert (§1, §8).** Establish inputs, perform the action,
   assert on the result. One behavior per test.
3. **Choose the assertion (§3, §9):**
   - scalar / predicate / equality → `is`, `is-true`, `is-false`;
   - error expected → `signals`; clean completion → `finishes`;
   - CLOS instance or condition → `assert-that` + `has-slots`/`has-accessors`;
   - associative structure → `has-plist-entries` / `has-hash-entries` / …;
   - collection, exact contents → `contains` / `contains-in-any-order`;
   - collection, inclusion (others incidental) → `has-item` / `has-items`,
     with a matcher as the item when it is structured;
   - collection, a property of every member → `every-item` (never
     `(is (every …))`, which passes on an empty list).
   Prefer one `assert-that (has-slots …)` over several `is` on accessors, and
   fold a field's membership into it (`(has-accessors 'by (has-item :x) …)`)
   rather than adding a separate `(is (member …))`. A lone
   `(is (member x list))` on a scalar is fine. `contains` does not accept
   vectors; coerce, or use `contains-in-any-order` / the membership matchers.
4. **Isolate (§7).** Wrap any body touching shared state in the project's
   `with-clean-*` fixture. Use `make-test-*` factories for object setup. For
   async, use `wait-for-predicate` — never a bare `sleep`.
5. **Name (§12).** kebab-case, describing the scenario.
6. Put file-only helpers as `defun`s at the top of the file; promote anything
   reused across files to `helpers.lisp`.

## Guardrails

- **Never** introduce a homegrown assertion macro or a non-mandated framework
  (§2, §3, §14). If migrating such code (e.g. a `check`-macro suite), convert
  each check to `is`/`assert-that` and adopt the suite hierarchy.
- **Never** leave a `def-test` without a docstring.
- **Never** rely on test order; if a test fails only in a full run, it has a
  hidden dependency — fix the isolation, not the test.
- This skill **proposes** tests; run them (`square-run`) and review them
  (`square-review`) before considering them done.
