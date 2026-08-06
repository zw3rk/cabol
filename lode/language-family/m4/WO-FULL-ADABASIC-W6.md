# WO AdaBasic W6 — residual bounded FOR + product surface

**Lane:** adabasic  
**ACL:** `src/adabasic` `test/adabasic`  
**Test:** `make test-adabasic`  
**Goal:** `GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.2 — advance ABAS-3/4 toward full DoD (not seed bar)

## Context

- FOR / FOR EACH is **host-fold** only (`Basic_ir` range walk). Full DoD wants residual UPLC that is observational under BE-009.
- BE-009 already has list + int primops; PasCard `Bound_coll.to_list_walk_sum_cps` is the reference pattern (read-only from other packages — **reimplement** under `src/adabasic`, do not import pascard).

## Required deliverable

### 1. Residual bounded sum / FOR stand-in

Add under `src/adabasic` (e.g. `basic_ir.ml` or new `residual.ml` if cleaner):

- `compile_bounded_sum_residual ~amounts ~threshold` building CPS with  
  `PMkNilData` / `PIData` / `PMkCons` / `PHeadList` / `PTailList` / `PUnIData` / `PAdd` / `PLte`  
  (unrolled N ≤ 8, same style as PasCard list-walk — no free recursive letcont).
- Export via `adabasic.mli` / package surface used by tests.
- BE-009 `Eval_reference.evaluate_validator`:
  - accept when sum ≥ threshold  
  - reject Failure when sum < threshold  
- Assert UPLC text contains list builtins (`headList` or `nullList` or `mkCons`) not only host bool.

### 2. Surface or IR hook (minimal)

Either:

- Surface syntax path that compiles a bounded FOR/sum example into the residual builder, **or**
- Documented IR constructor + smoke that `Surface`/`Basic_ir` can call for the residual path.

Prefer a small surface fixture string if parse already allows; otherwise IR is acceptable if test names it honestly as residual-FOR stand-in.

### 3. Audit / tooling evidence

- Append a short section to `test/adabasic/AUDIT-PREVIEW.md` (or create if missing) noting residual FOR/sum evidence + test names.
- If CLI entry exists, ensure a `--help` or smoke path mentions residual/eval; do not build full LSP.

### 4. Honesty

- Do not mark ABAS-* `done` in global status.
- Commit: `adabasic(W6): residual bounded sum/FOR stand-in under BE-009`
- No Co-authored-by; ACL only.

## Non-goals

- Full Tx.Outputs FOR EACH over real ScriptContext lists (blocked until shared SC list decode is standard)
- Product LSP
- Goal complete flag

## Verify

```bash
make test-adabasic
```
