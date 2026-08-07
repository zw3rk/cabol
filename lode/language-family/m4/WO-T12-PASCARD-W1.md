# WO T12 PasCard W1 — consume X2 SC outputs residual (parity)

**Lane:** pascard  
**ACL:** `src/pascard` `test/pascard` `examples/pascard`  
**Test:** `make test-pascard`  
**Depends:** X2 substrate preferred; if X2 not merged, use best available fixture
path and mark status **partial** (do not claim A1-equivalent done).

## Goal IDs

Assist **X2** consumption; deepen SC residual parity (outputs/list axis).

## Deliverable

1. Residual (or surface path) that projects **outputs/list lovelace** from SC
   Data using documented Sc_fixture path (post-X2).
2. BE-009 `evaluate_validator_with_data`: accept + reject on two fixtures that
   differ only on that list content.
3. Keep C01/C06 residual SC tests green.
4. Export public API in `pascard.mli`; tests call shipped APIs only.

## Non-goals

Unbounded fold (P1/X6); goal-complete; controller package edits.

## Commit

`pascard(T12-W1): residual SC outputs/list axis under BE-009`

## Report

IDS_ADVANCED: … · RESIDUALS: … · GLM_MODEL: …
