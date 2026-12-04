# FC02 — Hello owner
**Tier:** T1 | **Seed:** examples/aiken/hello_world.cabol
## Policy
Accept iff redeemer message is "Hello, World!" AND owner signed.
## Scenarios
| id | expect |
|----|--------|
| accept_happy | message ok + owner signed |
| reject_bad_msg | wrong message |
| reject_bad_sig | owner not signed |
## FE residual map
Message eq may be residual PEq on bytes or fixture; signer residual. Partial ports OK with DEFECT if message residual missing.
