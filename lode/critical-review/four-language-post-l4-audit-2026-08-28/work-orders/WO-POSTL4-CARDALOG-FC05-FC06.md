# WORK ORDER — CardaLog / FC05+FC06 frozen-policy repair

**Lane:** cardalog  
**Cwd/branch:** controller supplies a fresh isolated worktree and pinned base at dispatch
**ACL:** `src/cardalog/`, `test/cardalog/`, `examples/cardalog/`, `examples/family/contracts/FC05-vault-claim-cancel/cardalog/`, `examples/family/contracts/FC06-htlc-hashlock/cardalog/`  
**Test target:** `make test-cardalog`, FC05/FC06 portfolio cells

## Goal

Preserve and verify the existing FC05 combined Horn dispatch. Replace the split
FC06 qualification with one true CardaLog Horn/residual program and one
retained artifact through the public `cardalog compile` route.

FC05 redeemer ABI: `Constr 0 []` Claim, `Constr 1 []` Cancel. Datum:
`Constr 0 [beneficiary bytes, custodian bytes, deadline int, minimum int]`.
Claim reads all four datum parameters and requires beneficiary signed,
validity lower >= deadline, and summed lovelace paid to beneficiary >= minimum.
Cancel requires only custodian signed.

FC06 redeemer ABI: `Constr 0 [preimage bytes]` Claim, `Constr 1 []` Refund.
Datum: `Constr 0 [buyer bytes, seller bytes, hashlock bytes, deadline int]`.
Claim requires `sha2_256(preimage) = hashlock` and buyer signed. Refund requires
validity lower >= deadline and seller signed. Unknown tags, wrong arities,
malformed datum, wrong purpose, and malformed ScriptContext reject. Each branch
must ignore fields that belong only to the other branch.

## Acceptance

1. Red tests first. The existing one-artifact FC05 route passes all 13 frozen
   FC05 semantic cases and six FC05 ABI cases from
   `test/family/frozen_semantic_cases.json` using the exact retained bytes.
2. One compiled FC06 artifact passes all 16 frozen FC06 semantic cases and six
   FC06 ABI cases. Separate claim/refund stems are support material only.
3. Add anti-specialization tests using a second datum parameter set for each
   policy. Compile each source once across its cases.
4. Controlled invalid source returns no artifact plus a native, located,
   structured diagnostic. Do not add a wrapper that invents a `1:1` result.
5. `timeout 1200 nix develop -c make test-cardalog` and focused exact-vector
   tests pass. Report artifact digests and case totals. Keep evidence temporary;
   do not overwrite tracked census evidence or run the synthetic L4 emitter.
6. Make small, meaningful, trailer-free commits. Do not merge or push. Stop for
   GPT-5.6-sol xhigh review.

## Non-goals

- Cost optimization
- Filename/source recognizers, fixture selectors, expected-answer tables, or
  separate artifacts chosen by action/vector
