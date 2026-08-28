# WORK ORDER — PasCard / FC05+FC06 frozen-policy repair

**Lane:** pascard  
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-pascard`  
**Branch:** `family/pascard-dev`  
**ACL:** `src/pascard/`, `test/pascard/`, `examples/pascard/`, `examples/family/contracts/FC05-vault-claim-cancel/pascard/`, `examples/family/contracts/FC06-htlc-hashlock/pascard/`  
**Test target:** `make test-pascard`, `make test-family-portfolio` (FC05/FC06 cells)

## Goal

Implement frozen FC05 and FC06 semantics in true PasCard v2/residual form:

**FC05:** One vault programme with redeemer **action dispatch** (claim vs cancel).
Claim: beneficiary signed ∧ validity lower ≥ deadline ∧ value paid ≥ minimum.
Cancel: custodian signed. Unknown action must reject at runtime. Separate
`claim.pascard` + `cancel.pascard` stems alone do not satisfy the declared
`vault-claim-cancel` implementation — unify or add dispatch layer per SPEC.

**FC06:** Claim AND refund paths with action dispatch. Claim: SHA-256(preimage)
matches datum hashlock ∧ buyer signed. Refund: validity after deadline ∧ seller
signed. Invalid/malformed action rejects.

## Acceptance

1. FC05/FC06 family sources compile through public `pascard compile` / check.
2. Portfolio + census vectors for FC05/FC06 pass for PasCard.
3. Unknown-action and malformed-redeemer negatives execute (not oracle-only).
4. Update SPEC/STATUS only if topology wording changes.
5. No attribution trailers on commits.

## Non-goals

- Cost optimization / UPLC size work
- Other policies or controller harness
