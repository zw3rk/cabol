# W10 — bulk residual honesty status (filter+map fusion rung)

Honest residual status for Karda W10. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

**Bottom line:** the library exit is **not** full complete. KARD-2 is **not**
done. This is one more residual rung on the bounded-integer-fold path, not the
full on-chain ArrayCore table-kernel + ledger-cost ceiling.

## What shipped this wave (W10 — filter+map fusion)

`src/karda/array_core.{ml,mli}` gained a **filter+map-then-sum** list-walk
residual builder, the W10 bar (the fusion rung). It fuses the W7 filter and
the W9 map into a single unrolled list walk:

- `bulk_filter_map_sum_list_walk_residual_program` /
  `compile_bulk_filter_map_sum_list_walk_residual`
- Reuses the shared `build_int_list_data` helper and the `map_mode` type
  (`Map_add_delta of int` / `Map_double`) from W9.

### How the fusion runs on chain

1. **Build** `List Data` via `build_int_list_data`
   (`PMkNilData` + `PIData` + `PMkCons`), right-to-left.
2. **Walk** with unrolled `PHeadList` (head) / `PTailList` (tail) /
   `PUnIData` (Data→int). For each element `i`:
   - **Filter**: `PLte min_keep i` → residual bool `keep` (kept iff
     `min_keep ≤ i`).
   - **Branch** under `TIf keep`:
     - **keep**: **Map** `PAdd` per `map_mode` → residual `mapped`
       (`Map_add_delta delta`: `PAdd i delta`; `Map_double`: `PAdd i i`),
       then **Accumulate** `PAdd acc mapped` into the running sum.
     - **drop**: carry `acc` unchanged.
3. **Compare** `PLte threshold sum` under `TIf` → halt unit / `TError`.

Both the filter and the map are real residual UPLC (`PLte`, `PAdd` ×2), not
host `List.filter` + `List.map` feeding an int chain. The
`filter-map-sum fusion is real (filter and map genuine)` test proves both
effects are genuine by cross-checking against the W7 filter-only and W9
map-only builders:

- amounts `[1;2;3;10]`, min_keep 3, `Map_double`:
  - **filter+map fusion (W10)** keeps `[3;10]` then doubles → `6+20 = 26`.
  - **filter-only (W7)** keeps `[3;10]`, no map → `3+10 = 13`.
  - **map-all (W9)** doubles everything, no filter → `2+4+6+20 = 32`.
  - fusion `26 ≠ 13` (map is real) and `26 ≠ 32` (filter is real).
  - map needed: W10 fusion @ thr 26 **accepts**; W7 filter-only (`13 < 26`)
    **rejects**.
  - filter needed: W10 fusion @ thr 30 **rejects**; W9 map-all (`32 ≥ 30`)
    **accepts**.

Bound: N ≤ `max_bulk_residual_n` = 8 (same family as the other residuals).
Empty amounts fuse to 0 (the empty list is walked zero times); the threshold
check runs against a literal `int 0`. The walk is unrolled — no recursive
`letcont` (codegen forbids a free recursive continuation).

## What bulk residual rungs now exist (cumulative)

The bounded-integer-fold list-walk residual ladder, all N ≤ 8, all observed
under BE-009 `Eval_reference` (which reduces the list builtins + integer
primops + `ifThenElse` on constant inputs):

| Rung | Builder | Per-element residual | Wave |
|------|---------|----------------------|------|
| sum | `bulk_sum_list_walk_residual_program` | none (raw `PAdd`) | W6 |
| filter-then-sum | `bulk_filter_sum_list_walk_residual_program` | `PLte min_keep` + `TIf` | W7 |
| tagged-select sum | `tagged_sum_list_walk_residual_program` | `PEq want_tag` + `TIf` | W8 |
| map-then-sum | `bulk_map_sum_list_walk_residual_program` | map `PAdd` per `map_mode` | W9 |
| **filter+map fusion sum** | `bulk_filter_map_sum_list_walk_residual_program` | `PLte min_keep` + `TIf` + map `PAdd` per `map_mode` | **W10** |

