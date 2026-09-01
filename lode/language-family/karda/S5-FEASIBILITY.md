# S5 — Karda ArrayCore Feasibility Note

> **Dispatch status:** Historical record only; not dispatchable. The branch
> below records the completed spike and must not be reused for new work.

**Status:** spike (M3) — 2026-08-06
**Branch:** `family/karda-dev`
**Scope:** assess whether Karda's bulk-array/obligation story is feasible as an
independent Cardano frontend, or whether it should ship as an **embedded
obligation / data-analysis library** on the CABOL substrate.

## What M3 built

`src/karda/array_core.{ml,mli}` — a host IR over keyed rows carrying
`Cabol_kernel.Value.t`:

- **Bulk ops:** `map`, `filter`, `reduce`, `group_by` (insertion-order stable),
  `length`.
- **Aggregation:** `sum_lovelace`, `sum_values` (full multi-asset monoid),
  `sum_asset`.
- **Host proofs (reduced C05 / C02):**
  - C05-shaped **conservation** (`lovelace_conserved` / `value_conserved`), with
    `compile_conservation_decision ~full:bool`.
  - C02-shaped **obligation** (`obligation_covered`), with
    `compile_obligation_decision`.
- Both proofs lower to the **shared** accept/reject CPS path
  (`Cabol_backend.Compile.compile_from_cps`) under
  `Backend_input.No_fields`; the host `bool` only selects accept vs. reject
  (halt-with-unit vs. `TError`). The decision computation itself runs on the
  host, not as generated UPLC.

Tests: 21 cases (`make test-karda`), covering bulk-op order semantics and both
proof accept/reject branches.

## Key feasibility finding — cost envelope is unknown

The work order's decision criterion is the **on-chain cost** of bulk-array
proofs versus the host-decision shape. At this prototype stage that envelope is
**unknown**, because:

1. The host proofs compute the conservation/obligation predicate in OCaml and
   emit only a constant accept/reject CPS term. The *bulk work* (map/reduce/
   group/sum) is **not yet lowered to UPLC** — there is no per-row loop, no
   on-chain fold, so `pluc` cannot yet measure the real CPU/memory of a Karda
   bulk proof. What compiles today is a fixed-size decision stub, not the array
   algebra.
2. `pluc` cost measurement for the generated UPLC is deferred
   (per `AGENTS.md`), so even the stub's cost is unmeasured.
3. Cardano has no native array/table builtin; any row/loop lowering would map
   onto UPLC lists/folds or Data-encoded rows, whose cost scales with row count
   and is the central open question for Karda's value proposition.

## Permitted outcome — Karda as a library

Per dossier `16-SENIOR-ENGINEERING-REVIEW-GUIDE.md` (OQ-KAR01/KAR04, and the
S5 review guidance): *if only a small set of combinators is compelling, Karda
should be considered an embedded obligation/data-analysis layer rather than a
full independent frontend.*

Given the unknown cost envelope, **Karda-as-library is an explicitly permitted
M3 outcome**, not a failure. Concretely, the M3 module is already shaped as a
host library: it is a pure OCaml algebra over `Value.t` that can be invoked by
other frontends (PasCard/AdaBasic/CardaLog) to phrase and compile
conservation/obligation checks without Karda owning its own parser, surface
syntax, or independent lowering.

## What is NOT decided here

- Whether the bulk algebra can be lowered to competitive UPLC at scale (needs
  real row-loop lowering + `pluc` measurements — a later milestone).
- The final surface syntax for Karda combinators (OQ-KAR01).
- Duplicate-keyed-table policy (OQ-KAR04) — `group_by` currently preserves all
  rows; a set-dedup semantics is open.

## Recommendation

Ship M3 as the **host-library spike**: the ArrayCore algebra + conservation and
obligation proofs are useful as-is and compose with the existing CPS path. Do
**not** promote Karda to an independent frontend until a row-loop lowering
exists and `pluc` shows the bulk-proof cost envelope is acceptable. If that
envelope turns out unfavourable, the M3 library outcome stands as the delivery.
