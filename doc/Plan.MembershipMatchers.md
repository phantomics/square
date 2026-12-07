---
id:            SQUARE-DRAFT-membership-matchers
title:         Membership Matchers Plan
genre:         Plan
scope:         program
program:       Square
component:     vocabulary
language:      en
status:        Accepted
authors:
  - Andrew Sengul
approved-by:   Andrew Sengul
reviewed:      2026-12-07
provenance:
  assistant:   opencode
relates-to:
  - SQUARE-0001
cites:
  - title:     "phantomics/cl-hamcrest: add has-item, has-items and every-item matchers"
    locator:   "commit 0442ac2, src/matchers.lisp"
    external:  true
  - title:     "phantomics/cl-hamcrest: pin code changes, update tests and docs (0.6.0)"
    locator:   "commit 03b47a9, t/matchers.lisp, ChangeLog.md"
    external:  true
  - title:     "Quicklisp release cl-hamcrest-20230214-git"
    locator:   "exports of hamcrest/matchers; no hamcrest/fiveam system"
    external:  true
  - title:     "Java Hamcrest: hasItem, hasItems, everyItem"
    locator:   "org.hamcrest.Matchers"
    external:  true
  - title:     "PyHamcrest: has_item, has_items, only_contains"
    locator:   "hamcrest.library.collection"
    external:  true
decisions:
  - SQUARE-DRAFT-membership-matchers-D1
  - SQUARE-DRAFT-membership-matchers-D2
  - SQUARE-DRAFT-membership-matchers-D3
---

# Membership Matchers: Development Plan

This Plan amends the Square standard ([SQUARE-0001](../Spec.Square.md)) to
add three membership matchers — `has-item`, `has-items`, and `every-item` — to
its controlled assertion vocabulary (§3, §9), names the cl-hamcrest that
provides them, and raises Square's version from 0.1.0 to 0.2.0. It follows the
change process of Square §15: the vocabulary is controlled, so enlarging it
requires an accepted amendment, and a newly blessed matcher is a **minor**
change. The work it unblocks is step 6 of Seed's legacy cleanup (SEED-0019),
whose test suites are to be converted once, with these matchers, rather than
converted and then revised.

## Problem

Square's matcher vocabulary covers "the collection is exactly these"
(`contains`, `contains-in-any-order`) and "it has this length" (`has-length`),
but not "the collection includes this". A membership check is therefore written
`(is (member :entering (mfn-by f)))`, which cannot sit inside a composite
matcher, so one contract is split across an `assert-that` and a separate `is`:

```lisp
(assert-that written (has-accessors 'mfn-value "Hello"))
(is (member :entering (mfn-by written)))
```

The forces:

- **Composition.** A field's inclusion cannot nest inside `has-accessors` or
  `has-slots`, so the object's contract is stated twice.
- **Diagnostics.** `(is (member …))` reports only that NIL is not true; a
  matcher reports the collection searched.
- **Structured items.** "The errors include one on `:keywords` from the `:meta`
  collection" needs a matcher as the item, which `member` cannot express without
  a hand-written `:test`.
- **Vectors.** `contains` walks its input as a list (a vector signals a
  `type-error`), so JSON parsed to vectors (as by `com.inuoe.jzon`) cannot be
  checked with it.
- **Vacuous truth.** `(is (every … xs))` passes on an empty list unless the
  length is checked too.

The Hamcrest family has long had these matchers (Java Hamcrest's `hasItem`,
`hasItems`, `everyItem`; PyHamcrest's `has_item`, `has_items`,
`only_contains`). Neither the 40ants cl-hamcrest nor its Quicklisp release has
them. The phantomics fork now does: the matchers in `0442ac2`, with tests,
documentation, and a 0.6.0 ChangeLog entry in `03b47a9`.

## Goals

- Bless `has-item`, `has-items`, and `every-item` in Square's vocabulary, with
  a rule for choosing among them and the existing collection matchers.
