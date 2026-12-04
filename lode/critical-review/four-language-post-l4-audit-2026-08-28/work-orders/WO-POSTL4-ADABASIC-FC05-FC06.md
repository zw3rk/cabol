# WORK ORDER — AdaBasic / FC05+FC06 frozen-policy repair

**Lane:** adabasic  
**Cwd/branch:** controller supplies a fresh isolated worktree and pinned base at dispatch
**ACL:** `src/adabasic/`, `test/adabasic/`, `examples/adabasic/`, `examples/family/contracts/FC05-vault-claim-cancel/adabasic/`, `examples/family/contracts/FC06-htlc-hashlock/adabasic/`  
**Test target:** `make test-adabasic`, FC05/FC06 portfolio cells

## Goal

Same frozen FC05/FC06 law as the dossier. Use the canonical CONTRACT surface
only — no legacy PROGRAM. Preserve surface-retirement routing.

FC05 needs one checked-in source and one retained artifact. The redeemer is
`Constr 0 []` for Claim and `Constr 1 []` for Cancel. Read the datum as
`Constr 0 [beneficiary bytes, custodian bytes, deadline int, minimum int]`.
Claim requires the datum beneficiary signer, validity lower bound at or after
the datum deadline, and total lovelace paid to that beneficiary at least the
datum minimum. Cancel requires only the datum custodian signer. Unknown tags,
wrong arity, malformed datum, and non-Spending purpose reject.

FC06 also needs one checked-in source and one retained artifact. The redeemer
is `Constr 0 [preimage bytes]` for Claim and `Constr 1 []` for Refund. Read the
datum as `Constr 0 [seller bytes, buyer bytes, hashlock bytes, deadline int]`.
Claim requires `sha2_256(preimage) = hashlock` and the datum buyer signer.
Refund requires validity lower bound strictly after the datum deadline and the
datum seller signer. Branch-unrelated datum and transaction fields must not
affect the verdict. Unknown tags, wrong arity, malformed datum, and
non-Spending purpose reject.

The current separate AdaBasic validators are support stems, not qualification.
Add a normal public combined FC05 source and rewrite/add a normal public
combined FC06 source. Do not implement dispatch in the CLI selector.

## Acceptance

1. Red tests first. One compiled FC05 artifact passes all 13 frozen FC05
   semantic cases and all six FC05 ABI cases from
   `test/family/frozen_semantic_cases.json`.
2. One compiled FC06 artifact passes all 16 frozen FC06 semantic cases and all
   six FC06 ABI cases from that file. Reuse the exact retained input bytes.
3. Add anti-specialization tests: the same FC05 artifact obeys a second datum
   parameter set; the same FC06 artifact obeys a second buyer/seller/hash/deadline
   datum. A per-vector recompile cannot qualify.
4. Both sources compile/check/evaluate through the shipped AdaBasic route and
   return located, structured diagnostics for controlled malformed source.
5. `timeout 1200 nix develop -c make test-adabasic` and the focused exact-vector
   tests pass. Report artifact digests and case totals. Keep evidence temporary;
   do not overwrite tracked census evidence or run the synthetic L4 emitter.
6. Make small, meaningful, trailer-free commits. Do not merge or push. Stop for
   GPT-5.6-sol xhigh review.

## Non-goals

- Resurrecting PROGRAM surface
- Controller harness edits
- Filename/source recognizers, fixture selectors, expected-answer tables, or
  separate artifacts chosen by action/vector
