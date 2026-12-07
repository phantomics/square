---
id:            SQUARE-0001
title:         "Square: Software QUality Assurance Regimen & Ethos"
genre:         Spec
scope:         program
program:       Square
language:      en
status:        Current
authors:
  - Andrew Sengul
approved-by:   Andrew Sengul
reviewed:      2026-12-07
schema-version: "0.2.0"
provenance:
  assistant:   opencode
relates-to:
  - SQUARE-DRAFT-membership-matchers
---

# Square

**Software QUality Assurance Regimen & Ethos**

Square defines a small, rigorous methodology for the automated tests that
accompany a family of related software projects. It grew out of an ad-hoc set
of test-suite conventions — a FiveAM suite hierarchy here, a `with-clean-*`
fixture there, a homegrown assertion macro in one corner — that had served a
handful of Common Lisp projects well but was never written down, never
reconciled, and never consistent across repositories. This document is that
practice made explicit, reconciled against established prior art, and
generalized to span many projects at once.

The name is deliberate. The *Square* is the tool a builder uses to prove a
right angle — to verify that work is *true* before more is built upon it. The
standard's central goal is to express, uniformly, how a project proves its own
software correct. Read as an acronym it expands to **S**oftware **QU**ality
**A**ssurance **R**egimen & **E**thos, where the embedded `SQUA` is *Software
QUality Assurance*, *Regimen* names the disciplined practice, and *Ethos* names
the philosophy that gives the practice its shape.

Square is the correctness-proving companion to **Compass**, the documentation
standard (*Common Ontological Model for Prose Artifacts by Structural
Standard*). Compass draws and bounds a project's documents; Square proves them
true. Together — *Compass and Square* — they cover the two duties that attend
every unit of software work: **completeness** (is it documented?) and
**correctness** (is it verified?). A Compass `Log` records what was built; the
Square suite it cites is the evidence the record rests on.

The standard is deliberately **lightweight**: Square mandates no bespoke test
framework. It is a disciplined way of using two mature, widely-available
libraries — **FiveAM** for structure and running and **cl-hamcrest** for
composable assertions — plus the ASDF `test-op` contract that the wider Common
Lisp ecosystem already understands. A conforming suite is readable, runnable,
and portable without any Square-specific tooling.


## 1. Purpose and Lineage

Square is a synthesis, not an invention. It draws each of its ideas from a
mature source and keeps the pieces that fit:

- **xUnit** (Kent Beck's SUnit and its descendants). The foundational shape of
  a test framework: tests grouped into suites, a fixture that establishes a
  known state, assertions that record pass or fail, and a runner that reports
  the aggregate. Square's suite hierarchy and fixtures are xUnit's ideas in
  Common Lisp dress.
- **FiveAM** (Marco Baringer, later maintainers). The de-facto Common Lisp
  test framework: `def-suite`/`in-suite` for hierarchy, `def-test` for tests,
  `is`/`signals`/`finishes` for checks, and `run!`/`explain!` for execution
  and reporting. Square adopts FiveAM as its structural substrate rather than
  reinventing it.
- **Hamcrest** (Hamill + Crest; Java, ported widely) and its Lisp port
  **cl-hamcrest** (Alexander Artemenko). The matcher idea: an assertion is
  built from small, composable *matchers* (`has-slots`, `contains`,
  `has-plist-entries`) that read like a specification and produce a precise
  diagnostic on failure. Square uses matchers for structured and CLOS-shaped
  data where a bare equality check would be opaque.
- **Arrange–Act–Assert** (Bill Wake). The three-part shape of a test body:
  establish inputs, perform the action, assert on the result. Square's
  test-body conventions (§8) are AAA with a docstring that states the
  invariant first.
- **The test pyramid** (Mike Cohn) and the **testing-trophy** refinements. The
  guidance that a suite should be mostly fast, isolated unit tests, with fewer
  integration tests and fewer still end-to-end tests. Square's suite
  categories and slow-test segregation (§13) encode this.
- **Property-based testing** (QuickCheck; Claessen & Hughes). The idea that a
  test may assert a *property* over generated inputs rather than a single
  example. Square treats this as a first-class but optional extension (§18),
  not part of the mandatory core.
- **Test isolation and the "clean slate"** (the xUnit fixture discipline,
  sharpened by hermetic-test practice). Every test must run against a fresh,
  known state and leave no residue. Square makes this non-negotiable and gives
  it a canonical form (§7).
- **Design by Contract** (Bertrand Meyer, Eiffel). The discipline of stating a
  routine's obligations as preconditions, postconditions, and invariants.
  Square's rule that every test opens with a docstring stating the *invariant*
  it proves is DbC's vocabulary applied to tests, and CLOS method combination
  (`:before`/`:after`/`:around`) is a natural surface on which such contracts
  are asserted (§8, §10).
- **xUnit Test Patterns** (Gerard Meszaros). The catalogue that names most of
  what Square prescribes: the **Four-Phase Test** (Setup / Exercise / Verify /
  Teardown — the fuller form of AAA, whose teardown is Square's
  `unwind-protect` cleanup), **Test Data Builder** and **Object Mother** (the
  `make-test-*` factories), **Fresh Fixture** (the `with-clean-*` macros), and
  the **test smells** — "Erratic Test" and "Interacting Tests" are precisely
  the order-dependence Square forbids (§7, §14).
- **FIRST** (Robert C. Martin). The mnemonic that good unit tests are **F**ast,
  **I**solated, **R**epeatable, **S**elf-validating, and **T**imely. It is the
  compact creed behind Square's isolation ethos (§7).
- **Behavior-Driven Development and Specification by Example** (Dan North;
  Gojko Adzic). Tests written as executable specifications and kept as *living
  documentation*. This is the methodological parent of Square's
  docstring-as-spec and of its seam with Compass, where those docstrings become
  the raw material for a `Spec` (§8, §17).
- **Test sizes** (the small / medium / large taxonomy of *Software Engineering
  at Google*). A size classification by the resources a test may touch —
  process, machine, network — that maps directly onto Square's testing ladder
  and its hermeticity discipline (§13).
- **Classicist ("Detroit") testing and the test-double taxonomy**
  (Meszaros/Fowler: dummy, stub, spy, mock, fake). Square is deliberately
  classicist: it exercises real, in-image collaborators and, where a boundary
  must be stood in for, prefers **fakes** (an in-memory store, a cooperative
  executor) over mocks with recorded expectations (§7, §13).

The result is a **regimen** — a repeatable way to lay out, write, and run a
suite — married to an **ethos**: tests are executable specifications, they run
in isolation, they read as prose, and their docstrings are the first draft of
the documentation Compass will later formalize.


## 2. Scope and Non-Goals

Square is a standard for the **automated correctness tests** a project's own
developers write and run: unit tests, the light integration tests that
exercise a few units together, and the smoke tests that prove a subsystem
loads and answers. Its center of gravity is the *fast, isolated, in-image
test* — the kind run dozens of times an hour during development and once more
in CI.

It is **not** a universal quality-assurance system, and it does better by
saying so than by pretending to cover everything. The following are explicit
non-goals. In each case the recommended approach is to use the established
tool named and, where the two meet, to connect them at a seam (a suite that
invokes the external tool, or a Compass `Log` that records its results) rather
than to absorb the concern into Square.

- **Performance benchmarking and regression timing.** Square asserts
  correctness, not speed. Cede this to dedicated harnesses (e.g.
  `trivial-benchmark`); a benchmark may live beside a suite but is not a Square
  test.
- **Fuzzing and generative-input infrastructure.** The *use* of property-based
  generators inside a `def-test` is sanctioned as an extension (§18), but
  building or operating a fuzzing campaign is out of scope.
- **Coverage measurement and enforcement.** Line/branch coverage (e.g.
  `sb-cover`) is a valuable *input* to the review of a suite's completeness,
  but Square defines no coverage gate in its core; §18 sketches how one may be
  added.
- **Continuous-integration configuration.** Square specifies the ASDF
  `test-op` contract (§11) that a CI job invokes; the CI system itself
  (workflow files, runners, matrices) is outside the standard.
- **End-to-end and UI-driving tests.** Tests that require a running display, a
  live network peer, or a full deployed system are heavier artifacts with
  their own lifecycles. Square's `loopback`/smoke categories (§13) admit a
  *thin* slice of integration; anything requiring external orchestration is
  ceded to purpose-built rigs. Where the output of such a rig is worth
  *capturing and pinning* (Lexter's screenshot rig is the motivating case), the
  approval / golden-master extension of §18 brings the *methodology* — blessed
  artifacts, reviewed diffs, deterministic capture — inside Square, while the
  rig itself remains external.
- **Assertion frameworks other than the mandated stack.** Square mandates
  FiveAM + cl-hamcrest (§3). Homegrown assertion macros and alternative
  frameworks (Prove, Parachute, rove, `1am`, `sb-rt`) are explicitly
  *non-conforming* under this standard; §14 records the one homegrown pattern
  observed in the source corpora and its resolution.

A note on honesty about value: Square delivers, in its **near term**, a
*uniform, isolated, readable* test suite across a federation of projects — a
real but bounded benefit over ad-hoc conventions. Its aspirational payoffs —
docstring-to-`Spec` derivation (§17), coverage gating and property-based
profiles (§18) — are gated on tooling and should be read as a roadmap, not a
present capability.


## 3. The Testing Stack

A Square suite is built from exactly two libraries, used for two distinct
jobs. Mandating the stack is what lets tests read the same way across every
project in the federation.

### FiveAM — structure and running

FiveAM provides the skeleton: `def-suite`/`in-suite` for the suite hierarchy
(§6), `def-test` for individual tests (§8), the scalar assertion operators
below, and `run`/`run!`/`explain!`/`results-status` for execution and
reporting (§11).

The mandated FiveAM operators, and when each applies:

| Operator | Use for |
|---|---|
| `is` | The default. Any assertion expressible as `(is (predicate actual …))` — equality, membership, numeric comparison, a returned boolean. |
| `is-true` / `is-false` | A value's *truthiness* is the point (a predicate's yes/no answer), where `(is (predicate …))` would read less clearly. |
| `signals` | An action MUST raise a given condition type. |
| `finishes` | An action MUST complete without error (no specific return value asserted). |
| `pass` / `fail` | Manual control inside a `cond`/`handler-case` where no operator fits; use sparingly. |

### cl-hamcrest — composable structured assertions

cl-hamcrest provides `assert-that`, which pairs an actual value with one or
more **matchers**. Reach for it when the subject is *structured* — a CLOS
instance, a condition, a plist/alist/hash-table, or a collection whose
contents (not identity) matter — because a matcher both reads as a
specification and prints a precise diagnostic when it fails.

**Which cl-hamcrest.** The vocabulary below is provided by the phantomics fork
of cl-hamcrest, at commit `03b47a9` (the membership matchers' code is in
`0442ac2`; `03b47a9` adds their tests and documents). The Quicklisp release,
`cl-hamcrest-20230214-git`, lacks the `hamcrest/fiveam` system, `has-accessors`,
`instance-of`, and the membership matchers. A suite that depends on this
vocabulary therefore depends on the fork until the matchers reach a release, and
a project records it as the cl-hamcrest its tests need (in its `AGENTS.md`).

The matcher vocabulary a conforming suite may rely on:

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

The membership matchers accept any sequence — lists and vectors, strings
element by element — and compare raw values with `equal`. An empty sequence
fails all three. `has-items` allows extra elements and lets one element satisfy
several expected items.

### The rule of thumb

Use `is` for scalars and simple predicates; use `assert-that` with matchers
for structured or CLOS-shaped data. A test that checks three slots of an
object with three separate `is` forms SHOULD instead use one `assert-that`
with `has-slots`, because the matcher names the contract and localizes the
failure. Conversely, wrapping a plain `(= 1 (length x))` in a matcher adds
nothing; prefer `is`.

For a collection, choose by what the contract is:

- `contains` / `contains-in-any-order` when the **exact** contents are the
  contract;
- `has-item` / `has-items` when **inclusion** is the contract and the other
  members are incidental;
- `every-item` when a property of **every** member is the contract;
- a plain `(is (member x list))` stays acceptable for a scalar standing alone,
  by the same rule that says not to wrap a trivial predicate. `has-item` is
  called for when the check sits inside a composite matcher (a field of an
  object checked with `has-accessors`), or its item is itself structured.

`contains` walks its input as a list: given a vector (JSON parsed to vectors,
for instance) it signals a `type-error`, which FiveAM reports as an error, not a
failure. For a vector whose exact order is the contract, coerce it to a list
first; `contains-in-any-order` and the membership matchers accept vectors.


## 4. Project Layout

A conforming project keeps its tests in a single directory — `test/` or
`tests/` (either is acceptable; be consistent within a project) — laid out in
**three kinds of file**:

```
<project>/
  <project>.asd            # main system; links to the test system (§11)
  <project>-tests.asd      # or the test system defined as a secondary system
  test/
    package.lisp           # the <project>-tests package (§5)
    helpers.lisp           # suite hierarchy, runners, fixtures (§6, §7, §11)
    test-<subsystem>.lisp  # one file per subsystem under test (§8)
    test-<subsystem>.lisp
    …
```

- **`package.lisp`** defines the test package and MUST load first.
- **`helpers.lisp`** defines the suite hierarchy, the fixtures, and the runner
  functions. It MUST load after `package.lisp` and before any `test-*` file,
  because those files reference the suites it defines.
- **`test-<subsystem>.lisp`** files each cover one subsystem, named for it
  (`test-federation.lisp`, `test-artnet-format.lisp`). One file corresponds to
  one leaf suite (§6) as a rule; a large subsystem may split across several
  files sharing a suite.

The test directory is **flat**: files are distinguished by the `test-` prefix
and their subsystem name, not by subdirectories. The load order is made
explicit and deterministic through `:serial t` in the ASDF component list
(§11), not left to filesystem ordering.


## 5. The Test Package

Every project's tests live in a dedicated package named `<project>-tests`
(e.g. `origin-tests`, `classic-tests`, `lightdrive-tests`), defined in
`package.lisp`. The package:

- `(:use #:cl #:<project>)` — and MAY use additional internal packages of the
  system under test where tests legitimately reach into them.
- **Imports FiveAM symbols explicitly** with `:import-from #:fiveam`, rather
  than `(:use #:fiveam)`. Explicit import avoids package-lock conflicts
  between FiveAM's `is`, `test`, etc. and symbols the system under test may
  export, and documents exactly which operators the suite uses. (Using
  `#:fiveam` wholesale is tolerated where no conflict exists — origin does so —
  but explicit import is the recommended form and the one the templates use.)
- **Imports the cl-hamcrest matchers it uses** with `:import-from
  #:hamcrest/fiveam #:assert-that` and `:import-from #:hamcrest/matchers …`.
- **Shadows** any symbol that conflicts with the system under test, via
  `:shadow`, with a comment naming the conflict.
- **Exports exactly two symbols**: `run-all-tests` and `run-suite` (§11).

The canonical form (see `templates/package.lisp`):

```lisp
(defpackage #:<project>-tests
  (:use #:cl #:<project>)
  ;; Import FiveAM symbols explicitly to avoid package-lock issues.
  (:import-from #:fiveam
                #:def-suite #:in-suite #:def-test #:test
                #:is #:is-true #:is-false #:signals #:finishes
                #:explain! #:results-status #:run #:run!)
  (:import-from #:hamcrest/fiveam #:assert-that)
  (:import-from #:hamcrest/matchers
                #:has-all #:has-slots #:has-accessors
                #:has-plist-entries #:has-alist-entries #:has-hash-entries
                #:hasnt-plist-keys #:has-type #:instance-of
                #:has-length #:contains #:contains-in-any-order
                #:has-item #:has-items #:every-item
                #:any #:_)
  ;; (:shadow #:label #:description #:body)   ; only if the SUT conflicts
  (:export #:run-all-tests #:run-suite))
```


## 6. Suite Hierarchy

Tests are organized into a **hierarchy of FiveAM suites** rooted at a single
suite named for the project. The hierarchy is defined centrally in
`helpers.lisp`, never scattered across test files, so the whole shape of the
suite is visible in one place.

- There is **one root suite**, named for the project (`origin`, `classic`,
  `lightdrive`).
- Each subsystem has a **child suite** declared `:in` the root, carrying a
  `:description` string that states what it covers.
- A deep subsystem MAY nest further: a child suite may itself be the parent of
  grandchild suites.
- Every suite MUST have a `:description`. The descriptions are documentation;
  a reader should learn the system's decomposition by reading the suite list.

```lisp
(def-suite <project>
  :description "Root suite for all <Project> tests")

(def-suite <subsystem>
  :description "One-line statement of what this subsystem covers"
  :in <project>)
```

Each `test-<subsystem>.lisp` file selects its suite with `(in-suite
<subsystem>)` after its `(in-package …)` form (§8).

### Slow and conditional suites

Tests that are unavoidably slow (multi-second waits, subprocess spawning,
large data) belong in a dedicated `<subsystem>-slow` suite so they can be
excluded from the fast development loop. The runner exposes this through a
`:skip-slow` keyword (§11). Segregating slow tests keeps the default,
run-constantly suite fast, honoring the test pyramid (§1).


## 7. Fixtures and Isolation

**Isolation is the non-negotiable heart of Square.** Every test MUST run
against a fresh, known state and leave no residue that could affect another
test. A suite whose outcome depends on test order is defective regardless of
whether it currently passes. This is the **I** of FIRST (§1): a test that is
not isolated is not repeatable, and a suite of such tests is an "Erratic Test"
in Meszaros' sense (§14). Square provides three fixture forms, all defined in
`helpers.lisp`.

Where a test must stand in for a boundary it does not own, Square is
**classicist** (§1): it prefers a **fake** — a working in-image substitute such
as a memory-backed store or a cooperative executor — over a mock with recorded
call expectations. A fake keeps the test asserting on *observable behavior*
rather than on interactions, which survives refactoring; the factories and
fixtures below are how fakes are constructed and reset.

### `with-clean-*` state macros

For any global or shared state, define a `with-clean-<thing>` macro that
establishes a fresh state, runs the body, and — via `unwind-protect` —
guarantees cleanup even if the body throws. Where a subsystem carries global
state, cleanup runs **both before and after** the body, so a previous test's
crash cannot poison the next:

```lisp
(defmacro with-clean-<thing> (&body body)
  "Run BODY against fresh <thing> state, cleaning up before and after."
  `(unwind-protect
       (progn (%reset-<thing>) ,@body)
     (%reset-<thing>)))