- State which cl-hamcrest a conforming suite depends on.
- Give Square a stated version, and raise it for this additive change.
- Keep everything derived from `Spec.Square.md` — the reference bundle, the skills,
  the templates — in step with it, in the same change.

## Settled Decisions

### SQUARE-DRAFT-membership-matchers-D1 — Bless has-item, has-items, and every-item

**Status:** Proposed
**Context:** The forces above. The owner has decided that Square takes the
three matchers, and that they are blessed before SEED-0019 step 6 so Seed's
suites are converted once.
**Decision:** Add the three to the §3 matcher table and the §5 package form,
with these semantics (as built in the fork):

- `has-item` — some element of a sequence (list or vector, strings included)
  is `equal` to a value, or satisfies a matcher. An empty sequence fails.
- `has-items` — each of several values or matchers is matched by some element,
  in any order; extra elements are allowed, and one element may satisfy several
  expected items. At least one expected item is required.
- `every-item` — every element of a **non-empty** sequence matches a value or
  matcher; an empty sequence fails, so the check never holds vacuously.

The §3 rule of thumb gains the choosing rule: `contains` /
`contains-in-any-order` when the exact contents are the contract; `has-item` /
`has-items` when inclusion is the contract and other members are incidental;
`every-item` when a property of every member is the contract; and a plain
`(is (member x list))` stays acceptable for a scalar standing alone, by the
rule that a trivial predicate is not wrapped in a matcher. §9 gains the
corresponding idiom rows and the guidance that `(is (every …))` over a
collection that may be empty is a vacuous assertion.
**Alternatives:** Keep `(is (member …))` and `(is (every …))` (rejected: the
forces above — no composition, poor diagnostics, vacuous truth). Bless only
`has-item` (rejected: `has-items` is the common multi-member case, and
`every-item` is the only non-vacuous "every"). Add `only-contains` as
PyHamcrest has (rejected for now: `every-item` with an alternative matcher
covers it, and the vocabulary grows only by need, §15).

### SQUARE-DRAFT-membership-matchers-D2 — The phantomics fork provides the vocabulary

