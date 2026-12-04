# W6 — list-walk bulk sum residual (NR-BULK-UPLC rung) notes

Honest residual status for Karda W6. Lives under `test/karda/` (ACL);
`lode/language-family/karda/*` is **outside** ACL and is not edited here.

## What shipped

`src/karda/array_core.{ml,mli}` gained a **list-walk** bulk-sum residual
builder alongside the existing int-chain builder:

- `bulk_sum_list_walk_residual_program` / `compile_bulk_sum_list_walk_residual`
- `group_sum_list_walk_residual_program` /
  `compile_group_sum_list_walk_residual`
- `join_sum_list_walk_residual_program` /
  `compile_join_sum_list_walk_residual`
- `matrix_row_sum_list_walk_residual_program` /
  `compile_matrix_row_sum_list_walk_residual`

### How it works

The builder emits real Plutus **List Data** and walks it on-chain:

1. **Build** `List Data` via `PMkNilData` (empty list) + `PIData` (int→Data)
   + `PMkCons` (cons cell), right-to-left.
2. **Walk** with unrolled `PHeadList` (head) / `PTailList` (tail) /
   `PUnIData` (Data→int) / `PAdd` (accumulate).
3. **Compare** `PLte threshold sum` under `TIf` → halt unit / `TError`.

This is deliberately **stronger** than the int-chain
`bulk_sum_residual_program` (which chains integer constants with `PAdd`
only): the amounts here travel through Plutus list Data on-chain. The
int-chain builder is kept for compatibility; the list-walk builder is the
W6 bar.

Bound: N ≤ `max_bulk_residual_n` = 8 (same as int-chain). The walk is
unrolled — no recursive `letcont` (codegen forbids a free recursive
continuation).

## Verification (`make test-karda`, 60 tests green)

| Test | Expect |
|------|--------|
| `list-walk bulk sum accept` | sum ≥ thr → unit; CPS has PMkNilData/PIData/PMkCons/PHeadList/PTailList/PUnIData/PAdd/PLte; `uplc_text` matches `headList`/`mkCons`/`iData` |
| `list-walk bulk sum reject` | sum < thr → Failure under `Eval_reference` |
| `list-walk bulk sum empty` | empty list built via PMkNilData; walk runs 0 steps; 0 ≥ 1 false → Failure |
| `list-walk cost grows with N` | `uplc_text` length strictly grows N=1→2→3→4 (text-chars, **not** ledger units) |
| `group/join/matrix list-walk accept` | delegated list-walk builders → unit |

`Eval_reference` (BE-009) reduces `mkNilData`/`iData`/`mkCons`/`headList`/
`tailList`/`unIData` on constant lists, so the residual is observationally
evaluated to unit (accept) or Failure (reject).

## What is NOT done (honest residual, not goal-complete)

- **No unbounded UPLC fold.** The walk is unrolled to N ≤ 8; a recursive
  on-chain fold (`PChooseList` / recursive letcont) is still open. This is
  the same bound family as the int-chain residual.
- **No ledger-era Plutus cost model.** `pluc` is not ready; the "cost" test
  measures `uplc_text` character length, which is a proxy (more cons cells +
  more walk steps ⇒ more text). It is **not** on-chain CPU/memory units.
- **No full ArrayCore map/filter/group UPLC table kernels** (deferred to
  later waves). The group/join/matrix variants here delegate to the shared
  list-walk builder over a host-prepared amount list — they are not
  on-chain join/group fusion.

## Reference

Reimplemented under karda from the PasCard `Bound_coll.to_list_walk_sum_cps`
pattern (read-only reference in `cabol-pascard/src/pascard/bound_coll.ml`);
not imported across packages.
