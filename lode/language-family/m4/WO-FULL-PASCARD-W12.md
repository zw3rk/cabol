# WO PasCard W12 — close PASC-0/3/5/6 evidence bars (honest)

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Goal full bars (from GOAL-FOUR-LANGUAGES-COMPLETE §3.1)

- **PASC-0:** Menhir + quality errors + pretty + large corpus  
- **PASC-3:** C01 **and C06** compile+BE-009 accept/reject on **shared SC Data**  
- **PASC-5:** maps, blueprint, CLI, cost report path  
- **PASC-6:** negative/fuzz corpus + freeze candidate  

## Deliverable

### 1. C06 residual SC Data path (PASC-3)

Mirror C01 residual pattern for minting fixtures:

- Residual that projects redeemer from SC Data (minting ScriptInfo shape) and/or
  currency symbol field; accept on `c06` accept fixture, reject on
  `c06_mint_reject_redeemer_fixture` via `evaluate_validator_with_data`.
- Export `eval_c06_residual_sc_data` (name flexible) + tests.

### 2. PASC-5/6 freeze acceptance

- Ensure AUDIT-FREEZE lists residual C01/C06 tests + pluc cost unit.
- If corpus count tests exist, keep ≥ dossier bar; add one negative parse if thin.

### 3. Honesty for status

Report which of PASC-0/3/5/6 you believe meet **full** bar with test names.
Do **not** edit FOUR-COMPLETE-STATUS (coordinator owns). Commit `pascard(W12): …`.

## Non-goals

Goal complete flag; ISO Pascal.

## Verify

`make test-pascard`