**Status:** Proposed
**Context:** The Quicklisp release, `cl-hamcrest-20230214-git`, lacks not only
the three new matchers but also the `hamcrest/fiveam` system, `has-accessors`,
and `instance-of`, all of which Square's vocabulary and templates already use.
A suite that loads the Quicklisp release fails at load or read time.
**Decision:** §3 names the provider: the phantomics fork of cl-hamcrest, at
`03b47a9` (the matchers' code is in `0442ac2`; `03b47a9` adds their tests and
documents). A suite that depends on Square's vocabulary depends on that fork
until the matchers reach a release. Projects record the fork in the Square
block of their `AGENTS.md`, and `square-run` recognises the symptom of the wrong
one being loaded.
**Alternatives:** Wait for a Quicklisp release (rejected: blocks SEED-0019 and
already fails for `hamcrest/fiveam`). Leave the provider unstated (rejected: the
standard's own templates would not load from the default dist). Vendor the
matchers into a Square test-support system (rejected: duplicates the library
and forks the vocabulary; offering them upstream to 40ants/cl-hamcrest is the
better route).

### SQUARE-DRAFT-membership-matchers-D3 — Square states a version; this is 0.2.0

**Status:** Proposed
**Context:** Square §15 says the standard carries a semantic version and that a
newly blessed matcher is a minor change, but `Spec.Square.md` stated no version.
**Decision:** `Spec.Square.md` becomes a Compass `Spec` whose front-matter carries
`schema-version`, as Compass's own standard does. The standard as of commit
`0443304` is version 0.1.0; this amendment raises it to 0.2.0. §15 says where
the version is recorded.
**Alternatives:** Record the version only in this Plan (rejected: a reader of
the standard could not see it). Start at 1.0.0 (rejected: the standard is still
`Draft`, and its toolchain, `square-lint`, is unbuilt).

## The Amendment

Changes to `Spec.Square.md`:

1. **§3, the stack** — names the phantomics fork at `03b47a9` as the
   cl-hamcrest that provides `hamcrest/fiveam` and the vocabulary
   (SQUARE-DRAFT-membership-matchers-D2).
2. **§3, the matcher table** — gains `has-item`, `has-items`, `every-item`.
3. **§3, the rule of thumb** — gains the choosing rule of
   SQUARE-DRAFT-membership-matchers-D1.
4. **§5, the package form** — imports the three matchers.
5. **§9, the idiom table** — gains rows for inclusion, several members, a
   structured member, and a property of every member; its guidance notes that
   `every-item` fails on an empty sequence and that `(is (every …))` over a
   possibly-empty collection is vacuous.
6. **§11** — notes that `"hamcrest/fiveam"` comes from the fork.
7. **§15 and the front-matter** — the stated version
   (SQUARE-DRAFT-membership-matchers-D3).

Derived changes, in the same change:

- `skills/reference/stack.md`, `layout.md`, `conformance.md` — the tables, the
  rule, the package form, the provider, and two new patterns to flag.
- `square-review` — flags `(is (member …))` beside an `assert-that` on the same
  object, a vacuous `(is (every …))`, and `contains` applied to a vector.
- `square-author` — chooses among the collection matchers by the rule.
- `square-run` — recognises an undefined `HAS-ITEM` or a missing
  `HAMCREST/FIVEAM` package as the Quicklisp release loaded instead of the fork.
- `templates/` — `package.lisp` imports the three; `test-subsystem.lisp` shows
  them; `project-tests.asd` names the fork; `AGENTS.snippet.md` gains a line for
  the cl-hamcrest a project needs.

## Verification

The §3 and §9 claims were evaluated against the fork at `03b47a9` in SBCL
2.3.4, loading `hamcrest/fiveam` from the fork's checkout. All held:

- `has-item` matches a raw value by `equal` (strings included), a structured
  item given as a matcher, an element of a vector, and a character of a string;
  `_` works inside it; an empty sequence fails with "Result is empty"; a
  non-sequence fails with "Value is not a sequence".
- `has-items` accepts extra elements, lets one element satisfy two expected
  items, and names the first expected item not found.
- `every-item` passes on a vector, names the first failing element, fails on an
  empty sequence, and nests `has-accessors` with `has-item`.
- `has-accessors` with a nested `has-item` states a field's inclusion in one
  `assert-that`.
- `contains` on a vector signals a `type-error`; `contains-in-any-order`
  accepts a vector; `(every #'integerp '())` is true, the vacuous case
  `every-item` replaces.

## Prior Art

Table: Prior systems and what this plan draws from each.

| System | What to draw from |
|---|---|
| Java Hamcrest | `hasItem`, `hasItems` (shorthand for a conjunction of `hasItem`s), `everyItem` |
| PyHamcrest | `has_item`, `has_items`, `only_contains`; the same semantics in a dynamic language |
| cl-hamcrest `contains` | The `equal` comparison, the `_` wildcard, and the "Item with index N" failure context the new matchers reuse |
| Compass §13 | The change process and semantic versioning Square §15 mirrors |

## Roadmap

1. **Fork (done).** The matchers, tests, and documents in phantomics
   cl-hamcrest at `03b47a9`.
2. **Amendment (this change).** `Spec.Square.md` at 0.2.0 and its derived files.
3. **Acceptance.** The steward accepts this Plan; `compass assign` numbers it
   and `Spec.Square.md` when asked.
4. **Seed.** SEED-0019 step 6 converts Seed's suites with the three matchers.
5. **Upstream.** Offer the matchers to 40ants/cl-hamcrest; when a release
   carries them, amend §3 to name it (a patch change).
