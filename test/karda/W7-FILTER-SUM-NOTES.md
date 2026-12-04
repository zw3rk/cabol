# W7 — residual filter-then-sum list walk (map/filter rung) notes

Honest residual status for Karda W7. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

## What shipped

`src/karda/array_core.{ml,mli}` gained a **filter-then-sum** list-walk
residual builder, the W7 bar (the filter rung):

- `bulk_filter_sum_list_walk_residual_program` /
  `compile_bulk_filter_sum_list_walk_residual`

Plus a small W6 refactor: the shared `build_int_list_data` helper (builds a
`List Data` of `IData` integers via `PMkNilData`/`PIData`/`PMkCons`) was
extracted to the top of the residual section. The W6
`bulk_sum_list_walk_residual_program` now calls it unchanged in behavior
(verified: 60 prior tests still green).

### How the filter runs on chain

The W7 builder emits real Plutus **List Data** and walks it, but — unlike
W6 which sums every element — it **filters on chain**:

1. **Build** `List Data` via `build_int_list_data`
   (`PMkNilData` + `PIData` + `PMkCons`), right-to-left.
2. **Walk** with unrolled `PHeadList` (head) / `PTailList` (tail) /
   `PUnIData` (Data→int). For each element `i`:
   - **Filter**: `PLte min_keep i` → residual bool `keep` (true iff
     `min_keep ≤ i`, i.e. `i` is kept).
   - **Conditional add**: `TIf keep (PAdd acc i) acc` — the keep branch
     computes `acc+i` and walks the tail; the drop branch carries `acc`
     unchanged and walks the tail. Dropped elements do not affect the sum.
3. **Compare** `PLte threshold sum` under `TIf` → halt unit / `TError`.

This is deliberately **stronger** than W6: the filter (`PLte min_keep` +
`TIf`) is real residual UPLC, not host `List.filter` feeding an int chain.
W6 only had the final threshold `PLte`/`TIf`; W7 adds a per-element filter
`PLte` + `TIf`. The `filter-sum stronger than plain sum` test asserts the
filter path costs strictly more UPLC text than the plain list-walk sum at
the same N — confirming it is the genuine filter rung.

Bound: N ≤ `max_bulk_residual_n` = 8 (same family as the other residuals).
The walk is unrolled — no recursive `letcont` (codegen forbids a free
recursive continuation).

## Verification (`make test-karda`, 67 tests green)

| Test | Expect |
|------|--------|
| `filter-sum list walk accept` | `[1;5;3;8]`, min_keep=5, thr=10 → kept 5+8=13 ≥ 10 → unit; CPS has list builtins + filter PLte + TIf + PAdd; `uplc_text` has `headList`/`mkCons`/`iData` + `lessThanEqualsInteger` |
| `filter-sum list walk reject` | same, thr=20 → kept 13 < 20 → Failure |
| `filter-sum list walk all dropped` | min_keep=100 drops all → kept 0 < 10 → Failure (unfiltered sum 17 ≥ 10 would accept → proves the filter drops) |
| `filter-sum list walk cost grows with N` | `uplc_text` length strictly grows N=1→2→3→4 |
| `filter-sum stronger than plain sum` | filter-sum N=2 > plain list-walk sum N=2 (filter PLte + TIf add cost) |
| `filter-sum list walk empty` | empty list built via PMkNilData; walk runs 0 steps (no PHeadList); 0 ≥ 1 false → Failure |
| `filter-sum N bound enforced` | 9-element list raises `Invalid_argument` |

`Eval_reference` (BE-009) reduces `mkNilData`/`iData`/`mkCons`/`headList`/
`tailList`/`unIData`/`lessThanEqualsInteger`/`ifThenElse`/`addInteger` on
constant inputs, so the residual is observationally evaluated to unit
(accept) or Failure (reject).

## What is NOT done (honest residual, not goal-complete)

- **No unbounded UPLC fold.** The walk is unrolled to N ≤ 8; a recursive
  on-chain fold (`PChooseList` / recursive letcont) is still open. Same
  bound family as W6.
- **No ledger-era Plutus cost model.** `pluc` is not ready; the "cost"
  tests measure `uplc_text` character length, a proxy (more cons cells +
  more filter/add steps ⇒ more text). **Not** on-chain CPU/memory units.
- **No map (transform-each).** This is filter-then-sum only; a
  map-then-sum (residual `PMul`/transform per element) is a natural next
  rung but not shipped here.
- **No full ArrayCore map/filter/group UPLC table kernels.** This is a
  single filter-then-sum residual over a host-prepared amount list, not
  on-chain table filter fusion.

## Reference

Pattern reused from the in-package W6
`bulk_sum_list_walk_residual_program` (same list build + unrolled walk),
extended with a per-element `PLte`-filter + `TIf` conditional add. No
cross-package import.
