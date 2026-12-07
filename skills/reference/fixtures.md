# Square fixtures, isolation, and the testing ladder

Extracted from `../../Spec.Square.md` §7 and §13. Derived reference data;
`Spec.Square.md` is the source of truth.

## The isolation ethos (§7)

**Isolation is the non-negotiable heart of Square.** Every test MUST run against
a fresh, known state and leave no residue that could affect another test. A
suite whose outcome depends on test order is defective regardless of whether it
currently passes. This is the **I** of FIRST; a non-isolated suite is an
"Erratic Test" in Meszaros' sense (§14).

Square is **classicist**: where a test must stand in for a boundary it does not
own, prefer a **fake** — a working in-image substitute (a memory-backed store, a
cooperative executor) — over a mock with recorded call expectations. A fake
keeps the test asserting on *observable behavior* rather than on interactions,
which survives refactoring.

All fixtures are defined in `helpers.lisp`.

## `with-clean-*` state macros (§7)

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

Both forms are canonical (Meszaros' Fresh Fixture): the reset-macro for globals,
the binding-macro for objects (§14 row 10).

## `make-test-*` factories (§7)

Provide `make-test-<thing>` constructor functions that build a valid instance of
a domain object from keyword arguments with sensible test defaults, returning it
ready to use. Factories keep test bodies focused on behavior and centralize the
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

## Async polling utilities (§7)

Code involving threads, timers, or subprocesses must never be tested with a bare
`sleep`-then-assert, which is both slow and flaky. Poll for a condition up to a
timeout (§14 row 11):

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

## Domain builders (§7)

For suites that work with a recurring low-level datatype — byte vectors in a
wire-format suite, for instance — provide small builders (`octets`,
`ramp-bytes`, `encode-binary`) so tests express intent, not boilerplate.

## Lifecycle wrappers (§7)

For a resource that must be released (a socket, a spawned process, a temporary
file), provide a `with-<resource>` macro that acquires, binds, runs the body,
and releases under `unwind-protect` — the same discipline as the state macros,
applied to resources.

## The testing ladder (§13)

A project's suite should be weighted toward the base (the test pyramid).

- **Unit** — the base and the bulk. Pure or near-pure: one function, method, or
  class in isolation, no threads/network/display. Fast enough to run
  continuously.
- **Integration** — a few units against real (in-image) collaborators, isolated
  via `with-clean-*`, still in-image.
- **Smoke** — a coarse "does it load and answer at all?" check for a subsystem.
- **Loopback / round-trip** — a thin slice of real I/O kept fast and hermetic (a
  UDP datagram to an ephemeral loopback port, read back). Bounded; anything
  needing external orchestration is out of scope (§2).
- **Approval / golden-master** (extension, §18) — output judged *whole* against
  a blessed reference artifact committed in the repo; heavier, normally
  slow-suite.
- **Slow** — any of the above whose runtime forces it out of the fast loop.
  Placed in a `*-slow` suite and excluded by `:skip-slow` (§6, §11).

Every test declares its nature implicitly through its file's purity preamble
(§8) and its suite membership (§6). A test that needs a resource it does not
declare is defective.
