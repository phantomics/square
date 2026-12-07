# AGENTS.md — the Square repository

This repository holds the Square testing standard (`Spec.Square.md`), the `square-*`
skills (`skills/`), and the suite templates (`templates/`). Its own
documentation is a Compass corpus in `doc/`, and `Spec.Square.md` is itself a Compass
`Spec` whose front-matter carries the standard's version.

## Documentation — Compass

Project documentation follows **Compass** (Common Ontological Model for Prose
Artifacts by Structural Standard). Use the `compass-*` skills rather than
improvising documents:

- `compass-author` — scaffold a new document (Survey/Eval/Plan/Log/Ref/Guide/
  Spec/Arch/Glossary/Memo) with correct front-matter and per-genre section
  shape.
- `compass-review` — the toolchain's checks plus a judgment-level review before
  accepting a doc.
- `compass-lookup` — resolve identifiers, sections, records, and references.
- `compass-migrate` — bring a document written before Compass into the corpus,
  one at a time, changing only its form.

The skills carry the standard and its reference bundle. Load @Compass.md on
demand only if you need the source text — do not preload it.

Run `compass check` before finishing any change to the documentation, and fix
the errors it reports in the files you changed. `compass help` lists the other
commands (`show`, `outline`, `refs`, `index`, `next`, `rules`, and others).
Numbers are assigned with `compass assign` only when a person asks for it; never
edit the ledger, `doc/REGISTRY.sexp`, by hand.

Facts for this repository:

- Compass namespace: SQUARE (declared in `compass.sexp`, steward Andrew Sengul,
  solo approval)
- Docs directory: `doc/`, flat; grouping via the `component:` field. The
  standard itself, `Spec.Square.md`, is at the root.
- The `compass` command: `~/src/lisp/compass/bin/compass` (run `make build`
  there if it is stale), or `compass` on the PATH after `make install`.
- Federated repositories: COMPASS (`../../lisp/compass`), as in `compass.sexp`.
- Migration: `README.md` and the files under `templates/` have no front-matter
  and stay as they are; run checks with `--skip-unmarked`.

Essentials (full rules in Compass.md): every document opens with a §7 YAML
front-matter block; genre and status use the controlled vocabularies; decision
records are ADR-shaped (`D`-records); new documents and their records keep
provisional `<NAMESPACE>-DRAFT-<slug>` identifiers until a steward assigns
numbers; code references in Log/Plan are commit-pinned (`path:symbol@revision`),
never bare line numbers; documents authored with LLM help carry `provenance:`;
an assistant never sets `approved-by` or an authoritative status.

## Changing the standard

`Spec.Square.md`'s vocabulary and stack are controlled (§3, §15): change them only
through an accepted `Plan` or `D`-record in the `SQUARE` namespace, and raise
`schema-version` in its front-matter on acceptance. When `Spec.Square.md` changes,
update what is derived from it in the same change: `skills/reference/`, the
`square-*` skills, and `templates/`.
