# WO Karda W6 — ArrayCore bulk via list builtins (NR-BULK-UPLC)

**Lane:** karda  
**ACL:** `src/karda` `test/karda`  
**Test:** `make test-karda`  
**Goal:** `GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.4 — KARD-2 library exit **revoked** as full DoD; advance real bulk residual

## Context

- Current `bulk_sum_residual_program` chains **integer constants** with `PAdd` only — not List Data walk.
- Full DoD needs on-chain bulk (list fold / ArrayCore emission) **or** measured residual with real list builtins + honest cost note.
- PasCard already has `Bound_coll.to_list_walk_sum_cps` (read for pattern only; reimplement under karda).

## Required deliverable

### 1. `bulk_sum_list_walk_residual` (name flexible)

In `src/karda/array_core.ml` (+ mli):

- Given `amounts: int list` (N ≤ 8) and `threshold`, emit CPS that:
  1. Builds `List Data` via `PMkNilData` + `PIData` + `PMkCons`
  2. Walks with `PHeadList` / `PTailList` / `PUnIData` / `PAdd` (unrolled)
  3. `PLte threshold sum` → unit / `TError`
- Compile via existing `Compile.compile_from_cps` + `No_fields`.
- Keep old int-chain residual for compatibility; new API is the W6 bar.

### 2. Wire group/join/matrix optional

If cheap: one group-pool path can call the list-walk residual instead of int-chain. Not required if timeboxed — list-walk bulk sum is enough for this WO.

### 3. Tests

| Test | Expect |
|------|--------|
| accept | sum ≥ thr → unit; UPLC text matches `headList` or `mkCons` or `iData` |
| reject | sum < thr → Failure |
| cost | `uplc_text` length grows with N (document text-chars ≠ ledger) |

Update `test/karda/AUDIT-PREVIEW.md` or `KARD-2-LIBRARY-EXIT.md` only if those files live under ACL — **else** only `test/karda/**`.  
Note: `lode/language-family/karda/*` is **outside** ACL — do not edit; put residual notes in `test/karda/`.

### 4. Escalation path (if blocked)

If list builtins fail in CEK for this path after honest debug: leave FAIL report with log excerpt; do **not** re-narrow to library-only as success.

### 5. Honesty

- Commit: `karda(W6): list-walk bulk sum residual (NR-BULK-UPLC rung)`
- No Co-authored-by; ACL only; no goal-complete.

## Non-goals

- Full ArrayCore map/filter/group UPLC table kernels (next waves)
- Ledger-era plutus cost model without pluc
- Silent library-exit “done”

## Verify

```bash
make test-karda
```
