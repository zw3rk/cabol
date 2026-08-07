# WO T12 PasCard — P1 residual fold via X6

**Lane:** pascard  
**ACL:** `src/pascard` `test/pascard` `examples/pascard`  
**Test:** `make test-pascard`  
**Depends:** X6 (`Residual_list_rec` in `src/backend`)

## Goal ID

**P1** — PasCard list fold using X6 recursive residual (not N≤8 only)

## Deliverable

1. Public API wrapping or adapting X6 recursive sum residual for PasCard
   (language_id=pascard stamp OK).
2. Observational tests: N≥9 (or N=12) list accept + reject via
   `evaluate_validator` / BE-009 — must not be limited to max_n=8 only.
3. Keep existing N≤8 unrolled residual green as teaching path if present.
4. Document in mli: recursive path uses Z-combinator residual / X6.

## Non-goals

Full surface FOR EACH recursion from arbitrary AST.

## Commit

`pascard(T12): P1 recursive list fold via X6 residual`

## Report

IDS_ADVANCED: P1 · GLM_MODEL: …
