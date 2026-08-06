# KARD-6 — Audit preview (SEED only, not full tooling)

**Date:** 2026-08-06
**Status:** **seed** — axis/key diagnostic helper + plan/intent sketch. **Not**
full KARD-6 tooling, not a LSP, not a plan viewer.
**Not:** goal complete; not a programme FOUR-COMPLETE claim.

## Intent

KARD-6 targets an audit/review surface for Karda ArrayCore tables: a way to
**see** what a residual proof is doing over a keyed axis before (or after) it
compiles — which pools are summed, which keys are missing/duplicated, whether
the axis is empty, and (eventually) what the emitted residual UPLC costs.

The realistic end state (out of scope here) is a plan viewer + an external
review pack. This document seeds the intent and ships one small, tested
building block; everything marked *(stub)* below is a placeholder, not built.

## Axis/key diagnostic intent

A table grouped by a key extractor forms an **axis** (the set of group keys).
For an audit preview, the cheap, useful signals are:

- **empty axis** — no rows at all (the proof reduces to a 0-vs-threshold
  compare; almost certainly a wiring mistake).
- **duplicate key** — a group with more than one row. This is *expected* for
  pool-summing proofs (e.g. KARD-3 group residual sums multiple rows under one
  key), but worth surfacing so a reviewer understands the axis is *not*
  one-row-per-key.
- **missing key** — a key the caller declared as `want` (e.g. an expected pool)
  that is absent from the table — a likely fixture/integration error.

### Shipped helper (seed)

`Array_core` (under ACL) exposes a pure-string diagnostic over a `group_by`
axis — no compiler `Diagnostic` list yet, no LSP:

- `type axis_severity = Axis_info | Axis_warn`
- `type axis_finding = { severity; message }`
- `axis_findings ?want ~key_of tbl` — structured findings: empty-axis (INFO),
  one duplicate-key (WARN) per multi-row group, one missing-key (WARN) per
  absent `want` key.
- `diagnostic_axis_key ?want ~key_of tbl` — single-line `"SEVERITY: msg; …"`
  summary, or `"axis ok"` when there are no findings.

Tests (`make test-karda`): clean axis → `"axis ok"`; duplicate group "A" →
WARN naming the key; absent wanted key "Z" → WARN missing; empty table → INFO
empty axis; `axis_findings` returns structured non-empty messages.

This is deliberately a **string helper**, not a residual-CPS reimplementation.
A future plan viewer would render these findings alongside the compiled
residual (see KARD-3 group sum) rather than as a separate IR.

## Plan viewer (stub)

*(Not implemented.)* Intended: render a Karda ArrayCore table as a grouped
view (axis keys → pools → row amounts), overlay the selected pool/threshold
for a group residual proof, and annotate with `axis_findings`. The shipped
`string_of_table` / `diagnostic_axis_key` are the textual floor this would
build on; a real viewer needs a structured (HTML/terminal) renderer and is
deferred.

## External review pack placeholders

*(Not implemented.)* KARD-6 would eventually emit a review pack for external
audit. Placeholder sections, not built:

- **K (kernel correctness)** — residual proof lowers the intended host
  decision faithfully; under BE-009 `Eval_reference` the accept/reject
  outcomes match the host predicate. *(Seed evidence exists: KARD-2/3
  `Eval_reference` accept/reject tests.)*
- **q (quantitative / cost)** — residual UPLC size / execution-unit growth vs
  input size N. *(Seed measurement below; not ledger-era cost units.)*
- **APL (audit policy / language)** — surface grammar + axis semantics review.
  *(Not started; KARD-0 surface is pretty-only.)*
- **Cardano** — on-chain feasibility: is the bounded residual within script
  limits for realistic N? *(Open; full ArrayCore UPLC kernels not landed.)*

## Fusion note (KARD-4 seed)

KARD-4's goal is a **join** of two tables on a key, then a residual decision
over the joined rows. This WO ships the **host-join → joined residual** path
only; full on-chain join fusion + source maps remain open. The two fusion
shapes worth distinguishing for an audit preview:

- **Joined residual (this WO):** `Array_core.join_on` runs a **host** inner
  equi-join of two tables on key extractors → a bounded list of joined rows
  (cardinality ≤ `max_join_cardinality` = 8). Each match contributes one int
  amount (`left lovelace + right lovelace` via `join_amounts`) to a **single**
  residual `bulk_sum_residual_program` `PAdd` chain + `PLte threshold sum`
  under `TIf`. One script, one residual, summing the joined contributions.
  This is what `compile_join_sum_residual` emits.
- **Separate residuals (not shipped):** run a residual on the left pool and a
  *separate* residual on the right pool, each with its own threshold, then
  combine the two decisions. This is **not fused** — it is two scripts / two
  independent decisions over the unfused sides.

**Honesty:** the host `join_on` is **not** on-chain join fusion. There is no
source-map fusion, no audit-normal IR, and no true map/filter/reduce fusion
pass yet. Joining happens off-chain in the host; only the bounded per-match
amount list lowers to residual UPLC. Full KARD-4 fusion — on-chain join UPLC,
unbounded join cardinality, and source maps linking joined residuals to their
origin rows — is still **open**. This note records the joined-vs-separate
distinction so a future fusion IR has a target to lower to.

For residual cost, the join path with 2 matches (`amounts = [4;2]`, sum 6)
compiles to **329 `uplc_text` chars** (196 CPS body chars) — consistent with
the N=2 row of the bulk-sum cost table, as expected, since the join residual
*reuses* `bulk_sum_residual_program` (no second CPS builder). See the
KARD-5 matrix cost note below for the per-N residual-size shape.

## KARD-5 seed — dense matrix row-sum residual (N/M ≤ 4)

KARD-5 targets higher-rank ArrayCore: matrix/table-shaped data. This WO ships
a **seed only** — fixed small dense matrices (N rows, M cols, both ≤ 4) of
ints, host-prepped into a bounded amount list, then fed to the **same**
`bulk_sum_residual_program` residual builder. Two host-prep entry points:

- `matrix_row_sums m` — per-row sums, an `int list` of length N (one amount
  per row). Validates the matrix first (rectangular, non-empty, N/M ≤ 4).
- `matrix_row_cells ~row m` — one selected row's cells, an `int list` of
  length M (0-indexed `row`).
- `compile_matrix_row_sum_residual` — residual `PAdd` + `PLte` chain over the
  prepared amounts (reuses `bulk_sum_residual_program`; no second builder).

Tests (`make test-karda`): 2×2 row-sums `[3;7]` ≥ 10 → accept (unit under
BE-009); same row-sums vs 11 → reject (Failure); 3×3 row-1 cells `[2;2;2]`
≥ 6 → accept; N/M ≤ 4 enforcement (5-row and 5-col matrices raise
`Invalid_argument`). Residual CPS contains `PAdd` when the amount list has
length > 1, `PLte` throughout.

**Honesty:** this is a **seed**, not full KARD-5. Fixed dimensions only;
no unbounded scans; no on-chain matrix kernels; no higher-rank reduction.
The matrix is host-prepped; only the bounded amount list lowers to residual
UPLC. Full higher-rank ArrayCore remains open.

### Cost note — matrix row-sum residual size vs N

*(Ad-hoc measurement from compiled artifacts; honest scope below.)*

Measured the **compiled `uplc_text` character length** and CPS body length of
a matrix row-sum residual (`matrix_row_sum_residual_program`, which reuses
`bulk_sum_residual_program`) for N = 1..4 rows, with 2 cells/row so the
row-sums are `[2;4;6;8]`. Fixed config, threshold 1, no external services.

| N (rows) | row-sums | cps_body_chars | uplc_chars |
|----------|----------|----------------|------------|
| 1        | [2]      | 135            | 235        |
| 2        | [2;4]    | 190            | 329        |
| 3        | [2;4;6]  | 257            | 427        |
| 4        | [2;4;6;8]| 316            | 531        |