```

Where the fresh state is a fresh *object* rather than reset globals, the macro
binds it to a well-known special variable instead:

```lisp
(defvar *test-strategy* nil)
(defmacro with-clean-strategy ((&optional (var '*test-strategy*)) &body body)
  `(let ((,var (make-instance 'memory-persistence-strategy)))
     ,@body))
```

### `make-test-*` factories

Provide `make-test-<thing>` constructor functions that build a valid instance
of a domain object from keyword arguments with sensible test defaults,
returning it ready to use. Factories keep test bodies focused on the behavior
under test rather than on object-graph construction, and they centralize the
"valid example" so a schema change touches one place:

```lisp
(defun make-test-article (&key (strategy *test-strategy*)
                               (headline "Test Article")
                               (body-text "Test body content."))
  "Create and persist a test article with sensible defaults."
  (let ((article (make-instance 'article :headline headline :body body-text)))
    (when strategy (persist-entity strategy article))
    article))
```

### Async polling utilities

Code involving threads, timers, or subprocesses must never be tested with a
bare `sleep`-then-assert, which is both slow and flaky. Provide polling
helpers that wait for a condition up to a timeout and return success/failure:

```lisp
(defun wait-for-predicate (predicate &key (timeout 5) (interval 0.1))
  "Poll PREDICATE until true or TIMEOUT elapses. Return T on success, NIL on timeout."
  (let ((deadline (+ (get-internal-real-time)
                     (* timeout internal-time-units-per-second))))
    (loop
      (when (funcall predicate) (return t))
      (when (>= (get-internal-real-time) deadline) (return nil))
      (sleep interval))))
```

### Domain builders

For suites that work with a recurring low-level datatype — byte vectors in a
wire-format suite, for instance — provide small builders (`octets`,
`ramp-bytes`, `encode-binary`) so tests express intent, not boilerplate.

### Lifecycle wrappers

For a resource that must be released (a socket, a spawned process, a
temporary file), provide a `with-<resource>` macro that acquires, binds, runs
the body, and releases under `unwind-protect` — the same discipline as the
state macros, applied to resources.


## 8. Writing Tests

A `test-<subsystem>.lisp` file has a fixed opening shape and a per-test
discipline.

### File preamble

```lisp
;;;; test/test-<subsystem>.lisp — <one-line scope>.
;;;;
;;;; <Optional note on purity: e.g. "Pure unit tests — no threads, no I/O.">

(in-package #:<project>-tests)
(in-suite <subsystem>)
```

The preamble comment states the file's scope and, importantly, its
**purity** — whether the tests are pure (no threads, no I/O, no display) or
require some resource. Declaring purity up front tells a reader and a
maintainer what the tests may safely assume.

### The test body

Every test is a `def-test` whose **first line is a docstring stating the
invariant it proves**, in prose, as a specification. The docstring is not
optional: it is the executable specification's human face and the seed of the
Compass `Spec`/`Ref` that may later be derived (§17). The body then follows
Arrange–Act–Assert (§1):

```lisp
(def-test artnet-single-universe-header ()
  "A small frame is one ArtDMX packet: correct id, little-endian opcode,
big-endian version, and a length equal to the payload."
  (let* ((d (make-artnet :sync-p nil))            ; Arrange
         (bytes (octets 10 20 30 40 50 60))
         (dgs (datagrams-for d bytes)))           ; Act
    (is (= 1 (length dgs)))                        ; Assert
    (let ((dg (first dgs)))
      (is (equalp (artnet-id-bytes) (subseq dg 0 8)))
      (is (= 6 (length (subseq dg 18)))))))
```

Conventions that hold in every test file:

- **Docstring-as-spec.** State the invariant, not the mechanics. "Release uses
  lowercase `m`" not "checks byte 2."
- **One behavior per test.** A test proves one invariant. Several closely
  related assertions about the *same* behavior belong together; unrelated
  behaviors get their own `def-test`.
- **File-local helpers up top.** Small helpers used only within a file
  (`make-artnet`, `artnet-id-bytes`) are defined as plain `defun`s at the top
  of the file, below the preamble. Cross-file helpers belong in
  `helpers.lisp` (§7).
- **Isolation via fixtures.** Any test touching shared state wraps its body in
  the appropriate `with-clean-*` macro (§7).
- **`is` vs `assert-that`.** Follow §3: scalars and predicates with `is`;
  structured/CLOS subjects with `assert-that` + matchers.
- **Section banners.** Within a file, group related tests under `;;; ----`
  comment banners naming the group.
- **Test names are kebab-case** and describe the scenario
  (`artnet-multi-universe-increments`, `process-not-found-slots`), so a
  failure report names the behavior that broke.


## 9. Assertions Reference

This section consolidates the assertion vocabulary of §3 into a single
reference, with the idiom for each common situation.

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
  assert that it **contains** the identifying information (`search`), not that
  it equals an exact string — exact report strings are brittle.
- Avoid asserting on incidental details (hash ordering, pointer identity,
  timestamps) unless they are the behavior under test.
- Fold a membership check into the matcher that states the rest of the
  contract: `(assert-that obj (has-accessors 'by (has-item :entering) 'value
  "Hello"))`, not an `assert-that` on `obj` beside an `(is (member … (by
  obj)))`.
- `every-item` fails on an empty sequence, so "every item" never holds
  vacuously. `(is (every …))` over a collection that may be empty is a vacuous
  assertion: it passes when there is nothing to check. Use `every-item`, and
  where the contract is "every item, if any", check emptiness explicitly.


## 10. Testing the Lisp-Specific Surface

Sections 3–9 apply to any test suite. This section covers the constructs that
are distinctly Common Lisp's — macros, the condition system, CLOS and the MOP,
the reader/printer, and packages — and the idioms Square prescribes for each.
These are where Square is *Common Lisp's* testing standard, not a generic one
translated into parentheses.

### Macros and compile-time behavior

A macro has two testable surfaces: the code it *expands into* and the runtime
behavior of that code.

- **Prefer behavior over expansion.** Where a macro's contract is what its
  expansion *does*, test the observable runtime effect, not the expansion text.
  Expansion tests are brittle — they fail on cosmetic changes that preserve
  meaning.
- **Assert on expansion only when the expansion is the contract.** When shape
  matters (a macro that must expand to a `let` binding a given variable, or must
  not double-evaluate an argument), assert on `(macroexpand-1 '(the-macro …))`
  with an `equal`/tree match, not a verbatim string compare.
- **Test expansion-time errors** with `signals` around a `macroexpand-1` (or a
  `compile` of an offending form): a macro that must reject misuse should be
  proven to do so at expansion time.
- **Guard against capture.** For a macro that introduces bindings, add a test
  that a user form referring to a same-named variable is not captured.

### Conditions and restarts

`signals` (§9) proves the *signaling* contract. The condition system offers
more surface than exceptions do, and Square tests it:

- **Condition contents** — assert the signaled condition's slots and report
  with `assert-that … (has-slots …)` and `(is (search "…" (princ-to-string
  c)))` (§9), not just its type.
- **Restart availability** — bind a handler, enter the signaling form, and
  assert with `compute-restarts` / `find-restart` that the expected restarts
  are established within the dynamic extent.
- **Restart selection** — drive the full path with `handler-bind` +
  `invoke-restart` (or `handler-case`) and assert on the recovered result, so
  the *interaction* of signal, handler, and restart is proven, not just the
  signal.
- Where restart testing recurs, provide a `with-…` helper in `helpers.lisp`
  (§7) that installs a handler collecting the restarts it sees.

### CLOS and the MOP

Object-oriented Lisp code has dispatch and combination behavior that ordinary
value assertions miss:

- **Dispatch** — assert that the correct method runs for a given combination of
  argument classes (a discriminator that records which method fired, then an
  `is`/`assert-that` on the record).
- **Method combination** — assert the ordering of `:before`, `:after`, and
  `:around` methods (or a custom combination) by having each append a marker to
  a list and asserting the collected order with `contains` (§9).
- **The MOP** — for metaclasses and slot annotations, assert on the computed
  slot definitions, allocation, and any custom metaobject behavior, using
  `has-slots`/`has-accessors` for instance state.

### Reader, printer, and round-trips

For any datatype with a custom `print-object` or reader syntax, assert the
**round-trip invariant**: `(read-from-string (prin1-to-string x))` reproduces
`x` under the type's own equality. Round-trip tests catch a large class of
serialization defects with one assertion and read as a clean specification of
the print/read contract. A round-trip is the smallest approval test (§18): the
"blessed artifact" is the original value itself, and the diff is `equal`.

### Symbols and packages

The package-lock hazard that §5 guards against is itself testable: assert that
the intended symbols are exported, that shadowing is in place, and that no
unintended internal symbol leaks into the package's external interface.

### Executable examples (mgl-pax transcripts)

Where an example is worth reading *as documentation*, mgl-pax lets a REPL
**transcript** be embedded in a docstring and verified — Common Lisp's answer
to Python's doctest. Such a transcript is simultaneously a test and a
documentation example, and is therefore the tightest realization of the
Compass seam (§17): the same artifact proves the code true and shows a reader
how it is used. Transcripts complement, and do not replace, the `def-test`
suite; reserve them for exemplary usage, not exhaustive coverage.


## 11. Runners and the ASDF Contract

### Runner functions

`helpers.lisp` defines exactly two exported runner functions, with a uniform
body:

```lisp
(defun run-all-tests (&key skip-slow)
  "Run all <Project> tests. Return T if all pass."
  (let ((results (run (if skip-slow '<fast-suite-list> '<project>))))
    (explain! results)
    (results-status results)))

(defun run-suite (suite-name)
  "Run a single named suite. Return T if all pass."
  (let ((results (run suite-name)))
    (explain! results)
    (results-status results)))
```

Both follow the same three-step shape: **`run` → `explain!` →
`results-status`**. `run` executes and collects results without printing;
`explain!` prints the human report; `results-status` reduces the results to a
single boolean. Returning a boolean is what makes the functions usable as a
CI gate. `run-all-tests` accepts `:skip-slow` to exclude the `*-slow` suites
(§6). `run-suite` SHOULD accept a keyword, string, or symbol and resolve it to
the interned suite symbol.

### The ASDF `test-op` contract

Tests are packaged as a **separate ASDF system** — either `<project>-tests`
(a sibling `.asd`) or `<project>/test` (a secondary system in the main
`.asd`). Either form is conforming; be consistent within a project. The test
system:

- `:depends-on` the project plus `"fiveam"` and `"hamcrest/fiveam"` (and any
  test-only libraries). `"hamcrest/fiveam"` is provided by the phantomics fork
  of cl-hamcrest named in §3, not by the Quicklisp release; the fork must be
  where ASDF finds it (a local-projects or ocicl checkout at `03b47a9` or
  later).
- Declares its components `:serial t` in the order package → helpers →
  `test-*` files (§4).
- Defines `:perform (test-op (o s) (uiop:symbol-call :<project>-tests
  :run-all-tests))`, so `(asdf:test-system :<project>)` runs the suite.
- The main system links to it with `:in-order-to ((test-op (test-op
  #:<project>/test)))` (or the sibling system name).

```lisp
(asdf:defsystem #:<project>/test
  :description "Test suite for <Project> (FiveAM + cl-hamcrest)."
  :depends-on ("<project>" "fiveam" "hamcrest/fiveam")
  :serial t
  :components ((:module "test"
                :components ((:file "package")
                             (:file "helpers")
                             (:file "test-<subsystem>"))))
  :perform (asdf:test-op (o s)
             (uiop:symbol-call '#:<project>-tests '#:run-all-tests)))
```

This is the single seam a CI job or a developer at the REPL uses:
`(asdf:test-system :<project>)` for everything, `(<project>-tests:run-suite
:<subsystem>)` for one part.


## 12. Naming Conventions

| Thing | Convention | Example |
|---|---|---|
| Test package | `<project>-tests` | `origin-tests` |
| Test directory | `test/` or `tests/` (consistent per project) | `test/` |
| Test file | `test-<subsystem>.lisp` | `test-federation.lisp` |
| Root suite | `<project>` | `origin` |
| Child suite | `<subsystem>` (lowercase, matches file) | `federation` |
| Slow suite | `<subsystem>-slow` | `supervisor-slow` |
| Test name | kebab-case scenario description | `process-not-found-slots` |
| State fixture | `with-clean-<thing>` | `with-clean-strategy` |
| Resource fixture | `with-<resource>` | `with-udp-receiver` |
| Factory | `make-test-<thing>` | `make-test-article` |
| Runner exports | `run-all-tests`, `run-suite` | — |


## 13. Test Categories and the Testing Ladder

Square recognizes a small ladder of test kinds, mirroring the test pyramid
(§1). A project's suite should be weighted toward the base.

- **Unit** — the base and the bulk. Pure or near-pure: exercise one function,
  method, or class in isolation, with no threads, network, or display. Fast
  enough to run continuously. (Most `test-*` files.)
- **Integration** — a few units exercised together against real (in-image)
  collaborators: a persistence strategy plus a model, a supervisor plus a
  managed process. Isolated via `with-clean-*` (§7), still in-image.
- **Smoke** — a coarse "does it load and answer at all?" check for a subsystem
  (e.g. `test-animator-smoke`). Cheap insurance that wiring is intact.
- **Loopback / round-trip** — a thin slice of real I/O kept fast and hermetic
  (a UDP datagram sent to an ephemeral loopback port and read back). Admitted,
  but bounded; anything needing external orchestration is out of scope (§2).
- **Approval / golden-master** (extension, §18) — output judged *whole* against
  a blessed reference artifact committed in the repository. Heavier than
  loopback and normally slow-suite; see §18 for the required discipline.
- **Slow** — any of the above whose runtime forces it out of the fast loop.
  Placed in a `*-slow` suite and excluded by `:skip-slow` (§6, §11).

Every test declares its nature implicitly through its file's purity preamble
(§8) and its suite membership (§6). A test that needs a resource it does not
declare is defective.


## 14. Inconsistency-Resolution Reference

This table records the concrete inconsistencies observed across the existing
corpora (classic, origin, lightdrive, lexter) and the resolution each receives
above. It is the rationale companion to the rules in §§3–13.

| # | Area | Observed variants | Resolution |
|---|---|---|---|
| 1 | Assertion library | FiveAM + cl-hamcrest (classic, origin, lightdrive, lexter origin-impulse); homegrown `check` macro with manual counters (lexter mouse-tests) | Mandate FiveAM + cl-hamcrest; homegrown macros non-conforming — migrate (§3) |
| 2 | FiveAM import style | `:import-from #:fiveam` explicit (classic, lightdrive) vs `(:use #:fiveam)` (origin) | Explicit `:import-from` recommended and used in templates; `:use` tolerated absent conflicts (§5) |
| 3 | Test directory name | `test/` (classic, lightdrive) vs `tests/` (origin, lexter) | Either allowed; be consistent per project (§4) |
| 4 | Test system form | sibling `<project>-tests` (origin) vs secondary `<project>/test` (lightdrive) | Either allowed; be consistent per project (§11) |
| 5 | Runner reporting | `run` + `explain!` + `results-status` (classic, lightdrive) vs `run!` directly (origin) | Canonical `run → explain! → results-status`; returns a boolean (§11) |
| 6 | Suite descriptions | Always present (classic, lightdrive, origin) | Required on every suite (§6) |
| 7 | Slow-test handling | `:skip-slow` + `*-slow` suite (origin) vs none | Standardized: `*-slow` suites + `:skip-slow` (§6, §13) |
| 8 | Test docstrings | Rich docstrings (lightdrive, origin) vs terse/none (some) | Docstring-as-spec required on every `def-test` (§8) |
| 9 | Test-body helpers | File-local `defun`s (lightdrive) vs shared `helpers.lisp` (all) | File-local for one-file use; `helpers.lisp` for shared (§7, §8) |
| 10 | Isolation cleanup | Before-and-after `unwind-protect` (origin) vs fresh-object binding (classic) | Both canonical (Meszaros' Fresh Fixture): reset-macro for globals, binding-macro for objects (§7) |
| 11 | Async assertions | Polling helpers (origin) vs bare `sleep` (elsewhere) | Polling helpers with timeout mandatory for async (§7) |
| 12 | Runner exports | `run-all-tests` + `run-suite` (all three FiveAM suites) | Export exactly these two (§5, §11) |

Rows 10 and 11 are two faces of the same defect Meszaros names the **Erratic
Test** — a test whose result depends on state or timing left by another test or
by the clock. Square's resolution is his **Fresh Fixture** discipline made
mandatory (§7): every test builds its own state and waits on conditions rather
than the wall clock, so order and scheduling can never change an outcome.


## 15. Governance, Change Process, and Conformance

### Stewardship

Square is maintained under the same discipline it imposes on the suites it
governs. A named **steward** owns the standard and its two controlled choices
— the mandated stack (§3) and the assertion vocabulary (§9). Changes are
proposed, reviewed, and versioned as Compass documents in the `SQUARE`
namespace (Square's own documentation is authored under Compass; §17).

### Changing the standard

Square carries a semantic version, recorded as `schema-version` in this
document's front-matter. Its first stated version, 0.1.0, is the standard as of
commit `0443304`; the membership-matcher amendment
([SQUARE-DRAFT-membership-matchers](doc/Plan.MembershipMatchers.md)) raised it
to 0.2.0. A change is proposed as a Compass `Plan` (or, for a single narrow
decision, a `D`-record) against the `SQUARE` namespace, reviewed, and on
acceptance the version is incremented:

- **patch** — clarifications and editorial fixes;
- **minor** — additive, backward-compatible changes (a newly-blessed matcher,
  a new optional fixture form);
- **major** — changes that can invalidate existing conforming suites (a change
  to the mandated stack, a newly-required convention).

The mandated stack and vocabulary are deliberately small; enlarging them
REQUIRES an accepted amendment, so the standard grows by conscious decision
rather than drift.

### Conformance checklist

A suite conforms to Square when:

- [ ] Tests live in a flat `test/`|`tests/` dir with `package.lisp` +
      `helpers.lisp` + `test-*.lisp` (§4).
- [ ] The `<project>-tests` package imports FiveAM and cl-hamcrest per §5 and
      exports exactly `run-all-tests` and `run-suite`; the cl-hamcrest is the
      phantomics fork that provides the §3 vocabulary.
- [ ] A single root suite with described child suites is defined centrally in
      `helpers.lisp` (§6).
- [ ] Every test touching shared state is isolated via a `with-clean-*`
      fixture; async waits use polling helpers, never bare `sleep` (§7).
- [ ] Every `def-test` opens with a docstring stating its invariant (§8).
- [ ] Assertions follow the `is`-vs-`assert-that` rule of §3/§9.
- [ ] Slow tests are segregated into `*-slow` suites and excluded by
      `:skip-slow` (§6, §13).
- [ ] A separate test system defines `test-op` → `run-all-tests` and the main
      system links via `:in-order-to` (§11).
- [ ] No homegrown assertion framework is used (§3, §14).

Conformance is upheld by convention and by review — the `square-review` skill
(§16) performs the judgment-level check, and a future validator may automate
the mechanical parts (§18).


## 16. Skills and Templates

Square ships copyable templates and three opencode skills, mirroring
Compass's `templates/` + `skills/` layout.

- **`templates/`** — real Common Lisp source, not prose skeletons:
  `package.lisp`, `helpers.lisp`, `test-subsystem.lisp`, and
  `project-tests.asd`. A new project's suite is bootstrapped by copying these
  and substituting the project name.
- **`skills/square-author/`** — scaffolds a test system from the templates and
  writes conforming `def-test`s (docstring-as-spec, correct `is`/`assert-that`
  choice, correct fixtures).
- **`skills/square-review/`** — performs the judgment-level conformance review
  of §15 that a mechanical validator cannot: suite-hierarchy fit, isolation
  correctness, docstring quality, matcher appropriateness, and detection of
  non-conforming patterns.
- **`skills/square-run/`** — loads the test system, runs it via `test-op` /
  `run-all-tests`, interprets the FiveAM report, and triages failures.


## 17. Appendix — Relationship to Compass

Square and Compass are designed as a pair, and their seams are deliberate.

- **Docstrings are the first draft of `Spec`/`Ref`.** A `def-test`'s
  docstring-as-spec (§8) states an invariant of the software in prose. These
  invariants are exactly the raw material a Compass `Spec` (normative contract)
  or `Ref` (reference manual) formalizes. A future derivation may harvest test
  docstrings into a specification skeleton, the correctness analogue of
  Compass's own derivation pipeline.
- **A `Log`'s Verification section cites its suite.** Compass's `Log` genre
  carries a `## Verification` section stating the test-run command and pass
  count. That command is Square's `test-op` seam (§11); the pass count is
  `run-all-tests`' report. The Compass record and the Square suite are two
  halves of one claim: the `Log` says what was built, the suite proves it
  works.
- **Commit-pinned references.** Compass mandates commit-pinned code references
  in `Log`/`Plan`. A test that anchors a bug fix SHOULD be referenced from the
  `Log` that records the fix, pinned to the commit that added it — so the
  documentation and the proof travel together.
- **Square documents itself under Compass.** The `SQUARE` namespace's own
  Plans, Logs, and reference material (in `doc/`) are authored as Compass
  documents, just as Compass documents itself. The pair is self-hosting:
  Compass proves Square complete, Square proves Compass's examples true.


## 18. Appendix — Forward-Looking Extensions

*Non-normative; forward-looking. These are sanctioned directions, not present
requirements.*

- **Property-based testing.** A `def-test` MAY use a generator library (e.g.
  `check-it`, or FiveAM's own `for-all`) to assert a property over generated
  inputs rather than a single example. The property statement takes the place
  of the docstring's invariant. This is an opt-in per test, not a change to
  the mandated stack.
- **Coverage as a completeness input.** A tool such as `sb-cover` may measure
  which code the suite exercises. Square defines no coverage gate in its core;
  an extension MAY add a per-project coverage profile (a floor percentage,
  enforced in CI) as a completeness signal — the correctness-side analogue of
  Compass's validation toolchain.
- **A conformance validator.** The mechanical half of the §15 checklist —
  package exports, suite descriptions present, docstrings present, no
  bare-`sleep`, no homegrown macros — is automatable. A future `square-lint`
  could enforce it in CI, leaving only the judgment-level review to
  `square-review`.
- **Fixture and factory libraries.** Recurring `make-test-*` factories and
  `with-clean-*` fixtures across a federation MAY be lifted into a shared
  test-support system, so a family of projects draws its factories from one
  reconciled source rather than duplicating them.
- **Characterization / pin-down testing.** Where a `def-test` must *record
  existing behavior* before a refactor rather than assert a designed contract —
  legacy code whose specification is effectively the code itself — write the
  test as a *pin-down*: exercise the routine, capture its observed result, and
  assert exact equality on future runs. The docstring records this intent ("Pins
  down the current output of `tokenize` prior to the reader refactor") rather
  than a designed invariant, and the test MUST be flagged as a pin-down so a
  reader knows it is a bounded exception to the docstring-as-spec rule of §8.
  **Lineage:** Michael Feathers, *Working Effectively with Legacy Code* (2004),
  where characterization tests are the canonical technique for putting untested
  legacy code under a safety net before change.
- **Metamorphic testing.** For code whose correct output is hard to state
  directly but easy to state *relationally* — a search index (the result set
  for query Q equals that for a rewritten-equivalent Q′), a compiler pass
  (semantics preserved under a source transformation), a numeric routine
  (identities such as `sort∘reverse = sort`) — a `def-test` MAY assert a
  **metamorphic relation** between the outputs of paired invocations rather than
  a single input→output pair. This supplies an oracle where no value oracle
  exists, complementing property-based testing above. **Lineage:** T. Y. Chen,
  S. C. Cheung & S. M. Yiu, *"Metamorphic Testing: A New Approach for Generating
  Next Test Cases"* (HKUST-CS98-01, 1998); Segura et al., *"A Survey on
  Metamorphic Testing"* (IEEE TSE, 2016).
- **Approval / golden-master testing.** For output that is large, structured,
  and best judged *whole* — a rendered frame, a serialized wire trace, a
  formatted report, a screenshot — a `def-test` MAY be an **approval test**: run
  the code, produce the output, and diff it against a **blessed reference
  artifact** committed alongside the test. The test passes iff the diff is
  empty. This is the sanctioned methodology for the class of output §2 otherwise
  cedes to purpose-built rigs (Lexter's screenshot rig is the motivating case),
  brought back into Square as a bounded extension. A conforming approval test
  observes this discipline:
    - **Blessed artifacts live in the repository**, under
      `test/approved/<test-name>.<ext>`, and change *only* by a reviewed commit
      — never silently regenerated by the runner.
    - **Determinism is a precondition.** The production step MUST be
      deterministic under its fixtures; any nondeterminism (timestamps, RNG,
      hash-table order, floating-point drift) is normalized or masked before
      diffing. A flaky approval test is a defect in the production step, not the
      reference.
    - **Reviewing a diff *is* accepting a spec change.** When the output
      legitimately changes, the reviewer inspects the diff, blesses the new
      artifact, and the commit that updates it is the record of the change —
      mirroring the docstring-as-spec principle of §8.
    - **Suite placement.** Approval tests over display/UI output belong in an
      `approval` (or `golden-master`) suite, normally `*-slow`, and are excluded
      from the fast loop by `:skip-slow` (§6, §13).
    - **Docstring-as-spec still applies:** state what the approved artifact
      *demonstrates* ("The compositor renders a two-pane split with a chrome
      divider."), not "matches the golden file."

  **Lineage:** the "golden master" name enters modern practice through Michael
  Feathers, *WELC* (2004) and J. B. Rainsberger; the **ApprovalTests** family
  (Llewellyn Falco, 2007–) generalized it as a first-class technique; TextTest
  (Geoff Bache, 2003) is an earlier text-oriented realization, and Jest snapshot
  testing (Facebook, 2016) its most widely-deployed modern incarnation. All are
  one idea: the verified output *is* the specification, and human review of a
  diff is the acceptance ritual.
