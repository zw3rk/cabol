# FC07 — Gift (simple claim)
**Tier:** T1 | **Seed:** examples/opshin/gift.cabol
## Policy
Accept iff beneficiary signed.
## Scenarios
| id | signers | expect |
|----|---------|--------|
| accept_happy | [ben] | accept |
| reject_bad_sig | [other] | reject |
## FE residual map
require-tx-signed-by / HAS_SIGNER / tx_signed_by / ASSERT IN SIGNERS.
