# LIMITATIONS — CU-125-hydra-on-chain-scripts

Each bullet is a source check the artifact does not carry, or carries only in part. The probes named here are files under the lane scratch directory probes/.

## adabasic

The spending purpose, Claim as constructor 0 with no fields, and Recover as constructor 1 with one integer are declared. Both arms reject, and so does any other redeemer. The accept set is empty, which is stronger than the source: a deposit that the source would release is rejected here.

- The datum (deposit.ak:19-23) is not read. An in-file DIM has no checked lowering (probe abas-constr-deadline.abas, adabasic check, ABAS-E2279: the sanctioned datum form is a USES module). DepositDatumV1 is not an installed module (probe abas-missing-module.abas, ABAS-E2285).
- before_deadline (deposit.ak:170-175) is not applied. Ctx.ValidityEnd <= field checks against an imported module field (probe abas-validity-end.abas, check exit 0 on VestingDatumV1.deadline) and there is no deposit deadline field to compare.
- after_deadline (deposit.ak:177-182) is not applied, for the same missing field. Ctx.ValidityStart > field checks on that same imported vesting field (probe abas-validity-start.abas, parse exit 0) and is not used.
- expect_increment_redeemer (deposit.ak:85-114), including the HydraHeadV2 quantity, the spend-redeemer lookup, constructor tag 0, and the claimed output reference, is not applied. FOR EACH over TRANSACTION OUTPUTS parses. A body other than the lovelace sum is refused (probe abas-missing-loop.abas, adabasic check, ABAS-A4G-UNSUPPORTED-BODY: live output loop body shape changed during checking). The body that checks (probe abas-sum-loop.abas, check exit 0) is IF OUTPUT_PAID_TO THEN SUM Output.Lovelace INTO an accumulator ELSE REQUIRE TRUE. That sums lovelace paid to a key. It does not find an input by policy and token name, and it does not read another input's redeemer.
- The Increment wrapper's single-field expect (deposit.ak:135) and the inner field prefix (deposit.ak:136) are not applied.
- only_own_deposit_spent (deposit.ak:160-168) is not applied. No payment-credential count is spelled.
- recover_outputs (deposit.ak:184-222) is not applied. Recover's integer is bound and then the arm rejects, so n is not a list.take count. SORT is not a statement (probe abas-missing-sort.abas, parse and check, ABAS-E2101 malformed assignment). SHA2_256_EQ compares two ByteString bindings and checks (probe abas-sha-bytes.abas, check exit 0). It does not hash serialised outputs or commit bytes. A call whose preimage is not ByteString is refused (probe abas-missing-sha.abas, ABAS-E2250 SHA2_256_EQ preimage must be ByteString). SERIALISE_DATA is not a function (probe abas-missing-serialise.abas, adabasic check, ABAS-E2226 unknown function "SERIALISE_DATA").
- D01 through D10 are not emitted. The arm texts are this translation's reject reasons.
- A missing datum (deposit.ak:65) is not a separate test, because no datum module is in scope. A spend still reaches the reject.

## cardalog

The head matches a spending script and a present datum, which rejects a non-spend purpose and a missing datum. Claim (tag 0) and Recover (tag 1) each call a relation that has no clause, so neither leg has a solution. The accept set is empty, which is stronger than the source.

- before_deadline is not applied. tx_validity_end/2 and an integer comparison do check (probe clog-end-le.clog, check exit 0), and they are not used, because the deadline is not a readable field.
- after_deadline is not applied. tx_validity_strict_after/1 checks (probe clog-strict-after.clog, check exit 0) and is not used, for the same reason.
- The datum constructor cannot be declared in a program module (probe clog-ctor-le.clog, CLOG-LC2-E-PARSE: unknown directive `:- constructor`). head_id, deadline, and commits are therefore not named.
- expect_increment_redeemer is the declared relation claim_increment/1, which has no clause. There is no input-value scan by policy and token name, no redeemer-map lookup, and no constructor-field read of another input's redeemer.
- The single-field Increment wrapper and the claimed output reference are inside that missing relation.
- only_own_deposit_spent is not applied. own_script_hash/1 checks (probe clog-own-hash.clog, check exit 0) and is not used, because a hash with no credential walk does not state the source count.
- recover_outputs/1 is declared and has no clause. sha256/2 is not a known relation (probe clog-missing-sha.clog, CLOG-E3008). A list-sort goal does not parse (probe clog-missing-sort.clog, invalid term `[`). Recover's integer is not read, so n is not a take count.
- The trace codes are not emitted. Failure is an absent solution.

## karda

The redeemer must be constructor tag 0 or tag 1. The policy then returns 0b, so no transaction is accepted. That is stronger than the source. anyValidator does not narrow the script purpose; non-spend purposes are rejected by the same 0b result rather than by a purpose test.

