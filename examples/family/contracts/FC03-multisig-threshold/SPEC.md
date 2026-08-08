# FC03 — Multisig N-of-M
**Tier:** T2 | **Seed:** examples/aiken/multisig.cabol
## Policy
Accept iff at least THRESHOLD of authorized signers appear in txInfo.signatories.
## Scenarios
| id | expect |
|----|--------|
| accept_threshold_met | ≥N authorized present |
| reject_below | <N authorized present |
## FE residual map
Requires multi-member residual count fold — likely HIGH defect if not shipped; partial single-signer ports must not claim full policy.
