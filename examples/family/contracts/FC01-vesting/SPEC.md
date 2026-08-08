# FC01 — Vesting (signature + time)

**Tier:** T1 | **Purpose:** SPENDING | **Seed:** `examples/aiken/vesting.cabol`

## Policy

The claim path accepts iff the beneficiary signed and the validity lower bound
is at least the deadline. The refund path accepts iff the custodian signed.

## Scenarios

| id | program | signers | validity_lower | deadline | expect |
|----|---------|---------|----------------|----------|--------|
| accept_claim | claim | [ben] | 2000 | 1000 | accept |
| reject_claim_bad_sig | claim | [other] | 2000 | 1000 | reject |
| reject_claim_early | claim | [ben] | 500 | 1000 | reject |
| accept_refund | refund | [cust] | 0 | — | accept |
| reject_refund_bad_sig | refund | [ben] | 0 | — | reject |

## FE residual map

All four FEs have real residual smart-contract programs for both paths:

| FE | Claim | Refund |
|----|-------|--------|
| PasCard | signer + lower-bound checks | custodian signer |
| AdaBasic | signer + lower-bound checks | custodian signer |
| CardaLog | signer + lower-bound checks | custodian signer |
| Karda | signer + lower-bound checks | custodian signer |

These are **two separate residual programs per FE**, not one UPLC program with
redeemer-tag dispatch. The family harness provides positive and negative
observational checks for the claim/refund programs across all four FEs.
