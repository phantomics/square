# Shared reference bundle for the Square skills

Compact, derived extractions from `../../Spec.Square.md` that the Square skills
(`square-author`, `square-review`, `square-run`) read on demand, so each skill
need not re-derive the rules from the full standard on every invocation.

- `stack.md` — the mandated two-library stack, the FiveAM operator table, the
  cl-hamcrest matcher vocabulary, the `is`-vs-`assert-that` rule, and the
  assertion-idiom reference (§3, §9).
- `layout.md` — project layout, the `<project>-tests` package, the suite
  hierarchy, and the naming conventions (§4, §5, §6, §12).
- `fixtures.md` — the isolation ethos and its fixture forms (`with-clean-*`,
  `make-test-*`, async polling, resource wrappers, domain builders) and the
  testing ladder (§7, §13).
- `conformance.md` — the runner shape and ASDF `test-op` contract, the
  inconsistency-resolution table, the conformance checklist, and the
  non-conforming patterns to reject (§2, §11, §14, §15).
- `lisp-surface.md` — the idioms for testing Common Lisp's distinctive
  constructs: macros, conditions and restarts, CLOS/MOP, reader/printer
  round-trips, packages, and mgl-pax transcripts (§10).

**`Spec.Square.md` is the source of truth.** This bundle is a convenience projection
of it. If the two disagree, the standard wins; update this bundle to match. This
directory has no `SKILL.md`, so the skill loader does not treat it as a skill.
