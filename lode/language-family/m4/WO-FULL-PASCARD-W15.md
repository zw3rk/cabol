# WO PasCard W15 — REAL surface AST → residual for PASC-1/2 (close bars)

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Problem

W14 `eval_surface_claim_when` is a **stand-in** (ignores surface_source; reuses hand-built residual). Full PASC-1/2 need real parse → residual lower.

## Deliverable

### 1. PASC-1 real surface when-bind residual

- Parse surface program containing `case`/`when Claim(amount)` (Menhir or RD).
- Lower to residual CEK that projects Constr field 0 as amount and checks vs max.
- API: `eval_parsed_claim_when ~source:string ~claim_data` OR compile from `Ast.program` that has when-bind.
- Test: real source string → parse → residual → accept (amount 50) / reject (amount 200) via `evaluate_validator_with_data` on product Data.
- Anti-theater: if surface_source changes max, residual changes.

### 2. PASC-2 real multipath surface residual

- Parse `case tag when Claim(amount) ... when Refund ... end-case` (or existing surface).
- Residual: tag dispatch + Claim amount check + Refund → error.
- Three Data blobs: Claim ok, Claim over max, Refund → opposite outcomes.

### 3. Report

If both work, state **PASC-1 and PASC-2 meet full GOAL §3.1 bars** with test names.
Commit `pascard(W15): …`. No goal-complete.

## Verify

`make test-pascard`
