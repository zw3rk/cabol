# REVIEW — `Compile.compile_from_cps` / backend service

**Reviewer:** GLM-5.2 (R5-backend)
**Worktree:** `family/m2-kernel`
**Sources:** `src/backend/compile.mli`, `src/backend/compile.ml`, `src/backend/backend_input.mli`, `src/backend/backend_config.mli`, `src/backend/cps_builder.mli`, `lode/language-family/m1/BACKEND-CONTRACT.md`
**Scope:** FE-consumption readiness of the backend service for the **PasCard** product frontend; correctness of **BE-E010**; gaps implied by the **provisional** stability label.
**Date:** 2026-08-05

---

## Summary

The pure UPLC backend service is a clean, well-scoped entry point. Its shape —
`Backend_config.t -> Backend_input.t -> compile_outcome`, a record of
`artifacts : Backend_artifacts.t option` and `diagnostics : Diagnostic.t list` —
matches the M1 contract (`BACKEND-CONTRACT.md`) and the documented pipeline
(§2.2) is implemented step-for-step in `compile.ml`. The effect boundary
(no pluc, no costing, no eval, no filesystem) is honoured: the function only
reads `config`/`input` and returns in-memory artifacts.

For **PasCard**, the recommended path is already clearly signposted: build CPS
through `Cabol_backend.Cps_builder` (which exposes **no** `TSelect` constructor),
pass `field_strategy = No_fields`, and let field access be lowered to primops
before CPS. `BE-E010` is correctly implemented as the defence-in-depth gate
against hand-built / deserialized CPS that smuggles a `TSelect` through.

**Net:** the API surface and the `No_fields` story are *consumable* by PasCard
today for vertical slices. But the contract is explicitly **provisional**,
there are three real consumption blockers (name-supply determinism, span
threading, `purpose` typing), and one BE-E010 edge worth tightening. None are
surprising — they are exactly the gaps the contract itself flags. Promotion to
`stable` is gated on BE-014 (ADR-031 approval + thin real PasCard CPS smoke +
CABOL migration), which has not happened.

---

## Strengths

1. **Effect boundary is real and enforced by structure.** `compile_from_cps`
   only touches its two arguments and the in-memory CPS/UPLC IR; no `Unix`,
   no `In_channel`, no `Sys.command`, no pluc. The docstring on `compile.ml:8`
   and the contract §2.2 agree. This is the property that makes the service
   safe to embed in a frontend tool (LSP, CLI) without dragging eval/costing
   semantics into it.

2. **BE-006 invariant is enforced defensively in two places.**
   - `outcome_error` hard-resets `artifacts = None`.
   - `outcome_ok` re-checks `Diagnostic.has_error diags` and downgrades to
     `outcome_error` if any Error slipped through a success path
     (`compile.ml:223-226`).
   So artifacts are genuinely never partial, matching the contract
   `artifacts = None ⟺ ≥1 Error` invariant.

3. **BE-E010 is correct and well-targeted.**
   - It walks the *whole* term, not just the top level (`fold_term` recurses
     into every subterm of `TLet`/`TLetCont`/`TApp`/`TContApp`/`TPrimApp`/
     `TIf`/`THalt`, and into the inner term of a `TSelect`).
   - It collects *all* offending field names and emits one diagnostic per
     field (`compile.ml:68-94`), so a frontend debugging hand-built CPS sees
     every violation, not just the first.
   - Severity is `Error`, origin `Backend`, and the `help` text correctly
     redirects new frontends to `No_fields` / `Cabol_fields`.

4. **Pipeline is the documented sequence, in order.** Counter reset → field
   admit → CPS optimize → CPS WF → codegen → structural pre → UPLC opt →
   structural post → optional semantic → print/maps → artifact
   (`compile.ml:232-357`). Each hard-failure short-circuits to
   `outcome_error`; warnings (e.g. `BE-UPLC-STRUCT-W`) accumulate into
   `diags_acc` without aborting. This is faithful to BACKEND-CONTRACT §3.

