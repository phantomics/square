---
id:            SQUARE-DRAFT-authoring-assistance
title:         Square Authoring-Assistance Layer
genre:         Plan
scope:         program
program:       Square
project:       ~
component:     authoring-assistance
language:      en
status:        Implemented
authors:
  - Andrew Sengul
approved-by:   Andrew Sengul
reviewed:      2026-12-07
provenance:
  assistant:  opencode
relates-to:
  - SQUARE-DRAFT-square
decisions:
  - SQUARE-DRAFT-authoring-assistance-D1
  - SQUARE-DRAFT-authoring-assistance-D2
  - SQUARE-DRAFT-authoring-assistance-D3
  - SQUARE-DRAFT-authoring-assistance-D4
  - SQUARE-DRAFT-authoring-assistance-D5
open-questions:
  - SQUARE-DRAFT-authoring-assistance-O1
  - SQUARE-DRAFT-authoring-assistance-O2
  - SQUARE-DRAFT-authoring-assistance-O3
  - SQUARE-DRAFT-authoring-assistance-O4
---

# Square Authoring-Assistance Layer: Development Plan

This document plans the authoring-assistance layer of the Square testing
standard (`../Spec.Square.md` §16): the set of LLM-assisted skills that help authors
scaffold, review, and run Square-conforming test suites. It records what the
layer is, which skills it ships, the shared reference bundle they draw on, and
the invariant that keeps assistance subordinate to human review and — when it
exists — the deterministic `square-lint` validator (§18).

This Plan is authored under Compass, as Square's own documents are (`../doc/`
README; Square §17): the pair is self-hosting, Compass proving Square complete
and Square proving Compass's examples true.

## Problem

Square's payoff depends on suites actually conforming to it — the mandated
FiveAM + cl-hamcrest stack (§3), the flat tripartite layout (§4), the
`<project>-tests` package (§5), the centrally-defined suite hierarchy (§6), the
non-negotiable isolation discipline (§7), docstring-as-spec test bodies (§8),
and the ASDF `test-op` contract (§11). Two enforcement layers are anticipated: a
future deterministic validator, `square-lint` (§18), and human review (§15).
`square-lint` does not yet exist, and even once it lands a large class of quality
concerns — suite-hierarchy fit, isolation correctness, docstring-as-spec
quality, matcher appropriateness — is **structurally beyond** what mechanical
checks can assess (§15, "Conformance is upheld by convention and by review").

Authors also face friction the standard's discipline creates but does not
remove: bootstrapping the four-file test system, remembering the per-section
conventions, choosing `is` vs `assert-that`, constructing correct `with-clean-*`
isolation, and reading a FiveAM failure report.

## Goals

- Provide **authoring** help that scaffolds a conforming test system from the
  `../templates/` Lisp source and writes docstring-as-spec `def-test`s with the
  correct assertion and fixture choices (§3, §7, §8).
- Provide **judgment-level review** of the concerns mechanical checks cannot
  make, producing a report against the §15 conformance checklist.
- Provide **execution and triage** that runs a suite via the `test-op` seam and
  interprets the FiveAM report, routing suite defects back to authoring/review.
- Keep a **harness-neutral core** so the same behaviour ports across agent
  harnesses with only an envelope change.
- Never let assistance become an authority for conformance: skills **propose**;
  human review and the future `square-lint` (§18) **dispose**.

## Settled Decisions

### SQUARE-DRAFT-authoring-assistance-D1 — Exactly three skills, split by shape

**Status:** Implemented
**Context:** The layer must serve authoring, review, and execution. These have
different interaction shapes (drafting and judgment are agent/prompt-shaped;
running a suite is execution-shaped) and different dependency profiles.
**Decision:** Ship exactly three skills — `square-author`, `square-review`,
`square-run` — matching the §16 enumeration. `square-author` and `square-review`
are agent/prompt-shaped; `square-run` drives an actual test run.
**Alternatives:** A single monolithic "square" skill (rejected: conflates
distinct trigger conditions and dependency profiles). A retrieval/lookup skill à
la Compass's `compass-lookup` (rejected: Square operates on one project's suite,
not a federated document corpus, so corpus-wide id resolution has no analogue). A
`square-lint` skill now (rejected: §18 defines `square-lint` as a deterministic
*tool*, not an LLM skill; it is tracked here as future work, not shipped as a
skill dir).

### SQUARE-DRAFT-authoring-assistance-D2 — Advisory-only until square-lint exists

