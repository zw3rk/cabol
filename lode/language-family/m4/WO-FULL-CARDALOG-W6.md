# WO CardaLog W6 — residual relational decision beyond host-only seed

**Lane:** cardalog  
**ACL:** `src/cardalog` `test/cardalog`  
**Test:** `make test-cardalog`  
**Goal:** `GOAL-FOUR-LANGUAGES-COMPLETE.md` §3.3 — advance CLOG-2/3 toward residual UPLC (not host RelCore seed alone)

## Context

- CLOG seed bar: host RelCore + `compile_decision` after host boolean — **not** full dossier.
- Aggregates/bags exist on host; residual still often scalar decision only.

## Required deliverable

### 1. Residual sum threshold from bag/relation amounts

Implement (under `src/cardalog`):

- From a finite bag/relation of integer amounts (existing CLOG-3 fixtures), build **residual CPS** that:
  - constructs List Data of IData ints (`PMkNilData`/`PIData`/`PMkCons`),
  - folds with Head/Tail/UnIData/Add (unrolled N ≤ 8),
  - `PLte threshold sum` → unit / error.
- Reimplement list-walk pattern locally (do **not** depend on `cabol.pascard`).
- `compile_*` + BE-009 accept + reject tests on shipped APIs.

### 2. Host still allowed for planning; residual must decide

Host may extract amount list from fact base. The **accept/reject outcome** must come from residual Eval_reference on compiled UPLC, not from host `if host_sum >= thr then compile_decision true`.

Anti-theater: UPLC must contain list/int builtins; tests check Failure vs unit on two thresholds or two bags.

### 3. Audit note

Update `test/cardalog/AUDIT-PREVIEW.md` with residual bag-sum evidence + open gaps (no multi-stratum on-chain engine yet — honest).

### 4. Honesty

- Commit: `cardalog(W6): residual bag/relation sum under BE-009`
- No Co-authored-by; ACL only; no goal-complete.

## Non-goals

- Full Prolog surface language / unbounded search  
- Multi-stratum UPLC engine  
- Cross-FE dune deps  

## Verify

```bash
make test-cardalog
```
