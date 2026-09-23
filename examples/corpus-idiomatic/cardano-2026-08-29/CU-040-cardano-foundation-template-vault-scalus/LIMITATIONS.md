# LIMITATIONS — CU-040-cardano-foundation-template-vault-scalus

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- All four arms fail closed (REJECT): every arm's core legs (continuing-output inspection, output-datum decode, lovelace conservation, enum Status comparisons) are inexpressible under ABA-20, and partial acceptance would authorize unverified vault transitions.
- Net acceptance relation: the artifact accepts no spends — strictly stronger than the source, which accepts its four action shapes.
- Expressible legs (Owner/RecoveryKey IN Ctx.Signers; Finalize deadline Ctx.ValidityStart > FinalizationDeadline) are documented in owe-comments, not spelled — a spelled REQUIRE could not lead to ACCEPT and would not change the net relation (CU-022 Reveal-arm precedent).
- InitiateWithdrawal's requestTime requires the validity-range upper bound (:136); only the lower-bound validity start is exposed, and substituting it would reintroduce the backdating attack the source rules out (:132-135).
- requestTime + waitTime arithmetic (:137) has no spelling on the locked surface.
- Status Idle/Pending comparisons (:106-109, :139, :147, :172, :182) have no enum-equality or constructor-literal spelling (ABA-16/ABA-20).
- Datum Owner/RecoveryKey are ByteStrings in the source, lifted to PubKeyHash at :113/:168; the stand-in schema presents them as key hashes (same policy, recorded type presentation).
- USES StateV1 is a campaign datum-module stand-in (no schema products resolve at this base), deliberately distinct from sibling CU-039's WithdrawDatumV1.
- The source's ~30 inline error strings collapse to one REJECT message per arm plus owe-comments (the surface has no per-failure message channel).
- Not run: dune exec adabasic -- parse (lane forbids compiler runs; locked-surface artifacts verify accepted-pending-route per checklist A5/A6 at this base) — controller owns verification.

Lane uncertainties for the reviewer: Boundary mappings are grounded in the corpus-pinned scalus copy repositories/scalus3/scalus/ea3f939bdc3b, read this session (v1 Contexts.scala:141-145,253-260; v3 Contexts.scala:1093-1094) — the same pin CU-022 cites. The exclusive-bound exactness of Ctx.ValidityStart > deadline rests on LD-A3's integer-millisecond t+1ms reading. USES StateV1 is a stand-in; whether the controller's schema registry ships a product for it is outside this lane. Finalize's expressible deadline leg is deliberately documented, not spelled as a REQUIRE (it could not lead to ACCEPT); if the controller prefers spelled-but-dead legs, that is a one-line edit. Parse route not run — lane rules forbid compiler runs; controller verifies.

## cabol

- Fail-closed posture (CBL-28(b)): all four Action arms REJECT unconditionally — deposits become impossible and no withdrawal can ever run; net acceptance relation strictly STRONGER than the source (accepts nothing).
- TxInfo input/output introspection gap (findOwnInputOrFail, findOwnOutputsByCredential, exactly-one vault-output census, source 197-202): no locked construct; inputs/outputs remain FILLER opaque Data.
- Value algebra gap: getLovelace, withoutLovelace.isZero (89, 91), lovelace conservation (127-130) and owner-payout totals (158-160) have no intrinsic in the grammar section-6 catalogue.
- Continuation-output datum (getVaultDatum, 204-207) is unreachable — only the spent UTxO's own datum is exposed — so every newDatum restatement (93-102, 137-143, 177-183) is unenforceable.
- Status nested-enum legs (isIdle/isPending/status equality at 102, 106-109, 139, 147, 172, 182) inexpressible: no nested-constructor dispatch or Data equality on this surface; status declared as a named opaque USAGE DATA leaf with Constr tags documented in the banner.
- Output-count and payout-total censuses need a list-length intrinsic the surface lacks (CBL-25); OCCURS DYNAMIC is a declared shape, not a runtime count.
- Expressible legs (owner signature 113, recoveryKey signature 168, finite validity upper bound 136 via CALL "tx-valid-to", entirely-after 148 via VALIDATE TIME-RANGE IS AFTER) intentionally not spelled: in a reject-all artifact they would only guard an unconditional reject (dead guards).
- owner/recoveryKey typed PIC X(28) USAGE PAYMENT-KEY-HASH (FAM-2/CBL-22 identity rule) — strictly stronger than the source's raw ByteString leaf at the boundary (non-28-byte values reject where the source's PubKeyHash wrap would admit them).
- amount declared as unbounded USAGE INTEGER (LOCK TX-INDEX leaf spelling); the pre-lock exemplars' PIC S9(18) COMP-5 was avoided because it would add a range restriction the source's BigInt does not have (LD-C3 note).

