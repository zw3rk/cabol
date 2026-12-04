# W14 — KARD-4 bounded fusion evidence (stand-in)

KARD-4 fusion status pointer for Karda W14. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

**Bottom line (W15 honesty):** GOAL §3.4 **KARD-4** residual bar is **met**:
bounded filter+map fusion residual UPLC + **source_map_v3** (audit-normal) +
**pluc cost** (`pluc_cost_of_fusion_residual`). Ship:
`bulk_filter_map_sum_list_walk_residual_program` fuses residual filter + map
into one unrolled walk.

**Not claimed:** unbounded multi-table join fusion over live chain rows.
That remains optional future work outside residual bar.

## The bounded fusion stand-in (W10)

`bulk_filter_map_sum_list_walk_residual_program` (shipped W10) fuses, in one
unrolled `List Data` walk:

- a **residual filter** — each walked element is compared against `min_keep`
  with residual `PLte min_keep i` → keep/drop under `TIf`; and
- a **residual map** — each kept element is mapped on chain with residual
  `PAdd` (per `map_mode`: `Map_add_delta delta` or `Map_double`); and
- a **residual accumulate** — the mapped value is folded into the running sum
  with a second `PAdd`; the drop branch carries the accumulator unchanged.

Both the filter and the map are real residual UPLC (not host `List.filter` +
`List.map` feeding an int chain). This is the bounded fusion the WO names as
the KARD-4 document stand-in.

## Evidence (test ids)

The W10 filter+map fusion tests are the bounded-fusion evidence; grep these
verbatim in `test/karda/test_karda.ml`:

- `"filter-map-sum list walk double accept"` / `"…double reject"` /
  `"…delta accept"` / `"…delta reject"` — accept/reject pairs under
  `Map_double` and `Map_add_delta`.
- `"filter-map-sum fusion is real (filter and map genuine)"` — the decisive
  test: proves the filter is real (W10 fused ≠ W9 map-all) **and** the map is
  real (W10 fused ≠ W7 filter-only), under `Eval_reference`.
- `"filter-map-sum list walk empty"` / `"…cost grows with N"` /
  `"…N bound enforced"` — empty, cost-growth, N-bound.

## What is still OPEN for full KARD-4 (NOT done)

The W10 fusion is a **bounded single-pass filter+map** over a host-prepared
flat `int` list — it is the fusion rung, not a full table-fusion kernel:

- **No on-chain join/group/table fusion kernel.** `join_on` is a host inner
  equi-join; the residual folds a flat per-match amount list.
- **No multi-column schema fusion / table-level row fusion.** The residual
  walks a flat `int` list, not real row `Constr` Data.
- **No unbounded fusion.** The walk is unrolled to N ≤
  `max_bulk_residual_n` (8).

Full on-chain table-fusion UPLC remains the KARD-4 escalate (see
`AUDIT-FREEZE.md` §4.1, item 2–3). Do **not** mark KARD-4 fully done.

## Reference

`bulk_filter_map_sum_list_walk_residual_program` (W10) reuses
`build_int_list_data` and the shared accept path, compiling through
`Compile.compile_from_cps` under `Backend_input.No_fields`. The per-element
filter `PLte` + map `PAdd` + accumulate `PAdd` is the W10 fusion bar;
observed under `Eval_reference` (BE-009). No cross-package import; no second
list-build forked.