5. **`Cps_builder` makes the happy path hard to get wrong.** It forces a
   `span` on every helper (`cps_builder.mli:32`) and deliberately omits a
   `select`/`TSelect` helper (`cps_builder.mli:8-9, 40`). A PasCard frontend
   that only uses `Cps_builder` cannot trigger BE-E010 by construction.

6. **Source-map story degrades gracefully for non-CABOL.** When
   `source_map_locs = None` and `emit_source_map = true`, maps still emit
   with empty loc tables (`compile.ml:189-190`), so PasCard can request a
   map skeleton before it wires real FE name→loc tables. This is the
   documented "fine for non-CABOL scaffolding" path.

7. **Diagnostic mapping is independent of LSP/linol.** Backend diagnostics
   use `Cabol_backend.Diagnostic.t` with stable codes (`BE-E010`,
   `BE-CPS-WF`, `BE-CODEGEN`, `BE-UPLC-STRUCT`, `BE-UPLC-STRUCT-W`,
   `BE-UPLC-SEM`); the frontend maps at the edge. This is the right
   separation for a multi-frontend substrate.

---

## Issues

### I1 — Process-global name counters break parallelism (determinism, contract §7.1)

`reset_per_call_state` resets three *process-global* supplies
(`Transform_utils.reset_var_counter`,
`Cabol_uplc.Span_tree_enhanced.reset_span_counter`,
`Cabol_uplc.Uplc_ast.reset_names`) at the *start* of every call
(`compile.ml:21-24, 235`). This makes **sequential** calls deterministic
(same `(config,input)` → byte-identical `uplc_text`/fingerprint/diagnostic
sequence) but **parallel in-process compiles unsafe** — two concurrent
`compile_from_cps` calls will interleave counter increments and produce
non-deterministic UPLC names. The contract admits this explicitly (§7.1:
"parallel in-process compiles remain unsafe until per-call name supply lands
(`deterministic_seed`)").

`Backend_config.deterministic_seed` exists but is a no-op today
(`backend_config.mli` comment: "Reserved for per-call name supply seeding
once globals are removed").

**Impact for PasCard:** Low for a batch CLI (one compile at a time), but a
real hazard for an LSP server or a parallel build driver that may compile
multiple validators concurrently. Any PasCard tooling that fans out must
serialize backend calls or accept the risk.

### I2 — `Cps_ast.term` does not store spans; BE-E010 and source maps lose loc precision

`Cps_builder` *requires* a `span` on every helper, but
`cps_builder.mli:42-44` and `BACKEND-CONTRACT.md` §9 both state that
spans are **discarded after the mandatory parameter** — `Cps_ast.term` has
no span field yet. Consequences:

- `BE-E010` diagnostics carry **no primary location** (the `error_be_e010`
  helper in `compile.ml:35-48` never passes `~loc`). A PasCard author with
  hand-built CPS gets "field selection (TSelect .foo) is not admitted" with
  no pointer to *where* in the program.
- Source maps fall back to CPS-span / unlocated mappings when
  `source_map_locs = None`, which the contract itself labels "not Class A".

This is documented and the API shape is forward-compatible (spans will
thread in later), but it is a genuine quality gap for a product-track
frontend today.

### I3 — `purpose : string option` is untyped metadata

`Backend_input.t.purpose` is a free-form string
(`backend_input.mli:42-43`; "Script purpose tag as free-form metadata for
now (kernel types later)"). The kernel now has typed purpose machinery
(M2 slices: KERN-002a spending purpose view, KERN-004 interval, KERN-008a
bounds), so "later" is approaching. Until `purpose` is typed (or at least
validated against the six V3 purpose names), a PasCard frontend can write
`purpose = Some "spening"` and the backend will happily echo it into
metadata. This is not a hard error, but it is a class of bug the M2 kernel
work exists to eliminate.

### I4 — BE-E010 message omits the program location context

Minor: `error_be_e010` (`compile.ml:35-48`) prints only the field name. For
hand-built CPS with many `TSelect`s, grouping/collation would help (e.g.
deduplicate fields, or attach a term-index). Not a correctness issue; a DX
polish item.

### I5 — Compact text emitted even when not requested

`print_uplc` (`compile.ml:176-210`) computes `compact` unconditionally
(`Uplc_pp.string_of_program_compact`) and stores it in artifacts whenever
code reaches the success path. When `emit_source_map` is false and
`pretty` is true, `uplc_text` is the pretty form and `uplc_compact_text`
is `Some compact` — so the compact form is always present in artifacts
even though the config has no `emit_compact` flag. Harmless (it's a
derived view), but it means artifacts carry an artifact the config never
asked for. Worth a doc note or an `option`-ification if artifact size
matters.

### I6 — `BE-CODEGEN` catches arbitrary `exn`

The codegen fallback (`compile.ml:271-279`) maps *any* exception
(`Printexc.to_string exn`) to `BE-CODEGEN`. This is robust (codegen never
raises an uncaught exception out of `compile_from_cps`) but means a
genuine internal bug (e.g. `Not_found`, `Assert_failure`) surfaces as a
user-facing "UPLC codegen failed: …" Error rather than a crash. For a
product frontend this is the right tradeoff (never crash the LSP), but it
can mask real bugs; ensure the codegen module has its own internal
assertions/telemetry.

---

## Must-fix before PasCard

Ordered by priority for a product-track PasCard vertical (C01 → C02 → C03 →
C06 per PROGRAMME-PLAN §M3).

1. **(Blocker for LSP / parallel tooling) Per-call name supply.** Convert the
   three process-global counters into per-call state threaded through the
   pipeline (or seeded from `deterministic_seed`). Without this, any PasCard
   tool that compiles concurrently is non-deterministic. This is the single
   largest correctness gap and is exactly what `deterministic_seed` is
   reserved for. (Contract §7.1; tracked there.)

2. **(Blocker for good diagnostics/maps) Thread spans into `Cps_ast.term`.**
   Today `Cps_builder` collects spans and throws them away. Attach them to
   the term so (a) `BE-E010` can attach a primary loc, and (b) PasCard can
   emit Class A source maps without shipping its own loc tables. This also
   future-proofs the `source_map_locs` handoff (CABOL snapshots before
   `compile_from_cps` resets counters — a fragile coupling that span-threading
   removes).

3. **(Should-fix) Type `purpose`.** Replace `string option` with a typed
   purpose (the six V3 purposes) or at minimum validate the string against
   the known set, so a PasCard `SPENDING` validator cannot be mis-tagged.
   Coordinate with the M2 kernel purpose types (KERN-002a et al.).

4. **(Should-fix) Pin the contract version for PasCard consumption.** The
   contract is `0.1.0-provisional`. Before PasCard depends on it
   non-trivially, record the consumed version somewhere PasCard's build can
   assert against (e.g. a `backend_contract_version` constant PasCard reads).
   Otherwise an additive (allowed) or version-bumped (allowed with review)
   change silently shifts under the frontend. This is a BE-014 concern.

5. **(Nice-to-have) `BE-E010` primary loc + dedup.** Attaches to #2; once
   spans are in the term, give each `TSelect` its loc and collapse repeated
   field names.

Items 1–2 are also the documented promotion criteria for `stable`
(BE-014 / ADR-031), so fixing them serves both PasCard and the contract's
own exit gate.

---

## Verdict

**Consumable now for vertical slices; not yet stable, and the contract says
so honestly.**

A PasCard frontend can today call `compile_from_cps` with
`field_strategy = No_fields`, build CPS through `Cps_builder`, and get
correct UPLC artifacts with the BE-006 invariant holding. BE-E010 is
implemented correctly and defends exactly the boundary the design intends.
The effect boundary is clean.

The gaps are the ones the provisional label advertises: process-global
counters (I1), discarded spans (I2), and an untyped `purpose` (I3) are the
three that materially affect a *product-track* frontend's quality bar.
None block a first C01 vertical; all three should close before PasCard
claims product maturity or before the contract is promoted to `stable`
(BE-014). Items I4–I6 are DX/robustness polish, not blockers.

**Recommendation:** green-light PasCard FE work against the current surface
for C01, but treat (1) per-call name supply and (2) span-threading as
hard dependencies on the path to M3 / `stable`, and land (3) typed
`purpose` alongside the M2 kernel purpose types rather than after.
