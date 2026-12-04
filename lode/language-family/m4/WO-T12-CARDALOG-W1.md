# WO T12 CardaLog W1 — L2 SC residual + L5 pluc costs

**Lane:** cardalog  
**ACL:** `src/cardalog` `test/cardalog`  
**Test:** `make test-cardalog`  
**Depends:** X2 preferred for L2 full claim.

## Goal IDs

**L2** SC / Tx-shaped residual relations · **L5** pluc cost suite

## Deliverable

### L5 (can land without X2)

1. `pluc_cost_of_residual` (or equivalent) for a residual sum/conservation
   program; parse `({cpu: N | mem: N})`.
2. Tests: when pluc on PATH, cpu>0 mem>0; skip only if pluc absent.
3. Document in AUDIT-FREEZE.

### L2 (full after X2; partial before)

1. Residual policy that uses SC Data fixture fields (list or redeemer) under
   `evaluate_validator_with_data` accept/reject.
2. If X2 missing: residual on best available SC blob + honest **partial**.

## Non-goals

Multi-stratum on-chain engine (Tier 3 / out of goal).

## Commit

`cardalog(T12-W1): pluc costs (L5) + SC residual path (L2)`

## Report

IDS_ADVANCED: L5, L2? · RESIDUALS: … · GLM_MODEL: …
