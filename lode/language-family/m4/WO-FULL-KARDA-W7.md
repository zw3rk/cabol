# WO Karda W7 — residual filter-then-sum (map/filter rung)

**Lane:** karda  
**ACL:** `src/karda` `test/karda`  
**Test:** `make test-karda`

## Context

W6: list-walk bulk **sum**. Full ArrayCore still needs map/filter/group UPLC.

## Deliverable

### 1. Residual filter-then-sum (or map-then-sum)

Implement e.g. `bulk_filter_sum_list_walk_residual`:

- Input: list of ints + `min_keep` + `threshold`
- Residual builds List Data, walks each element: if `x >= min_keep` add to acc else skip (unrolled N≤8)
- Then `PLte threshold acc` → unit / error
- This is the **filter bulk** rung (not host List.filter then int-chain)

### 2. Tests

- accept: amounts `[1;5;3;8]`, min_keep=5, thr=10 → sum of kept 5+8=13 ≥ 10 → unit
- reject: thr=20 → Failure
- UPLC contains list builtins + compare
- cost grows with N (text length OK)

### 3. Honesty

- Notes only under `test/karda/`
- Commit `karda(W7): residual filter-then-sum list walk`
- No library-exit re-narrow; no goal-complete; no Co-authored-by

## Non-goals

Full group_by table UPLC; ledger pluc costs.

## Verify

`make test-karda`
