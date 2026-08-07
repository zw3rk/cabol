# WO T12 AdaBasic W1 — A1 real Tx.Outputs residual (or honest partial)

**Lane:** adabasic  
**ACL:** `src/adabasic` `test/adabasic`  
**Test:** `make test-adabasic`  
**Depends:** X2 for full A1 claim.

## Goal ID

**A1** — Real Tx.Outputs FOR EACH residual from SC Data.

## Deliverable

### If X2 merged

1. Surface or IR: FOR EACH / residual walk over outputs derived from
   `Sc_fixture` ScriptContext Data (not only `DIM outs AS TX_OUTPUTS = [1,5]`).
2. `evaluate_validator_with_data` accept + reject on fixtures that differ on
   output lovelace list.
3. AUDIT-FREEZE note: stand-in path deprecated as sole A1 evidence.

### If X2 not available

1. Scaffold residual path against current fixture best-effort.
2. Mark **A1 partial** in report; do not claim full A1.

## Non-goals

Full BASIC product surface; LSP.

## Commit

`adabasic(T12-W1): Tx.Outputs residual from SC Data (A1)`  
or `adabasic(T12-W1): partial A1 scaffold pending X2`

## Report

IDS_ADVANCED: A1 · RESIDUALS: … · GLM_MODEL: …
