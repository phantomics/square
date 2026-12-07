# Square testing stack and assertion reference

Extracted from `../../Square.md` §3 and §9. Derived reference data;
`Square.md` is the source of truth. The stack and the assertion vocabulary are
**controlled choices**: enlarging them requires an accepted amendment (§15).

## The two-library mandate (§3)

A Square suite is built from exactly two libraries, used for two distinct jobs:

- **FiveAM** — structure and running: `def-suite`/`in-suite` for the hierarchy,
  `def-test` for tests, the scalar assertion operators below, and
  `run`/`run!`/`explain!`/`results-status` for execution and reporting.
- **cl-hamcrest** — composable structured assertions: `assert-that` paired with
  one or more **matchers**, for CLOS instances, conditions, associative
  structures, and collections whose contents (not identity) matter.

Homegrown assertion macros and alternative frameworks (Prove, Parachute, rove,
`1am`, `sb-rt`) are **non-conforming** (§2, §14).

## FiveAM operators (§3)

| Operator | Use for |
|---|---|
| `is` | The default. Any assertion expressible as `(is (predicate actual …))` — equality, membership, numeric comparison, a returned boolean. |
| `is-true` / `is-false` | A value's *truthiness* is the point, where `(is (predicate …))` would read less clearly. |
| `signals` | An action MUST raise a given condition type. |
| `finishes` | An action MUST complete without error (no specific return value asserted). |
| `pass` / `fail` | Manual control inside a `cond`/`handler-case` where no operator fits; use sparingly. |

## cl-hamcrest matchers (§3)

| Matcher | Asserts |
|---|---|
| `has-slots` / `has-accessors` | A CLOS instance's slots/accessors have given values. |
| `has-plist-entries` / `has-alist-entries` / `has-hash-entries` | An associative structure contains given key/value pairs. |
| `hasnt-plist-keys` | Keys are absent. |
| `has-type` / `instance-of` | The value is of a given type/class. |
| `has-length` | A sequence has a given length. |
| `contains` | A sequence contains exactly these elements, in order. |
| `contains-in-any-order` | …in any order. |
| `has-all` | All of several matchers hold (conjunction). |
| `any` / `_` | Wildcard placeholders within a larger matcher. |

## The rule of thumb (§3)

Use `is` for scalars and simple predicates; use `assert-that` with matchers for
structured or CLOS-shaped data. A test that checks three slots of an object with
three separate `is` forms SHOULD instead use one `assert-that` with `has-slots`,
because the matcher names the contract and localizes the failure. Conversely,
wrapping a plain `(= 1 (length x))` in a matcher adds nothing; prefer `is`.

## Assertion-idiom reference (§9)

| Situation | Idiom |
|---|---|
| Equality of scalars | `(is (= expected actual))` / `(is (string= …))` / `(is (equalp …))` |
| A predicate is true | `(is (subtypep 'a 'b))` or `(is-true (alive-p p))` |
| A predicate is false | `(is-false (empty-p c))` |
| An error is signaled | `(signals my-error (do-the-thing))` |
| An action completes cleanly | `(finishes (safe-operation))` |
| A CLOS instance's slots | `(assert-that obj (has-slots 'x 1 'y 2))` |
| A condition's accessors | `(assert-that c (has-accessors 'error-name "n"))` |
| A plist/alist/hash content | `(assert-that pl (has-plist-entries :k 1))` |
| A collection's exact contents | `(assert-that xs (contains 1 2 3))` |
| …order-independent | `(assert-that xs (contains-in-any-order 3 1 2))` |
| Type membership | `(assert-that v (has-type 'integer))` |
| Report-string content | `(is (search "substr" (princ-to-string c)))` |

Guidance:

- Prefer the **most specific** operator: `signals` over a `handler-case` with
  `pass`/`fail`; `has-slots` over three separate `is` forms on accessors.
- When asserting on a printed representation (a condition's report string),
  assert that it **contains** the identifying information (`search`), not that it
  equals an exact string — exact report strings are brittle.
- Avoid asserting on incidental details (hash ordering, pointer identity,
  timestamps) unless they are the behavior under test.
