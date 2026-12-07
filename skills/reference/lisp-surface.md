# Testing the Lisp-specific surface

Extracted from `../../Spec.Square.md` §10. Derived reference data; `Spec.Square.md` is the
source of truth. These are the idioms for constructs distinctly Common Lisp's —
where Square is *Common Lisp's* testing standard, not a generic one translated
into parentheses. §§3–9 apply throughout; this file adds the CL-specific idioms.

## Macros and compile-time behavior

A macro has two testable surfaces: the code it *expands into* and the runtime
behavior of that code.

- **Prefer behavior over expansion.** Where a macro's contract is what its
  expansion *does*, test the observable runtime effect, not the expansion text.
  Expansion tests are brittle — they fail on cosmetic changes that preserve
  meaning.
- **Assert on expansion only when the expansion is the contract.** When shape
  matters (must expand to a `let` binding a given variable; must not
  double-evaluate an argument), assert on `(macroexpand-1 '(the-macro …))` with
  an `equal`/tree match, not a verbatim string compare.
- **Test expansion-time errors** with `signals` around a `macroexpand-1` (or a
  `compile` of an offending form): a macro that must reject misuse should be
  proven to do so at expansion time.
- **Guard against capture.** For a macro that introduces bindings, add a test
  that a user form referring to a same-named variable is not captured.

## Conditions and restarts

`signals` (§9) proves the *signaling* contract; the condition system offers more
surface than exceptions do, and Square tests it:

- **Condition contents** — assert the signaled condition's slots and report with
  `assert-that … (has-slots …)` and `(is (search "…" (princ-to-string c)))`,
  not just its type.
- **Restart availability** — bind a handler, enter the signaling form, and
  assert with `compute-restarts` / `find-restart` that the expected restarts are
  established within the dynamic extent.
- **Restart selection** — drive the full path with `handler-bind` +
  `invoke-restart` (or `handler-case`) and assert on the recovered result, so
  the *interaction* of signal, handler, and restart is proven, not just the
  signal.
- Where restart testing recurs, provide a `with-…` helper in `helpers.lisp` (§7)
  that installs a handler collecting the restarts it sees.

## CLOS and the MOP

- **Dispatch** — assert that the correct method runs for a given combination of
  argument classes (a discriminator that records which method fired, then an
  `is`/`assert-that` on the record).
- **Method combination** — assert the ordering of `:before`, `:after`, and
  `:around` methods (or a custom combination) by having each append a marker to
  a list and asserting the collected order with `contains` (§9).
- **The MOP** — for metaclasses and slot annotations, assert on the computed
  slot definitions, allocation, and any custom metaobject behavior, using
  `has-slots`/`has-accessors` for instance state.

## Reader, printer, and round-trips

For any datatype with a custom `print-object` or reader syntax, assert the
**round-trip invariant**: `(read-from-string (prin1-to-string x))` reproduces
`x` under the type's own equality. Round-trip tests catch a large class of
serialization defects with one assertion and read as a clean specification of
the print/read contract. A round-trip is the smallest approval test (§18): the
"blessed artifact" is the original value itself, and the diff is `equal`.

## Symbols and packages

The package-lock hazard §5 guards against is itself testable: assert that the
intended symbols are exported, that shadowing is in place, and that no unintended
internal symbol leaks into the package's external interface.

## Executable examples (mgl-pax transcripts)

Where an example is worth reading *as documentation*, mgl-pax lets a REPL
**transcript** be embedded in a docstring and verified — Common Lisp's answer to
Python's doctest. Such a transcript is simultaneously a test and a documentation
example, and is therefore the tightest realization of the Compass seam (§17):
the same artifact proves the code true and shows a reader how it is used.
Transcripts complement, and do not replace, the `def-test` suite; reserve them
for exemplary usage, not exhaustive coverage.
