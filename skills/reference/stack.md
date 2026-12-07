# Square testing stack and assertion reference

Extracted from `../../Spec.Square.md` §3 and §9. Derived reference data;
`Spec.Square.md` is the source of truth. The stack and the assertion vocabulary are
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

## Which cl-hamcrest (§3, §11)

The vocabulary is provided by the **phantomics fork** of cl-hamcrest at commit
`03b47a9` (membership matchers' code in `0442ac2`). The Quicklisp release,
`cl-hamcrest-20230214-git`, lacks the `hamcrest/fiveam` system, `has-accessors`,
`instance-of`, and the membership matchers. A suite depends on the fork until
the matchers reach a release, and the project records it in its `AGENTS.md`;
the fork must be where ASDF finds it (local-projects or ocicl checkout).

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
| `has-item` | A sequence includes an element equal to a value, or matching a matcher. |
| `has-items` | A sequence includes elements matching each of several values or matchers, in any order. |
| `every-item` | Every element of a non-empty sequence matches a value or matcher. |
| `has-all` | All of several matchers hold (conjunction). |
| `any` / `_` | Wildcard placeholders within a larger matcher. |

The membership matchers accept any sequence (lists, vectors, strings element by
element) and compare raw values with `equal`. An empty sequence fails all three.
`has-items` allows extra elements and lets one element satisfy several expected
items.

## The rule of thumb (§3)

Use `is` for scalars and simple predicates; use `assert-that` with matchers for
structured or CLOS-shaped data. A test that checks three slots of an object with
three separate `is` forms SHOULD instead use one `assert-that` with `has-slots`,
because the matcher names the contract and localizes the failure. Conversely,
wrapping a plain `(= 1 (length x))` in a matcher adds nothing; prefer `is`.

For a collection, choose by what the contract is:

- `contains` / `contains-in-any-order` — the **exact** contents;
- `has-item` / `has-items` — **inclusion**, other members incidental;
- `every-item` — a property of **every** member;
- `(is (member x list))` — still fine for a scalar standing alone; use
  `has-item` when the check sits inside a composite matcher (a field checked
  with `has-accessors`) or its item is itself structured.

`contains` walks its input as a list: a vector signals a `type-error` (a FiveAM
error, not a failure). Coerce a vector to a list when exact order is the
contract; `contains-in-any-order` and the membership matchers accept vectors.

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
| A collection includes an element | `(assert-that xs (has-item :foo))` |
| …elements, among others | `(assert-that xs (has-items :foo :bar))` |
| …an element of a given shape | `(assert-that errors (has-item (has-plist-entries :field :title)))` |
| Every element has a property | `(assert-that fields (every-item (has-accessors 'mfn-by (has-item :observing))))` |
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
- Fold a membership check into the matcher that states the rest of the
  contract — `(assert-that obj (has-accessors 'by (has-item :entering) 'value
  "Hello"))` — not an `assert-that` on `obj` beside `(is (member … (by obj)))`.
- `every-item` fails on an empty sequence. `(is (every …))` over a collection
  that may be empty is **vacuous** (it passes with nothing to check); use
  `every-item`, and check emptiness explicitly where "every item, if any" is
  the contract.