**Status:** Implemented
**Context:** The mechanical half of the §15 checklist (package exports, suite
descriptions present, docstrings present, no bare-`sleep`, no homegrown macros)
is automatable as `square-lint` (§18), the deterministic backstop the skills
defer to, and it is not yet built.
**Decision:** Skills operate in **advisory-only mode** in `square-lint`'s
absence: they apply the standard's rules as best-effort guidance and state
plainly that mechanical conformance is unverified. When `square-lint` exists,
skills call it rather than reimplement its checks, leaving only judgment-level
review to `square-review`.
**Alternatives:** Block skills until `square-lint` lands (rejected: forfeits the
near-term value that needs no deterministic backstop). Reimplement mechanical
validation inside the skills (rejected: duplicates the §18 authority and invites
drift).

### SQUARE-DRAFT-authoring-assistance-D3 — Five-file shared reference bundle

**Status:** Implemented
**Context:** All three skills need the same extracted slices of `Spec.Square.md`
(the assertion vocabulary, the layout/package/suite rules, the fixture forms, the
conformance checklist, the Lisp-specific idioms). Re-deriving these from the full
standard on every invocation is wasteful and drift-prone.
**Decision:** A shared `skills/reference/` bundle holds five focused files —
`stack.md`, `layout.md`, `fixtures.md`, `conformance.md`, `lisp-surface.md` —
each a projection of specific Square sections, read on demand. `Spec.Square.md`
remains the source of truth; the bundle is a convenience projection.
**Alternatives:** Inline the standard data in every `SKILL.md` (rejected:
duplication drifts). One coarse reference file (rejected: the five concerns map
to what the skills actually query separately). Mirror Compass's four-file split
exactly (rejected: §10's Lisp-specific surface is substantial and distinct
enough to warrant its own file).

### SQUARE-DRAFT-authoring-assistance-D4 — Templates are real Lisp source

**Status:** Implemented
**Context:** Unlike Compass, whose templates are prose section-skeletons for
Markdown genres, a Square suite's output is Common Lisp source with a fixed,
mechanical shape.
**Decision:** Ship `../templates/` as real, loadable Lisp source
(`package.lisp`, `helpers.lisp`, `test-subsystem.lisp`, `project-tests.asd`).
`square-author` bootstraps a suite by copying these and substituting the project
name, rather than emitting skeletons from prose.
**Alternatives:** Prose skeletons like Compass's (rejected: Square's output is
uniform Lisp, so concrete copyable source is both simpler and more faithful).

### SQUARE-DRAFT-authoring-assistance-D5 — Harness discovery via global registration + per-project AGENTS.md

