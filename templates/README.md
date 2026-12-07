# Suite templates

Copyable Common Lisp source implementing a Square-conforming test suite, per
`../Spec.Square.md`. Unlike Compass's prose section-skeletons, these are real source
files: bootstrap a project's suite by copying them into `<project>/test/` and
substituting the project name.

The four templates and the §-references that govern them:

- `package.lisp` — the `<project>-tests` package: explicit FiveAM import,
  cl-hamcrest matcher import (including the membership matchers `has-item`,
  `has-items`, `every-item`), `:shadow` slot, and the two exports (§5).
- `helpers.lisp` — the central suite hierarchy, the `run-all-tests`/`run-suite`
  runners, and the fixture forms: `with-clean-*` state macros, `make-test-*`
  factories, async polling, resource wrappers, and domain builders (§6, §7,
  §11).
- `test-subsystem.lisp` — an annotated exemplar test file: purity preamble,
  `in-package`/`in-suite`, file-local helpers, and docstring-as-spec
  `def-test`s showing both `is` and `assert-that`, and the membership matchers
  folded into a composite matcher and used for "every item" (§3, §8, §9).

The templates assume the phantomics fork of cl-hamcrest at `03b47a9` or later
(§3); the Quicklisp release lacks `hamcrest/fiveam` and several matchers they
use.
- `project-tests.asd` — the separate test system: dependencies, serial
  component order, the `test-op` → `run-all-tests` perform, and the
  `:in-order-to` link from the main system (§11).
- `AGENTS.snippet.md` — a composable AGENTS.md fragment (the Square testing
  block) a project pastes into its root `AGENTS.md`, so a fresh OpenCode session
  routes test work to the `square-*` skills. It is self-contained and concatenates
  with Compass's matching block for projects using both standards. `square-author`
  offers to install it when bootstrapping a suite.

## Substitutions

Replace throughout:

- `<project>` / `myproj` → the project's short name (package and system).
- `<subsystem>` / `widgets` → each subsystem under test.
- domain names (`widget`, `make-widget`) → the project's real types.

The `square-author` skill (`../skills/square-author/`) performs this
scaffolding and substitution; the `square-review` skill checks the result
against the §15 conformance checklist.