Lane uncertainties for the reviewer: Scala-3/Scalus enum ordinal encoding assumed (Deposit=0, InitiateWithdrawal=1, FinalizeWithdrawal=2, Cancel=3; Idle=0, Pending=1) — consistent with reviewed sibling CU-022's Action encoding from the same repo/commit; not executed (lanes may not run builds/parsers). Scalus isEntirelyAfter read as interval-begins-strictly-after (IS AFTER family); that helper is unpinned by CBL-27 and the check is not spelled in the artifact. Named bare `04 STATE-STATUS USAGE DATA.` leaf and `USAGE INTEGER` amount leaf reuse LOCK's REDEEMER/TX-INDEX item forms but are not parse-verified here (route runs forbidden; locked forms are expected to be rejected by the pre-lock route per style-guide A6). The two >72-column provenance lines (source-sha256, reviewer) match accepted sibling CU-022 line-for-length.

## cardalog

- Deposit leg fail-closed (deposit_tag(0) fact, no clause): all 11 source checks (lines 81-103) need output/value/datum constructs with no attested locked form; unverified acceptance is an open drain — net weaker than source.
- InitiateWithdrawal leg fail-closed (initiate_withdrawal_tag(1) fact, no clause): validity upper-bound read, deadline addition arithmetic, and output-datum checks unattested (lines 105-144); unverified deadline defeats the wait the source's upper-bound derivation enforces — net weaker.
- Cancel leg fail-closed (cancel_tag(3) fact, no clause): vault-preservation checks (exactly one output, owner/recoveryKey/amount/waitTime preserved, output Idle, lines 174-183) unattested; unverified cancel lets the recovery key drain — net weaker.
- Finalize leg omits entire-vault-is-spent (line 150, own-input lovelace == amount): no own-input value relation on the locked surface — under-drains accepted, net weaker.
- Finalize leg omits no-return-to-vault (lines 152-153): no script-output enumeration and no negation on the locked surface — net weaker.
- Deposit ADA-only check (withoutLovelace.isZero, line 89) has no value/token relation — subsumed by the leg's fail-closure.
- Status enum rendered as status_idle/status_pending nullary constructors inside imported vault_datum_v1; enum-typed datum fields are unattested — A6 accepted-pending-route.
- Pre-lock pending-route constructs used: tx_redeemer_constr/1, tx_output/2, count/2, sum/3, tx_validity_strict_after/1 — artifact is accepted-pending-route (A6).
- Fixture's traversal_bound/2 omitted: no clause consults tx_signer/2 (the source finalize leg signs nothing); an unused bound is a located error (LD-D2).
- LD-D3 Prolog-shaped directive declarations used for five local helpers — authority-sanctioned supplemental forms, not fixture-attested (CLG-12).
- Inline-datum vs datum-hash distinction (OutputDatum.OutputDatum, lines 204-216) not spellable beyond the just() envelope — subsumed by the output-datum gap.

Lane uncertainties for the reviewer: Scalus enum->Data encoding assumed declaration-order (Deposit=0..Cancel=3; Idle=0/Pending=1) — the universal Plutus enum encoding and the FC05 header convention — but not verified against Scalus derive output (execution prohibited; hash-check only). tx_redeemer_constr/1, tx_output/2, count/2, sum/3, tx_validity_strict_after/1 are pre-lock attested only; their locked-product shapes and the vault_datum_v1 module (six fields, enum-typed status field) are unresolvable at the base commit, so checker behavior on a nullary status atom in a datum field position is untested. tx_output/2 semantics (lovelace paid to a pkh) taken from FC05 usage; the source sums getLovelace over owner-credential outputs — matching shape, but the credential-vs-pkh distinction is not spelled by the pre-lock relation. No parser/check/build route was run (prohibited for lanes; controller verifies).