**Status:** Implemented
**Context:** OpenCode discovers skills only within the current git worktree
(`.opencode/skills/`, `.claude/skills/`, `.agents/skills/`) or from folders named
in `opencode.json` `skills.paths`. The Square (and Compass) skills live in their
own standard repos, so they are invisible while developing a *different* project
repo (origin, classic, lightdrive, …). Two things are therefore needed and are
distinct: **discovery** (making the skills visible) and **activation** (telling
the model when to use them and the project's specifics).
**Decision:** (1) Discovery is by **global registration** — the user's
`~/.config/opencode/opencode.json` lists both skill folders by absolute path in
`skills.paths`. Pointing at the real in-repo locations keeps each skill's
relative references (`../../Spec.Square.md`, `../reference/*.md`, `../../templates/`)
resolvable, because the skill tool resolves them against the skill's own
directory regardless of the working directory. (2) Activation is by a committed
per-project root `AGENTS.md`, assembled from composable per-standard fragments
(`templates/AGENTS.snippet.md` in each repo); `square-author`/`compass-author`
offer to install their fragment. Skill `description` frontmatter still does the
primary auto-selection; `AGENTS.md` raises the prior and carries facts the skills
cannot infer (namespace, test dir, test-system form, run command).
**Alternatives:** Copy or symlink the skills into `~/.config/opencode/skills/`
(rejected: individual placement breaks the skills' sibling relative references to
the standard and reference bundle). A per-project `.opencode/skills/` copy
(rejected: duplicates the skills across every repo and drifts). A single combined
Compass+Square `AGENTS.md` template (rejected: Compass is universal and Square is
CL-specific, so a project may use either alone; composable halves serve all three
cases).

## The skill set

- **`square-author`** — scaffolds a test system from the templates (package,
  helpers, `test-*`, and the `test-op` `.asd` wiring) and writes conforming
  `def-test`s: docstring-as-spec first, Arrange–Act–Assert bodies, correct
  `is`/`assert-that` choice, and correct `with-clean-*`/`make-test-*`/polling
  fixtures (§3, §7, §8, §11).
- **`square-review`** — assesses suite-hierarchy fit (§6), isolation correctness
  (§7), docstring quality (§8), matcher appropriateness (§3/§9), slow-test
  segregation (§13), the ASDF contract (§11), and non-conforming patterns (§14);
  emits a report mapped to the §15 checklist. Never the approval authority.
- **`square-run`** — loads and runs the suite via `test-op`/`run-all-tests`,
  reads the FiveAM report, and triages failures (errors-before-failures, order
  dependence, hangs, flakiness), routing suite defects to author/review (§11).

## Harness portability

Each skill separates a harness-neutral core from a harness-specific envelope.
OpenCode is the reference envelope (`skills/*/SKILL.md` with OpenCode
front-matter, registered via `opencode.json` `skills.paths`). Other harnesses
re-envelope the same core and shared reference bundle; only front-matter keys,
file layout, and the discovery mechanism change. The propose-vs-dispose
invariant (SQUARE-DRAFT-authoring-assistance-D2) holds across every harness.

**Discovery and activation across project repos (SQUARE-DRAFT-authoring-assistance-D5).** Because skills are
discovered only within the current worktree or via `skills.paths`, cross-project
availability comes from **global registration** in
`~/.config/opencode/opencode.json` (absolute `skills.paths` to `square/skills`
and `compass/skills`), and per-project **activation** from a committed root
`AGENTS.md` assembled from each standard's `templates/AGENTS.snippet.md`. A
project may adopt Compass alone, Square alone, or both — the fragments are
self-contained and concatenate.

## Open Questions

### SQUARE-DRAFT-authoring-assistance-O1 — Minimum square-lint mechanical checklist

Which subset of the §15 checklist should the first `square-lint` (§18) enforce
deterministically — package exports, suite descriptions present, docstrings
present, no bare-`sleep`, no homegrown macros — and where is the boundary with
`square-review`'s judgment-level checks?

### SQUARE-DRAFT-authoring-assistance-O2 — Federation-wide shared fixtures

§18 anticipates lifting recurring `make-test-*` factories and `with-clean-*`
fixtures into a shared test-support system across a federation. How should
`square-author` discover and draw on such a system when it exists, rather than
duplicating factories per project?

### SQUARE-DRAFT-authoring-assistance-O3 — Provenance for LLM-authored tests

When a skill authors or revises test files, what attribution should be recorded,
and where — a comment in the test file, a Compass `Log`'s provenance (§17), or
convention only? Test files are Lisp source, not Compass documents with a
front-matter `provenance:` slot.

### SQUARE-DRAFT-authoring-assistance-O4 — Portable reference targets for distribution

Global registration (SQUARE-DRAFT-authoring-assistance-D5) uses absolute local paths, and the
`AGENTS.snippet.md` `@Spec.Square.md` reference assumes the standard is reachable on
disk — neither is portable across machines or teammates. Should distribution move
to `skills.urls` / a `.well-known/skills/` endpoint, a git submodule, or a
published package, so a federation shares one canonical source rather than
per-machine absolute paths?

## Prior Art

| System | What to draw from |
|---|---|
| Square §15 | The propose-vs-dispose invariant; the checklist `square-review` encodes and `square-lint` will automate |
| Compass authoring-assistance layer | The four-skill pattern, the shared reference bundle, and the advisory-until-toolchain posture this Plan adapts |
| Ancestor corpora (classic, origin, lightdrive, lexter) | The real suite conventions the templates and review rubric encode (§14) |
| FiveAM + cl-hamcrest | The mandated stack whose vocabulary the `stack.md` reference and `square-run`'s report-reading depend on (§3) |

## Roadmap

1. **Registration + tracking (now).** `opencode.json`; this Plan.
2. **Shared reference bundle (now).** `skills/reference/` extracted from the
   standard (SQUARE-DRAFT-authoring-assistance-D3).
3. **Suite templates (now).** The four Lisp templates in `../templates/`
   (SQUARE-DRAFT-authoring-assistance-D4).
4. **Author / review / run skills (now).** Full `SKILL.md` for each (SQUARE-DRAFT-authoring-assistance-D1).
5. **Harness discovery + activation (now).** Global `skills.paths` registration
   and the composable `templates/AGENTS.snippet.md` fragment (SQUARE-DRAFT-authoring-assistance-D5).
6. **square-lint (future).** Build the deterministic validator (§18); wire each
   skill to call it instead of best-effort mechanical checking (SQUARE-DRAFT-authoring-assistance-D2).
7. **Portable distribution (future).** Resolve SQUARE-DRAFT-authoring-assistance-O4 — `skills.urls` /
   `.well-known` / submodule so the federation shares one canonical source.
8. **Shared fixture library (future).** Resolve SQUARE-DRAFT-authoring-assistance-O2 (§18).
9. **Cross-harness adapters (future).** Re-envelope the neutral core for other
   agent harnesses.

## Outstanding Work

- Resolve SQUARE-DRAFT-authoring-assistance-O1 through -O4.
- Build `square-lint` and integrate it per SQUARE-DRAFT-authoring-assistance-D2.
