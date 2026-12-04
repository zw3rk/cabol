# WO PasCard W14 — surface when-bind residual + multi-path Data + fold

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Deliverable

### 1. PASC-1 surface when-bind residual lower

Wire `when Claim(amount)` (or parse already exists) so lower/smoke path uses residual Constr field project for amount (not host-only inject forever).

- Surface program string → residual CEK accept/reject on product Data
- Or: `eval_surface_claim_when` that parses case/when and compiles residual field path

### 2. PASC-2 multi-path on projected Data

Residual case on Constr tag + field: Claim→check amount, Refund→reject, using SC or product Data.

### 3. PASC-4

Bounded list fold residual already exists; add nullList termination residual or document fixed-N as full bar for dossier bounded collections.

### 4. Report which of PASC-1/2/4 meet full bar.

Commit `pascard(W14): …`.

## Verify

`make test-pascard`
