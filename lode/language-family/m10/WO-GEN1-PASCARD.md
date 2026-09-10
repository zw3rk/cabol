# WO GEN-1 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

1. Stop keying case-arm legality on constructor spellings `claim` /
   `cancel` / `refund` (`surface_resolve.ml` `branch_shape`).
   An arm is legal iff it is a list of supported requires
   (`SignedBy`, validity, paid, sha256, `StartsAfter`) ending in `accept`.
2. Two-arm (or N-arm) `case Context.Redeemer of` must dispatch on
   **constructor tags from the user’s action type**, not on the English
   labels. Keep existing vault/HTLC fragments when the *bodies* still
   match those shapes; otherwise compose teaching/enrolled legs per arm.
3. `type Action = (Go, Stop)` with two `SignedBy`+`accept` arms must
   compile through `Pascard.compile_source` / `pascard compile`.
4. `examples/pascard` vault / `canonical_recovery_vault.pascard` and
   family FC05/FC06 ports must stay green (they are examples).

## Tests

- − `type Action = (Go, Stop)` must not be `PASC-P5-E019` “wrong
  statement shape for claim/cancel”.
- + those two signer arms produce artifacts; eval accepts the matching
  Constr tag and rejects the other.
- + `vault.pascard` / existing family FC05 dispatch still compiles.
- − a third unsupported statement in an arm still fail-closes (not a
  vault residual).

`make test-pascard` focused executables must pass. Commit.
