# Square project layout, package, suites, and naming

Extracted from `../../Spec.Square.md` §4, §5, §6, §12. Derived reference data;
`Spec.Square.md` is the source of truth.

## Project layout (§4)

Tests live in a single directory — `test/` or `tests/` (either is acceptable;
be consistent within a project) — in **three kinds of file**:

```
<project>/
  <project>.asd            # main system; links to the test system (§11)
  <project>-tests.asd      # or the test system defined as a secondary system
  test/
    package.lisp           # the <project>-tests package (§5)
    helpers.lisp           # suite hierarchy, runners, fixtures (§6, §7, §11)
    test-<subsystem>.lisp  # one file per subsystem under test (§8)
    …
```

- `package.lisp` defines the test package and MUST load first.
- `helpers.lisp` defines the suite hierarchy, the fixtures, and the runner
  functions. It MUST load after `package.lisp` and before any `test-*` file.
- `test-<subsystem>.lisp` files each cover one subsystem, named for it. One file
  corresponds to one leaf suite as a rule; a large subsystem may split across
  several files sharing a suite.

The test directory is **flat** — no subdirectories; files are distinguished by
the `test-` prefix and subsystem name. Load order is made explicit through
`:serial t` in the ASDF component list (§11), never left to filesystem ordering.

## The test package (§5)

Every project's tests live in a dedicated package named `<project>-tests`,
defined in `package.lisp`. The package:

- `(:use #:cl #:<project>)` — and MAY use additional internal packages of the
  system under test where tests legitimately reach into them.
- **Imports FiveAM symbols explicitly** with `:import-from #:fiveam`, not
  `(:use #:fiveam)`. Explicit import avoids package-lock conflicts and documents
  exactly which operators the suite uses. (`(:use #:fiveam)` is tolerated where
  no conflict exists, but explicit import is recommended and used by templates.)
- **Imports the cl-hamcrest matchers it uses** via
  `:import-from #:hamcrest/fiveam #:assert-that` and
  `:import-from #:hamcrest/matchers …`.
- **Shadows** any symbol that conflicts with the system under test via
  `:shadow`, with a comment naming the conflict.
- **Exports exactly two symbols**: `run-all-tests` and `run-suite`.

Canonical form (see `../../templates/package.lisp`):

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

## Suite hierarchy (§6)

Tests are organized into a **hierarchy of FiveAM suites** rooted at a single
suite named for the project, defined centrally in `helpers.lisp` (never
scattered across test files).

- **One root suite**, named for the project (`origin`, `classic`, `lightdrive`).
- Each subsystem has a **child suite** declared `:in` the root, with a
  `:description` string stating what it covers.
- A deep subsystem MAY nest further (grandchild suites).
- **Every suite MUST have a `:description`** — a reader should learn the
  system's decomposition by reading the suite list.

```lisp
(def-suite <project>
  :description "Root suite for all <Project> tests")

(def-suite <subsystem>
  :description "One-line statement of what this subsystem covers"
  :in <project>)
```

Each `test-<subsystem>.lisp` selects its suite with `(in-suite <subsystem>)`
after `(in-package …)`.

### Slow and conditional suites (§6)

Tests that are unavoidably slow (multi-second waits, subprocess spawning, large
data) belong in a dedicated `<subsystem>-slow` suite so they can be excluded
from the fast development loop, via the runner's `:skip-slow` keyword (§11).

## Naming conventions (§12)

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