Group/join/matrix (KARD-3/4/5) reuse the shared list-walk builder over
host-prepared amount lists; the W8 tagged select is the residual-native
group-select variant.

## What is still OPEN for full KARD-2 (NOT done)

KARD-2 full completion (`GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.4;
`KARD-2-LIBRARY-EXIT.md` FULL-COMPLETION ESCALATION) is **not** reached. The
library exit is **interim**; these remain open:

- **No unbounded UPLC fold.** Every rung above is unrolled to N ≤ 8. A
  recursive on-chain fold (`PChooseList` / recursive `letcont`) is still
  open. W10 does not change this.
- **No table-fusion UPLC kernels.** These rungs reduce a **host-prepared
  flat int list**. Full on-chain ArrayCore map/filter/group/reduce over
  table rows (real row Data, multi-column schema, table-level fusion) is not
  landed. W10 fuses filter+map over a flat amount list, not table rows.
- **No ledger-era Plutus cost model.** `pluc` is not ready. The W10 "cost"
  test measures `uplc_text` character length — a proxy (more cons cells +
  more filter-Lte/map-PAdd/accumulate-PAdd steps ⇒ more text). **Not**
  on-chain CPU/memory units.

## Do NOT claim

- Do **not** claim KARD-2 done.
- Do **not** claim the library exit is full complete.
- Do **not** claim on-chain table fusion or ledger-cost measurement shipped.
- Do **not** mark the four-language-completion goal complete. This is one
  wave of residual fusion work; the goal remains open.

## Verification (`make test-karda`, 89 tests green; was 81 at W9)

8 new W10 tests added; all prior tests stay green.

| Test | Expect |
|------|--------|
| `filter-map-sum list walk double accept` | `[1;2;3;10]`, min_keep 3, `Map_double` → kept `[3;10]` doubled 6+20=26 ≥ 26 → unit; CPS has list builtins + filter PLte + TIf + map/accumulate PAdd + PLte; `uplc_text` has list builtin + `addInteger` + `lessThanEqualsInteger` |
| `filter-map-sum list walk double reject` | same, thr=30 → 26 < 30 → Failure |
| `filter-map-sum list walk delta accept` | `[1;2;3;10]`, min_keep 3, `Map_add_delta 10` → kept `[3;10]` delta'd 13+20=33 ≥ 33 → unit |
| `filter-map-sum list walk delta reject` | same, thr=40 → 33 < 40 → Failure |
| `filter-map-sum fusion is real (filter and map genuine)` | fusion 26 ≠ filter-only 13 (map real) ≠ map-all 32 (filter real); W10 @ thr 26 accepts while W7 filter-only rejects; W10 @ thr 30 rejects while W9 map-all accepts |
| `filter-map-sum list walk empty` | empty list built via PMkNilData; walk runs 0 steps (no PHeadList); 0 < 1 → Failure |
| `filter-map-sum list walk cost grows with N` | `uplc_text` length strictly grows N=1→2→3→4 |
| `filter-map-sum N bound enforced` | 9-element list raises `Invalid_argument` |

`Eval_reference` (BE-009) reduces `mkNilData`/`iData`/`mkCons`/`headList`/
`tailList`/`unIData`/`lessThanEqualsInteger`/`ifThenElse`/`addInteger` on
constant inputs, so the fusion residual is observationally evaluated to unit
(accept) or Failure (reject).

## Reference

Pattern reused from the W7 `bulk_filter_sum_list_walk_residual_program`
(per-element `PLte min_keep` + `TIf` keep/drop) and the W9
`bulk_map_sum_list_walk_residual_program` (per-element map `PAdd` per
`map_mode` + accumulator `PAdd`), fused into one unrolled head/tail/unI walk:
on the keep branch the element is mapped then accumulated; on the drop branch
the accumulator is carried. No cross-package import.