**Growth shape:** roughly **linear in N** — each extra row adds one
identity-cont `PAdd` block plus one integer literal (~95–105 `uplc_text`
chars/step, ~55–67 CPS chars/step). This matches the bulk-sum cost table
(the matrix residual *is* the bulk-sum residual over a host-prepared list),
confirming the seed adds **no** per-step matrix overhead beyond the shared
residual builder. The matrix row-sum happens in the host; the on-chain term
is the same unrolled `PAdd` chain.

**Honest scope:** these are **text-length** measurements, not ledger-era
CPU/memory units (which need `pluc`, still deferred). The residual is bounded
(N ≤ 4 for the matrix seed), so this is a fixed-length unrolled chain, not an
unbounded on-china matrix fold. Full ArrayCore matrix kernels (on-chain
matrix reduce/scan) remain **open** — this does not measure those because
they do not exist yet.

## Cost note — residual bulk sum size vs N

*(Ad-hoc measurement from compiled artifacts; honest scope below.)*

Measured the **compiled `uplc_text` character length** of a residual bulk-sum
threshold proof (`bulk_sum_residual_program`, the same builder KARD-3 group
residual reuses) for N = 1..8 amounts, plus the CPS body character length.

Method: shipped entry points only; amounts `[(i+1)*1_000_000 for i in 0..N-1]`,
threshold 1, fixed config. No external services. Numbers are **character
counts of textual UPLC / CPS**, not ledger-era execution units.

| N  | cps_chars | uplc_chars | Δ from N=1 |
|----|-----------|------------|------------|
| 1  | 139       | 241        | +0         |
| 2  | 200       | 337        | +96        |
| 3  | 267       | 443        | +202       |
| 4  | 338       | 555        | +314       |
| 5  | 403       | 671        | +430       |
| 6  | 468       | 793        | +552       |
| 7  | 533       | 969        | +728       |
| 8  | 598       | 1109       | +868       |

**Growth shape:** roughly **linear in N** to first order. Each additional
amount contributes one identity-cont `PAdd` block plus one integer literal;
the per-step increment is ~100–115 `uplc_text` chars for most steps (the
larger jumps at N=7/8 are dominated by longer integer-literal encodings for
bigger lovelace values, not non-linear term growth). The CPS body grows
~65–67 chars per step, consistent with a fixed-size `PAdd` continuation block.

**Honest scope:**

- These are **text-length** measurements, not ledger-era CPU/memory cost
  units (which need `pluc` execution, still deferred).
- The residual is **bounded** by `max_bulk_residual_n = 8`; this is a
  fixed-length unrolled chain, **not** an unbounded on-chain fold. Linear
  growth here is therefore a property of the unroll, not of a general list
  builtin.
- **Full ArrayCore UPLC kernels** (on-chain map/filter/group/reduce over
  rows) remain **open** — this cost note does not measure those because they
  do not exist yet. See `KARD-2-LIBRARY-EXIT.md`.

## Honest status

- **Seed shipped:** `axis_findings` / `diagnostic_axis_key` (tested string
  helper) + this intent document + residual-size cost probes.
- **KARD-4 progress (seed):** bounded **host** join + residual sum over joined
  amounts (`join_on` / `join_amounts` / `compile_join_sum_residual`) with
  accept/reject tests under BE-009 `Eval_reference`. See the fusion note above:
  this is host-join feeding a residual, **not** on-chain join fusion.
- **KARD-5 progress (seed):** fixed dense matrix row-sum / row-cells residual
  (N/M ≤ 4) via `matrix_row_sums` / `matrix_row_cells` /
  `compile_matrix_row_sum_residual`, with accept/reject + bound-enforcement
  tests. Not full higher-rank ArrayCore.
- **Not shipped:** plan viewer, LSP, structured renderer, external review
  pack, ledger-era cost units, full ArrayCore UPLC kernels, full on-chain
  join UPLC / unbounded join cardinality, true map/filter/reduce fusion IR +
  source maps.
- KARD-4/5/6 are **not** complete; this is progress + intent, not a claim.
