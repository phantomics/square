<!-- Square testing standard — copyable AGENTS.md fragment.
     Paste this block into your project's root AGENTS.md and fill the <…> facts.
     Self-contained: if you also use Compass, concatenate its
     AGENTS.snippet.md block too (order does not matter). -->

## Testing — Square (Common Lisp)

Automated tests in this project follow **Square** (Software QUality Assurance
Regimen & Ethos). Use the `square-*` skills rather than improvising a suite:

- `square-author` — scaffold the test system and write conforming `def-test`s.
- `square-review` — judgment-level conformance review before accepting tests.
- `square-run` — run the suite via the ASDF `test-op` seam and triage failures.

The skills carry the standard and its reference bundle. Load @Spec.Square.md on
demand only if you need the source text — do not preload it.

Project-specific facts the skills cannot infer (fill these in):

- Compass namespace: <NAMESPACE>            <!-- e.g. ORIGIN -->
- Test directory: test/ | tests/            <!-- pick one; be consistent -->
- Test-system form: sibling <project>-tests | secondary <project>/test
- Run command: `sbcl --non-interactive --eval '(asdf:test-system :<project>)'`
- cl-hamcrest: the phantomics fork at <commit, 03b47a9 or later>, found by ASDF
  at <path>                                  <!-- the Quicklisp release lacks
  hamcrest/fiveam, has-accessors, instance-of, and the membership matchers -->
- Square version: <schema-version of Spec.Square.md the suite follows, e.g. 0.2.0>

Essentials (full rules in Spec.Square.md): FiveAM + cl-hamcrest only — no homegrown
assertion macros or alternative frameworks; every test isolated via a
`with-clean-*` fixture; no bare `sleep` in async tests (poll with a timeout);
every `def-test` opens with a docstring stating the invariant it proves;
inclusion is `has-item`/`has-items` and "every member" is `every-item`, never a
vacuous `(is (every …))`.