## karda

- Redeemer Action dispatch (Deposit/InitiateWithdrawal/FinalizeWithdrawal/Cancel, VaultValidator.scala:73-78) untranslatable: the locked spendingValidator combinator passes no redeemer to the policy (KRD-15 item 4); one body serves all four paths.
- Artifact accepts nothing (constant 0b): strictly stronger than the source - it rejects every transaction the source may accept; net relation stated in the artifact header (KRD-17).
- No nontrivial sound policy exists: a redeemer-blind policy must enforce all paths' guards at once, and InitiateWithdrawal requires datum status Idle (106-109) while FinalizeWithdrawal (147) and Cancel (172) require Pending - the guard conjunction is empty even before the inexpressible obligations are counted.
- Owner signature (InitiateWithdrawal, 112-115) and recovery-key signature (Cancel, 167-170) are individually spellable as signatory membership (KRD-10) but not enforced: without dispatch, enforcing one path's signature alone still admits source-rejected spends of other paths.
- FinalizeWithdrawal's time fence validRange.isEntirelyAfter(finalizationDeadline) (148) is spellable as strict > over the effective finite lower-bound view (KRD-16-class) but not enforced for the same dispatch reason.
- Continuation-output inspection (getVaultOutput/requireSameOwner/requireOutputToOwnAddress/getVaultDatum, 84-99, 117-124, 174-183, 197-216) has no sanctioned locked TxInfo view (KRD-15 items 5-6): owner/recovery-key/status/wait-time/deadline preservation and output-datum amount equality are documented only.
- Value checks without a locked view (88-94, 127-130, 149-160, 177-181): ada-only deposits, deposit/initiate value conservation, entire-vault-spent, no-return-to-vault, owner payout >= amount - documented only.
- InitiateWithdrawal's request time reads the finite validity UPPER bound (tx.validRange.to.finiteOrFail, 136); no upper-bound view is documented on the locked surface (KRD-06, KRD-15 item 6) - gap.
- Datum module VaultStateV1 imported per the VestingDatumV1 fixture pattern; no in-repo module source exists (controller-owned product datum library) and the artifact writes no datum declaration (KRD-14); contract: tag 0, fields owner, recoveryKey, status, amount, waitTime, finalizationDeadline in source order (14-22).
- owner/recoveryKey mapped to 28-byte PubKeyHash module fields: the source stores ByteStrings (16-17) but uses each only as v1.PubKeyHash (113, 168) - faithful type-level narrowing, recorded.
- Status sum type (Idle = Constr 0, Pending = Constr 1, 31-33) has no single-tag constrType spelling on the locked surface; the module owns that field's spelling - recorded capability gap; the policy never reads status.
- amount (BigInt lovelace, 18) has no attested locked module type beyond POSIXTime-as-arbitrary-precision-integer (authority lines 957-959); the module contract spells it as an arbitrary-precision lovelace integer - reviewer to confirm.
- Source error-string constants (219-256) are not carried: the fail-closed policy emits no require guards, so no message surface exists on this artifact.
- No parse/check route was run (the ask forbids builds/parsers; the controller verifies); locked forms are expected accepted-pending-route per the style guide's verification note (A6).

Lane uncertainties for the reviewer: 1) Constant-0b policy: the locked fixture attests only require-guards ending 1b, and KRD-15(8) flags degenerate constant policies as confirm-with-review; the always-reject mirror takes the same posture as the accepted CU-017 karda artifact. 2) Unused parameters tx;datum (declared [TxInfo; State] -> Bool is correct) - same reviewer confirmation CU-017 recorded. 3) VaultStateV1/State follows the VestingDatumV1 fixture pattern; no in-repo module source exists, so the Status sum type and BigInt amount field spellings inside the module are undetermined (the policy never reads them, but the combinator decodes the whole record). 4) Header lane token follows this ask's w1-cc-0040-karda; KRD-19(2)'s unit-based wave-<unit-slug>-karda convention postdates the W1 asks (CU-022 used the same row-based form). 5) No parse/check route run (ask forbids builds/parsers; controller verifies) - A6 accepted-pending-route expected at base per the style guide's verification note.