- A deposit datum module is not installed (probe karda-missing-datum-module.karda, KARD-E2810). The deadline, head_id, and commits are not fields of this artifact. VestingDatumV1 checks as a spending datum (probe karda-vesting-zero.karda) and is the wrong shape, so it is not imported.
- before_deadline and after_deadline are not applied. tx[`validity;`to] and tx[`validity;`from] check against integer literals (probe karda-validity-to.karda, check exit 0). A literal is not the datum deadline.
- The two redeemer policies are not selected apart. if is not a function (probe karda-missing-if.karda, KARD-E2905 unknown function `if`). The tag disjunction checks (probe karda-or-tags.karda) and does not choose a fence.
- Script-purpose tag 1 cannot be read off scriptInfo (probe karda-constr-tag.karda, KARD-E2905: the script info is a checked value, not data).
- expect_increment_redeemer is not applied. TxInfo has no inputs view (probe karda-missing-inputs.karda, KARD-E2902, the declared views are signatories, validity.from, validity.to, and the mint views).
- only_own_deposit_spent is not applied, for the same missing inputs view.
- recover_outputs is not applied. sha256 and sort are not functions (probes karda-missing-sha.karda and karda-missing-sort.karda, KARD-E2905). bytes[...] is not a function (probe karda-missing-bytes.karda, KARD-E2905 unknown function `bytes`).
- Recover's integer payload is not read. count and first read a data list, and there is no field index past the first element that this artifact can name on an untyped redeemer without a branch.
- The trace codes are not emitted.

## cabol

Claim carries the spending boundary, the required three-field datum, the nullary Claim constructor, the inclusive upper fence, the first input whose (head_id, HydraHeadV2) quantity is 1, that input's spend redeemer, constructor tag 0, and equality of the inner field 2 with the spent output reference. Recover carries the strict lower fence, the single script-credential input count, and the presence of the spent output reference, and then rejects. The accept set is neither the source's nor a subset of it: a Claim whose Increment wrapper has extra fields can be accepted here and is rejected by the source expect, and a Recover whose hash would match is rejected here.

- The Increment wrapper's exact one-field expect (deposit.ak:135) is not checked. data-constr-field-count and data-constr-fields are unknown CALLs (probes cabol-missing-field-count.cabol and cabol-missing-constr-fields.cabol; cabol compile reports `Unknown function: data-constr-field-count` and `Unknown function: data-constr-fields`). A wrapper with further fields still reaches the inner read.
- Recover's n (deposit.ak:72, 189) is bound and never used as a take count.
- recover_outputs (deposit.ak:184-222) is not computed. The arm rejects with "SORTED COMMIT HASH IS NOT EXPRESSIBLE" after the fences above, including when the source hash would match. SORT is not a statement (probe cabol-missing-sort.cabol, CABOL-SYNTAX-ERROR at SORT). CONS-LIST parses and is not a mapped builtin (probe cabol-missing-cons-list.cabol, cabol compile: `[BE-CODEGEN] Builtin CONS-LIST not yet mapped`), so a sorted commit list cannot be built. nth-output-data is an unknown CALL (probe cabol-missing-nth-output-data.cabol). Output serialisation, byte append, and SHA-256 do lower, and they are not used as a substitute for the sorted hash.
- D01 and D02 are one upper fence, not two reason codes. D03 and D04 are one lower fence. A failed VALIDATE carries no reason literal.
- D06, D07, D08, D09, and D10 are reason literals on REJECT, not Aiken traces. The source's traceIfFalse returns false after tracing (deposit.ak:224-231). Both outcomes reject the spend.
- The payment-credential count is count-tx-inputs-at-script of this validator's script hash. That is the script payment credential, which is the comparison the source describes (deposit.ak:156-159), and it is not a comparison of the whole address.

## pascard

The program is a spending validator with Claim and Recover arms. Each arm requires a signature by the 28-byte zero payment key and then accepts. No transaction carries that key, and this surface has no reject statement, so the accept set is empty. That is stronger than the source. The zero key is not a signer in deposit.ak.

- The datum is not declared. A record field must be PaymentKeyHash, Integer, PosixTime, or Lovelace (probe pascard-bytes-record.pascard, PASC-P5-E005). List is not a type name (probe pascard-list-field.pascard, PASC-P5-E010). A record that omitted commits would pin the wrong field count for the three-field datum, so no deadline field is declared.
- before_deadline is not applied. EndsAtOrBefore(Datum.deadline) parses when a PosixTime field exists (probe pascard-fence-accept.pascard, parse exit 0) and is not used, because this artifact has no honest deadline field.
- after_deadline is not applied, for the same reason. StartsAfter is the strict lower fence in that same probe and is not used.
- expect_increment_redeemer is not applied. There is no loop (probe pascard-missing-loop.pascard, PASC-P5-E012 wrong canonical v2 statement shape) and no input or redeemer walk.
- only_own_deposit_spent is not applied.
- recover_outputs is not applied. Context.Tx.Sha256(Datum.deadline) is not a requirement (probe pascard-sha-datum.pascard, PASC-P5-E010 unknown canonical Context requirement). Recover's integer is not read: a field read is only a predicate operand, and using it as a time bound would state a check the source does not make.
- An arm with requires and no accept is the wrong shape (probe pascard-upper-nofail.pascard, PASC-P5-E019). The zero-key signature is the fail-closed device that keeps the required accept from releasing a deposit.
- The trace codes are not emitted.
