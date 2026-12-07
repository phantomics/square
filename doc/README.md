# SQUARE-namespace documents

This directory holds the Compass documents of the `SQUARE` namespace itself —
the standard's own Plans, Logs, and reference material, authored under the
Compass documentation standard (`../../../lisp/compass/Compass.md`) and proven,
where they carry examples, under the Square testing standard defined in
`../Spec.Square.md`. The pair is self-hosting: Compass proves Square complete,
Square proves Compass's examples true.

Anticipated follow-on documents live here as they are written:

- `SQUARE-DRAFT-conformance-validator` — the automated `square-lint` that
  enforces the mechanical half of the §15 conformance checklist (§18).
- `SQUARE-DRAFT-shared-fixtures` — a reconciled, federation-wide test-support
  system for common `make-test-*` factories and `with-clean-*` fixtures (§18).
- `SQUARE-DRAFT-spec-derivation` — harvesting `def-test` docstrings into a
  Compass `Spec` skeleton (§17).

Files follow Compass's naming (`Plan.*.md`, `Log.*.md`, `Ref.*.md`, …) and
front-matter. Provisional identifiers use `SQUARE-DRAFT-<slug>` until a steward
assigns the canonical `SQUARE-<NNNN>` at merge.