## pascard

- Deposit arm bare accept (documented fail-open, PAS-19(c), CU-005 Bid/Withdraw precedent): its whole policy — ADA-only value, ADA strictly added, input lovelace == datum.amount, new-datum amount/waitTime/finalizationDeadline/status equalities — reads the continuing vault output, unreachable on this surface; arm strictly weaker.
- InitiateWithdrawal: datum.status.isIdle guard (WithdrawalAlreadyPending) dropped — no enum-typed datum field, no equality/branch (PAS-15(3)/(11)).
- InitiateWithdrawal: exactly-one-vault-output, to-own-address, same-owner/same-recoveryKey checks dropped — no output scan or continuing-datum read (PAS-15(8)).
- InitiateWithdrawal: value conservation (out lovelace >= input lovelace) dropped — no value inspection (PAS-15(12)).
- InitiateWithdrawal: derived deadline newDatum.finalizationDeadline == validity upper bound + waitTime dropped — no Ends* predicate, no arithmetic (PAS-15(11)); source's finiteOrFail finite-upper-bound requirement dropped with it.
- FinalizeWithdrawal: datum.status.isPending guard (ContractMustBePending) dropped — status gap.
- FinalizeWithdrawal: spend-entire-vault (input lovelace == datum.amount) dropped — no input value inspection.
- FinalizeWithdrawal: no-return-to-vault (zero script outputs to own credential) dropped — no credential-scoped output scan.
- FinalizeWithdrawal: at-least-one-owner-output leg subsumed by ValuePaidToAtLeast except at amount = 0, where the surface accepts with no owner output.
- Cancel: datum.status.isPending guard (NothingToCancel) dropped — status gap.
- Cancel: four continuing-output equalities (amount unchanged, output lovelace == datum.amount, new status Idle, waitTime unchanged) dropped — no continuing-datum read.
- status field typed Integer under declared Idle=Constr 0/Pending=Constr 1 index convention; source holds a nested constructor and no enum-typed datum field exists (PAS-15(3)); field kept to preserve field positions, never read.
- waitTime/finalizationDeadline PosixTime -> Integer, no unit conversion (PAS-15(10); CU-022/CU-041 precedent).
- StartsAfter mapping corner: Scalus isEntirelyAfter returns true for a PosInf lower bound where this surface's validity view rejects infinite bounds; unreachable from ledger-constructed txs.
- All inline error strings (30+) have no channel — no reject statement (PAS-15(4)); a failed require aborts.
- Boilerplate absorbed: findOwnInputOrFail/findOwnOutputsByCredential/inline-OutputDatum unwrap/Option getOrFail -> typed Datum binding + purpose spending clause; inline-vs-hashed datum distinction not expressible.
- Net acceptance relation (PAS-19): artifact strictly weaker than the source — every arm accepts a superset of its source arm relation; no source-accepted tx is rejected; stated in header.

Lane uncertainties for the reviewer: Shell: the ask pinned no shell; I chose PAS-17 shell 2 matching scalus sibling CU-022 and CU-041; if the W1 work order pins another shell the body moves trivially. StartsAfter for isEntirelyAfter is grounded in the corpus Plinth twin's definitional source (strict lower bound) — the scalus library source is not in the snapshot; PAS-16 grounds by-helper mappings the same way. ValuePaidToAtLeast is assumed to total lovelace across outputs to the recipient (FC05's only evidenced use), matching the source's getLovelace sum over owner-credential outputs modulo credential-vs-address matching. The status Integer encoding (Idle=0/Pending=1) is the source constructor order, declared in the header. Parse gate not run — the ask forbids running parsers; the controller verifies.
