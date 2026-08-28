# WORK ORDER — PasCard / FC05+FC06 frozen-policy repair

**Lane:** pascard  
**Cwd/branch:** controller supplies a fresh isolated worktree and pinned base at dispatch; never touch the protected `cabol-pascard` WIP
**ACL:** `src/pascard/`, `test/pascard/`, `examples/pascard/`, `examples/family/contracts/FC05-vault-claim-cancel/pascard/`, `examples/family/contracts/FC06-htlc-hashlock/pascard/`  
**Test target:** `make test-pascard`, `make test-family-portfolio` (FC05/FC06 cells)

## Goal

Preserve and verify FC05, then implement FC06 in true PasCard v2/residual form:

**FC05:** One vault programme with redeemer **action dispatch** (claim vs cancel).
Claim: beneficiary signed ∧ validity lower ≥ deadline ∧ value paid ≥ minimum.
Cancel: custodian signed. Unknown action must reject at runtime. Separate
`claim.pascard` + `cancel.pascard` stems alone do not satisfy the declared
`vault-claim-cancel` implementation — unify or add dispatch layer per SPEC.

**FC06:** One source and one artifact. Redeemer `Constr 0 [preimage bytes]`
selects Claim; `Constr 1 []` selects Refund. Datum is
`Constr 0 [buyer bytes, seller bytes, hashlock bytes, deadline int]`. Claim
requires SHA-256(preimage) = datum hashlock and datum buyer signed. Refund
requires validity lower >= datum deadline and datum seller signed. Unknown tag,
wrong arity, malformed datum, wrong purpose, and malformed ScriptContext reject.
Each branch ignores fields used only by the other branch.

FC05 uses the corresponding frozen constructor ABI: `Constr 0 []` Claim and
`Constr 1 []` Cancel, with datum
`Constr 0 [beneficiary bytes, custodian bytes, deadline int, minimum int]`.

## Acceptance

1. Red tests first. The existing one-artifact FC05 route passes all 13 frozen
   FC05 semantic cases and six FC05 ABI cases from
   `test/family/frozen_semantic_cases.json` using the exact retained bytes.
2. One compiled FC06 artifact passes all 16 frozen FC06 semantic cases and six
   FC06 ABI cases. Separate stems cannot qualify.
3. Add anti-specialization tests using a second datum parameter set for each
   policy. Compile each source once across its cases.
4. Both sources compile/check/evaluate through the shipped PasCard route and
   controlled invalid source returns no artifact plus a located diagnostic.
5. Run focused exact-vector tests and the existing PasCard focused/public
   suites. Run `timeout 1200 nix develop -c make test-pascard`; compare any
   broad-gate failure with the pinned baseline and do not claim a new pass if
   the unchanged baseline is red. Report artifact digests and case totals.
6. Keep evidence temporary; do not overwrite tracked census evidence or run
   the synthetic L4 emitter. Preserve the protected WIP files byte-for-byte.
7. Make small, meaningful, trailer-free commits. Do not merge or push. Stop for
   GPT-5.6-sol xhigh review.

## Non-goals

- Cost optimization / UPLC size work
- Other policies or controller harness
- Filename/source recognizers, fixture selectors, expected-answer tables, or
  separate artifacts chosen by action/vector
