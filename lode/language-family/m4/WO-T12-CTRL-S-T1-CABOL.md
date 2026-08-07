# WO T12 Controller — S-T1-CABOL (X1) residual SC C01 for product CABOL

**Owner:** controller  
**ACL:** `test/family` `src/` only if shared residual helpers needed (prefer test + existing backend)  
**Test:** `bash lode/language-family/m4/scripts/c01-agreement.sh` + family OUnit

## Goal ID

**X1** — Product CABOL C01 residual SC Data CEK (not host-IF only forever).

## Context

`test_c01_agreement` still notes product CABOL bodies as host-IF teaching path.
Tier-1 requires field-dependent residual (or equivalent) on shared SC Data.

## Deliverable

1. Add residual or family path that evaluates CABOL-side C01 against
   `Sc_fixture` Data via `evaluate_validator_with_data` with accept + reject
   (redeemer and/or deadline axis).
2. Prefer reusing existing residual builders / minimal CPS program stamped
   language_id=cabol if full CABOL surface residual SC is too large for one WO.
3. Update `c01-agreement.sh` summary: residual SC path for CABOL named; host-IF
   marked optional teaching residual only if still present.
4. Tests in `test/family/test_c01_agreement.ml` (or successor).

## Non-goals

Full multi-asset TxInfo; FE package edits.

## Commit

`test(family): CABOL residual SC C01 path for Tier-12 X1`
