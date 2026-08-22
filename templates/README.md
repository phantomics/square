# Suite templates

Copyable Common Lisp source implementing a Square-conforming test suite, per
`../Square.md`. Unlike Compass's prose section-skeletons, these are real source
files: bootstrap a project's suite by copying them into `<project>/test/` and
substituting the project name.

The four templates and the §-references that govern them:

- `package.lisp` — the `<project>-tests` package: explicit FiveAM import,
  cl-hamcrest matcher import, `:shadow` slot, and the two exports (§5).
- `helpers.lisp` — the central suite hierarchy, the `run-all-tests`/`run-suite`
  runners, and the fixture forms: `with-clean-*` state macros, `make-test-*`
  factories, async polling, resource wrappers, and domain builders (§6, §7,
  §10).
- `test-subsystem.lisp` — an annotated exemplar test file: purity preamble,
  `in-package`/`in-suite`, file-local helpers, and docstring-as-spec
  `def-test`s showing both `is` and `assert-that` (§8, §9).
- `project-tests.asd` — the separate test system: dependencies, serial
  component order, the `test-op` → `run-all-tests` perform, and the
  `:in-order-to` link from the main system (§10).

## Substitutions

Replace throughout:

- `<project>` / `myproj` → the project's short name (package and system).
- `<subsystem>` / `widgets` → each subsystem under test.
- domain names (`widget`, `make-widget`) → the project's real types.

The `square-author` skill (`../skills/square-author/`) performs this
scaffolding and substitution; the `square-review` skill checks the result
against the §14 conformance checklist.
