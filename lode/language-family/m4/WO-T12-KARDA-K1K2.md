# WO T12 Karda — K1 recursive table + K2 multi-column row

**Lane:** karda  
**ACL:** `src/karda` `test/karda`  
**Test:** `make test-karda`  
**Depends:** X6 for K1 recursive bulk

## Goal IDs

**K1** recursive table kernels · **K2** multi-column row residual

## Deliverable

### K2 (can land first)

1. Table rows as Constr with ≥2 fields (e.g. key bytes + lovelace I).
2. Residual project + fold accept/reject on multi-field rows.
3. Tests call shipped APIs.

### K1

1. Residual or CEK bulk over table-shaped Data beyond unrolled N≤8,
   using X6 recursive walker (or FE-local Z-combinator residual).
2. Optional pluc cost measurement when pluc present.
3. N≥9 rows accept/reject observational tests.

## Non-goals

Full SQL engine; unbounded joins.

## Commit

`karda(T12): K2 multi-column rows + K1 recursive table bulk`

## Report

IDS_ADVANCED: K1,K2 · GLM_MODEL: …
