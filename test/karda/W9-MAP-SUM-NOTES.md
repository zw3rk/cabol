# W9 — residual map-then-sum list walk (transform rung) notes

Honest residual status for Karda W9. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

## What shipped

`src/karda/array_core.{ml,mli}` gained a **map-then-sum** list-walk residual
builder, the W9 bar (the transform-each rung):

- `bulk_map_sum_list_walk_residual_program` /
  `compile_bulk_map_sum_list_walk_residual`
- `map_mode` variant: `Map_add_delta of int` (`f(x)=x+delta`) and
  `Map_double` (`f(x)=x+x`).

It reuses the shared `build_int_list_data` helper from W6/W7 (builds a
`List Data` of `IData` integers via `PMkNilData`/`PIData`/`PMkCons`).

### How the map runs on chain

The W9 builder emits real Plutus **List Data** and walks it, but — unlike W6
(sum every element), W7 (filter each element), and W8 (tag-select each pair) —
it **transforms each element on chain** before summing:

1. **Build** `List Data` via `build_int_list_data`
   (`PMkNilData` + `PIData` + `PMkCons`), right-to-left.
2. **Walk** with unrolled `PHeadList` (head) / `PTailList` (tail) /
   `PUnIData` (Data→int). For each element `i`:
   - **Map**: `PAdd` per `map_mode` → residual `mapped`.
     - `Map_add_delta delta`: `PAdd i delta` (`f(x)=x+delta`).
     - `Map_double`: `PAdd i i` (`f(x)=x+x`, no host multiply needed).
   - **Accumulate**: `PAdd acc mapped` folds the mapped value into the
     running sum.
3. **Compare** `PLte threshold sum` under `TIf` → halt unit / `TError`.

This is deliberately **stronger** than a host `List.map` feeding an int chain:
the per-element map is real residual UPLC (`PAdd`), and the mapped value is
folded into the accumulator by a second residual `PAdd`. W6 only had the raw
sum + final threshold `PLte`; W9 adds a per-element transform `PAdd` + the
accumulator `PAdd`. The `map-sum transforms elements (not a no-op sum)` test
asserts the map is real — `Map_double` on `[1;2;3]` maps to 12 (≥ threshold
10 → accept), while the unmapped sum is only 6 (< 10 → would reject).

Bound: N ≤ `max_bulk_residual_n` = 8 (same family as the other residuals).
Empty amounts map+sum to 0 (the empty list is walked zero times); the threshold
check runs against a literal `int 0`. The walk is unrolled — no recursive
`letcont` (codegen forbids a free recursive continuation).

## Verification (`make test-karda`, 81 tests green)

73 prior tests stay green; 8 new W9 tests added.

| Test | Expect |
|------|--------|
| `map-sum list walk double accept` | `[1;2;3]`, `Map_double` → 2+4+6=12 ≥ 12 → unit; CPS has list builtins + map/accumulate PAdd + PLte; `uplc_text` has `headList`/`mkCons`/`iData` + `addInteger` |
| `map-sum list walk double reject` | same, thr=20 → 12 < 20 → Failure |
| `map-sum list walk delta accept` | `[1;2;3]`, `Map_add_delta 10` → 11+12+13=36 ≥ 36 → unit |
| `map-sum list walk delta reject` | same, thr=40 → 36 < 40 → Failure |
| `map-sum transforms elements` | `Map_double [1;2;3]` → 12 ≥ 10 accept, but raw sum 6 < 10 → proves the map transforms |
| `map-sum list walk empty` | empty list built via PMkNilData; walk runs 0 steps (no PHeadList); 0 ≥ 1 false → Failure |
| `map-sum list walk cost grows with N` | `uplc_text` length strictly grows N=1→2→3→4 |
| `map-sum N bound enforced` | 9-element list raises `Invalid_argument` |

`Eval_reference` (BE-009) reduces `mkNilData`/`iData`/`mkCons`/`headList`/
`tailList`/`unIData`/`addInteger`/`lessThanEqualsInteger` on constant inputs,
so the residual is observationally evaluated to unit (accept) or Failure
(reject).

## What is NOT done (honest residual, not goal-complete)

- **No unbounded UPLC fold.** The walk is unrolled to N ≤ 8; a recursive
  on-chain fold (`PChooseList` / recursive letcont) is still open. Same
  bound family as W6/W7/W8.
- **No ledger-era Plutus cost model.** `pluc` is not ready; the "cost" test
  measures `uplc_text` character length, a proxy (more cons cells + more
  map/add steps ⇒ more text). **Not** on-chain CPU/memory units.
- **No filter+map fusion.** W7 did filter-then-sum; W9 does map-then-sum.
  A combined filter+map-then-sum (residual filter, residual map, then sum)
  is a natural future rung but not shipped here.
- **No full ArrayCore table map kernels.** This is a single map-then-sum
  residual over a host-prepared amount list, not on-chain table map fusion.

## Reference

Pattern reused from the in-package W6 `bulk_sum_list_walk_residual_program`
and W7 `bulk_filter_sum_list_walk_residual_program` (same list build +
unrolled head/tail/unI walk), extended with a per-element residual map
(`PAdd` per `map_mode`) before the accumulator fold. No cross-package import.
