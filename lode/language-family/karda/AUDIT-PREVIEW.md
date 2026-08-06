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
  helper) + this intent document + a residual-size cost probe.
- **Not shipped:** plan viewer, LSP, structured renderer, external review
  pack, ledger-era cost units, full ArrayCore UPLC kernels.
- KARD-6 is **not** complete; this is progress + intent, not a claim.
