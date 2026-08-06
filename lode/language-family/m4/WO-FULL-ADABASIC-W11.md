# WO AdaBasic W11 — residual C01 product path + audit freeze file

**Lane:** adabasic · ACL: `src/adabasic` `test/adabasic` · `make test-adabasic`

## Deliverable

1. `eval_c01_residual_sc` (or surface path) that runs residual lovelace (and if feasible redeemer via residual) with `evaluate_validator_with_data` on Sc_fixture — accept + reject lovelace fixtures.

2. `test/adabasic/AUDIT-FREEZE.md` freeze-candidate listing residual tests + open gaps (Tx.Outputs FOR EACH, full BASIC, ledger costs).

3. Optional: pluc costs on residual UPLC if easy (same parse as PasCard pattern; reimplement under adabasic).

Commit `adabasic(W11): …`. No goal-complete.

## Verify

`make test-adabasic`
