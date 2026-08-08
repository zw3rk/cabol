# FC01 — Vesting (sig + time)
**Tier:** T1 | **Purpose:** SPENDING | **Seed:** examples/aiken/vesting.cabol
## Policy
Accept iff beneficiary signed AND validity lower bound ≥ deadline.
## Scenarios
| id | signers | validity_lower | deadline | expect |
|----|---------|----------------|----------|--------|
| accept_happy | [ben] | 2000 | 1000 | accept |
| reject_bad_sig | [other] | 2000 | 1000 | reject |
| reject_early | [ben] | 500 | 1000 | reject |
## FE residual map
signer → Residual_sc_pred.compile_signer_member; time → compile_validity_lower_ok; multi-leg → compile_residual_sc_legs / vault claim style.
