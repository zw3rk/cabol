# LIMITATIONS — CU-018-cardano-foundation-template-escrow-scalu

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 82 (`DIM EscrowInputs AS Integer = Ctx.Inputs`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic is a shape refusal (only `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator is sanctioned); the gap is the balance, output-count and datum-preservation projection per the line-1 comment.
- Deposit arm: only the buyer-signature leg is expressible; output counts, balance=initializationAmount precondition, contract output = escrowAmount+initializationAmount, and inline-datum preservation are inexpressible, so the arm keeps its REJECT statement below the check refusal (unreached); the unit ships nothing, so the REJECT deploys no fail-closed posture (the source accepts funded deposits). (probe ABA-08-ctx-outputs.abas)
- Pay arm: only the buyer-signature leg is expressible; fully-funded balance, non-empty seller/buyer outputs, and seller-receives-exactly legs are inexpressible, so the arm keeps its REJECT statement below the check refusal (unreached); the unit ships nothing, so the REJECT deploys no fail-closed posture. (probe ABA-08-ctx-outputs.abas)
- Refund arm: only the seller-signature leg is expressible; fully-funded balance, non-empty outputs, and buyer-receives-exactly-escrowAmount legs are inexpressible, so the arm keeps its REJECT statement below the check refusal (unreached); the unit ships nothing, so the REJECT deploys no fail-closed posture. (probe ABA-08-ctx-outputs.abas)
- No iteration/fold on the locked surface (ABA-13): the source's Utils.getAdaFromInputs/getAdaFromOutputs lovelace folds (pinned scalus Contexts.scala:1268-1270, :1242-1244) cannot be spelled.
- No TxInfo input/output/address/value access on the locked context (ABA-08/ABA-20): findOwnInputOrFail, findOwnInputsByCredential, findOwnOutputsByCredential (:54-56, :81-83, :122-125, :160-163) cannot be spelled.
- No output-datum or Data-equality access (ABA-20): the inline-datum-must-equal-spent-datum check (:102-109) cannot be spelled.
- Datum-field ledger sums unattested: escrowAmount + initializationAmount sums (:95-100, :117-120, :142-147, :155-158) cannot be spelled (LET plus Int arithmetic spells over literal operands, probe ABA-20-let-arith.abas).
- USES ConfigV1 is a campaign datum-module stand-in (no schema products resolve at base 2c2700dcc); it names the source's Config type with shape Seller/Buyer PaymentKeyHash, EscrowAmount/InitializationAmount Lovelace, disclosed in the schema note.
- Signature legs are documented in per-arm comments rather than spelled as REQUIRE lines: a REQUIRE before an unconditional REJECT would be dead policy; per accepted CU-040 precedent.
- Date header 2026-09-24 and unit slug taken verbatim from the work order; parse verification and VERIFICATION.md/LIMITATIONS.md/SOURCE.md are controller-owned and were not written by this lane.

Lane uncertainties for the reviewer: Parse route NOT run (lane instructions forbid running parsers/compilers; controller verifies). Per the style guide the route at this base rejects even the locked fixture, so expect accepted-pending-route (A5/A6) for the fixture/authority-sanctioned forms used. Posture adjudication: all three arms keep REJECT statements below the check refusal (unreached; the unit ships nothing, so no posture is deployed), following W1 sibling CU-040 and the style-guide-cited CU-017 (ABA-22 DO example); the alternative rung-(a) reading (spell the signature leg, ACCEPT) was set aside because a signature-only ACCEPT would let the signing party drain the escrow. USES module name ConfigV1 textually collides with CU-008's stand-in for the bet's Config (same source type name, different shape) — the schema note disambiguates by shape. Unit slug kept exactly as the ask specifies (...-escrow-scalu), not the truncated sibling pattern.

## cabol

- Contract-balance legs (source :90-93, :117-120, :155-158) - lane 53 r2 rung (a): own input selected by spending-outref walk, lovelace accumulated per input via `value-of-nth-input-asset`, compared by policy.
- Exactly-one-contract-output (:85-86) and exactly-one-buyer-output (:88) count checks - lane 53 r2: `COUNT-CONTRACT-OUTPUTS` / `COUNT-PARTY-OUTPUTS` walks select by payment-credential `data-equals` and count with `PERFORM VARYING` + `LENGTH OF`, each required to equal 1.
- Output value checks - contract output total==escrow+init (:95-100), seller receives exactly escrow+init on Pay (:142-147), buyer receives exactly escrowAmount on Refund (:180-183) - lane 53 r2: `value-of-nth-output-asset` sums + `COMPUTE` policy comparisons.
- Inline-datum preservation on the contract output (:102-109, inlineData === receivedData) - lane 53 r3: the expected Constr-0 Config is rebuilt from the spending datum (LIST-DATA + CONSTR-DATA two-step) and compared whole-Data with data-equals — constructor, exact arity and all four fields at once (corrects the r2 field-wise claim).
- Non-empty seller/buyer output presence (:127-135, :160-173) - lane 53 r2: exactly-one party-output count above plus the party payment to the exact amount doubles as the presence leg.
- Net acceptance relation (CBL-28, lane 53 r4): artifact is exact on all three arms (rung a) on every value leg and field kind - every value-bearing leg is represented and probed, including whole-datum preservation (valid deposit/payment/refund accept, 14 reject legs plus the reviewer mismatch vector CU-018.mismatch-tag2 and the new-datum tag-1/extra-field vectors reject, all at default and -O 1); strictly stronger on datum tag/arity (pinned Scalus 0.18.2 derived decoder ignores the case-class tag and trailing fields while the spending boundary requires tag 0 with exactly four fields; lane vector CU-018.sweep-both-tag1 rejects where the source legs accept). Deposit/Pay/Refund are nullary: both sides check the enum tag and both ignore trailing redeemer fields — no verdict turns on redeemer arity. Disclosed in banner.
- ESCROW-AMOUNT/INITIALIZATION-AMOUNT declared PIC S9(18) USAGE COMP-5 for exact wire shape and compared by policy (`COMPUTE WS-NEED = ESCROW-AMOUNT + INITIALIZATION-AMOUNT`); buyer-overpayment reduces the escrow sum to the exact need (matches source equality), a shortfall rejects.
- Source require() messages have no carrier on the locked VALIDATE SIGNATURE form; getOrFail("Datum not found") and the Scala match failure are re-spelled as REJECT literals "DATUM NOT FOUND" / "ESCROW ACTION NOT RECOGNISED".
- findOwnInputOrFail/contractAddress/contractInputs (:54-57) are boundary machinery the locked route resolves from SPENDING-INFO TAG 1; no separate artifact leg.

Lane uncertainties for the reviewer: 1) Constr tags assumed from Scala 3 derives ToData declaration order: Deposit=0, Pay=1, Refund=2; Config=Constr 0 with field order seller, buyer, escrowAmount, initializationAmount. 2) Utils.getAdaFromInputs/Outputs has no definition anywhere in the pinned repo tree (greps for 'object Utils' and 'getAdaFrom' found only call sites in escrow/vesting validators); semantics read as lovelace sums from name and usage. 3) Whether sibling CU-018 lanes took the same expressible-subset posture is unknown to this lane; cross-language consistency is controller-reconciled (CBL-29). 4) The unit directory already contained the sibling .pascard artifact before my write; I touched only the .cabol. 5) No parse/compile was run (forbidden for this lane); locked-surface forms are expected to be rejected by today's pre-lock route per the style guide A6 caveat.

## cardalog

- Deposit leg fail-closed (CLG-17b): deposit_tag(0) kept, no clause selects it - every source-accepted Deposit rejects (leg strictly stronger; net relation in header).
- Contract-input balance equality dropped on all legs (source lines 90-93, 117-120, 155-158): no attested relation reads transaction inputs (CU-026 census); Pay/Refund fail-open on contract funding - under/over-funded addresses and bundled sibling-UTxO spends pass where the source rejects.
- Deposit's exactly-one-contract-output and contract-output lovelace total (source lines 85-86, 95-100) dropped: no outputs-by-script-credential enumeration or lovelace-over-script-outputs relation.
- Deposit's exactly-one-buyer-output (source line 88) dropped: exact count equality inexpressible even with pending-route count/2.
- Deposit's inline-datum preservation (source lines 102-109) dropped: no output-datum relation on the locked surface.
- Exact value equality (===) spelled as mirrored ground >= comparisons over EscrowAmount + InitializationAmount; =:= unattested repo-wide (grep this session) - novel idiom of attested forms, disclosed in header for reviewer scrutiny.
- tx_redeemer_constr/1, tx_output/2, count/2, sum/3 are pre-lock attested only (FC03/FC05/FC06) - pending-route per CLG-11 caveat.
- Local helper declarations use LD-D3 Prolog-shaped directive forms (CLG-12): authority-sanctioned supplemental, not fixture-attested; the LIMITATIONS cardalog section should carry this note (CU-030 R-2 pattern).
- Datum module config_v1/config/4 name-collides with sibling CU-022's config_v1 (different field content) - controller reconciliation when schema products land (CU-040 F-3 pattern).
- Source require/fail message strings have no on-chain message channel; every rejection is ordinary clause failure (LD-D1).
- Whole artifact is locked-form accepted-pending-route (A6): today's check route rejects the locked fixture surface; controller verifies the route.

Lane uncertainties for the reviewer: Constr numbering Deposit=0/Pay=1/Refund=2 is taken from Scalus declaration order per CU-006/CU-030/CU-040 precedent; the source has no explicit tag table. The mirrored-`>=` exactness spelling uses only attested forms (>= fixture:20; + in comparison CU-039:178) but the two-direction composition is unprecedented in the corpus - a reviewer may prefer one-directional >= with a recorded weakening. Pay/Refund presence conjuncts are redundant when escrow+init > 0 but kept to close the zero-amount corner. Accepted-pending-route status is asserted from the style guide read-first item 1 and sibling artifacts; the check route was NOT run (forbidden for this lane). Precedent postures rest on the W1 round-1 REVIEW.md files read this session and campaign commit messages 406ec7673/f691684c1 (170/170 accepted).

## karda

- Action redeemer dispatch (Deposit/Pay/Refund, EscrowValidator.scala:28-31,59-66) has no locked-surface form (KRD-15(4)); one policy body serves all three paths.
- Refund signer leg isSignedBy(seller) (:175-178) is unstated: no disjunction idiom is attested on the locked surface, and conjoining it would fabricate a both-parties guard no source arm makes.
- Deposit legs dropped as inexpressible (KRD-15(5)-(6)): exactly one contract output (:85), exactly one buyer output (:88), contract balance == initializationAmount (:90-93), continuation output lovelace == escrowAmount+initializationAmount (:95-100), inline-datum preservation (:102-109).
- Pay legs dropped: contract balance == escrowAmount+initializationAmount (:117-120), seller outputs non-empty (:127-130), buyer outputs non-empty (:132-135), seller paid exactly escrowAmount+initializationAmount (:142-147).
- Refund legs dropped: contract balance == escrowAmount+initializationAmount (:155-158), seller outputs non-empty (:165-168), buyer outputs non-empty (:170-173), buyer repaid exactly escrowAmount (:180-183).
- Net acceptance relation: neither weaker nor stronger — admits any buyer-signed spend whatever it pays or preserves (drain exposure the source's value legs prevent); rejects every source-valid Refund spend not co-signed by the buyer (the Refund arm requires only the seller's signature, :175-178); a buyer-co-signed source-valid Refund passes the stated guard.
- Datum module EscrowConfigV1 owns bare-integer spellings for the Lovelace fields escrowAmount/initializationAmount (only PubKeyHash/POSIXTime field spellings are attested on the locked contract; CU-011/CU-008 module-owned-gap convention); both fields declared for datum-shape fidelity, not read in-policy.
- Single guard message is the Deposit arm's string (:78); the same predicate is the Pay arm's 'Only buyer can release payment' (:139) — one body, one message, disclosed in the artifact header.

Lane uncertainties for the reviewer: Utils.getAdaFromInputs/getAdaFromOutputs are defined outside the pinned file (grep of the pinned repo finds only call sites, no `object Utils`/`def getAdaFrom`); semantics (sum of lovelace over the given inputs/outputs) taken from call-site usage. Posture: the artifact states the buyer-signature guard shared by the Deposit and Pay paths (KRD-17(a) default; CU-008/CU-011 W2 precedent) rather than the W1 CU-017 sibling's fail-closed 0b for the aiken escrow flavor — CU-017 had no expressible signer leg because its datum carries Addresses, while this Config carries PubKeyHash values; the choice is queued for senior review. The reviewer header token carries the ask's literal value including the parenthetical, matching CU-011's header. The karda syntax route was not run (the ask forbids parser/build runs; locked surface is verified per A6 at the integration gate).

## pascard
- Lane l88 r27 (batch B2, verified centrally):
- RECORDED GAP: Fail-open (sig-only deposit/pay, atleast refund accept source-rejects); located refusal, no artifact ships
- Deposit arm keeps buyer-sig and adds DepositKeepsSingleContractOutputWithDatum: exactly-one contract/buyer outputs, balances, datum preserved (EscrowValidator.scala:69-110).
- Pay arm keeps buyer-sig and adds PayFullyFundsAndPaysSellerExact: full funding, seller outputs, exact seller amount (EscrowValidator.scala:112-148).
- Refund arm keeps seller-sig/floor and adds RefundFullyFundsAndPaysBuyerExact: full funding, exact buyer amount (EscrowValidator.scala:150-184).
- Battery refs: CU-018.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-018.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Pay seller payout of exactly escrowAmount+initializationAmount dropped: needs + arithmetic (PAS-15(11)) and output-sum equality; ValuePaidToAtLeast not used for a computed balance (CU-042 precedent)
- Deposit contract-output sum escrowAmount+initializationAmount dropped: same arithmetic gap (PAS-15(11))
- Deposit contractBalance === initializationAmount precondition dropped: input scanning stays off-surface (PAS-15(6)/(11)), so the equality over the scanned inputs stays unspelled
- Pay/Refund fully-funded precondition contractBalance === escrowAmount+initializationAmount dropped: same gaps
- Deposit exactly-one-contract-output and exactly-one-buyer-output counts dropped: no output counting on this surface [CAP:OUTPUT-SCAN]
- Pay seller-outputs-nonEmpty (source :127-130), Pay buyer-outputs-nonEmpty, and Refund seller-outputs-nonEmpty dropped: no output-existence predicate (Refund's paid-buyer nonEmpty subsumed by AtLeast except at escrowAmount = 0; Pay's seller-outputs-nonEmpty is NOT subsumed - the artifact's Pay arm keeps no seller-payout leg, so this drop weakens the Pay arm beyond the zero-amount corner) [CAP:OUTPUT-SCAN]
- Refund buyer payout loosened from === escrowAmount to ValuePaidToAtLeast (AtLeast semantics kept, not tightened; strictly weaker on amount)
- Deposit inline-OutputDatum-preserved check dropped: no continuing-output datum read, no Data equality (PAS-15(8)) [CAP:OUTPUT-SCAN]
- Utils.getAdaFromInputs/Outputs (Scalus prelude, definition not in pinned repo) have no surface counterpart: no input/output scanning [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN]
- 18 inline error strings dropped: no reject channel on this surface (PAS-15(4)); a failed require aborts without a message
- Net acceptance relation vs source: strictly weaker - every arm accepts a superset of its source arm, with zero source-accepted tx rejected; every accepting path still requires a datum-party signature (recorded in header per PAS-19)
- Lovelace typed Integer and PubKeyHash typed PaymentKeyHash: nominal ledger types absent (PAS-15(10))
- Parse gate not executed by this lane (lane law forbids parsers/builds); controller-owned verification pending

Lane uncertainties for the reviewer: 1) Utils.getAdaFromInputs/Outputs is not defined in the pinned repo (grep 'object Utils|def getAdaFrom' over cbc86fc5d5a2 -> no match); it comes from the scalus prelude import (source line 9). I inferred sum-of-lovelace semantics from the name and the identical usage in the twin VestingValidator.scala:88-89; the helper body was not readable in this checkout. 2) The route's ValuePaidToAtLeast aggregation (sum vs single output) is not spelled in the evidence; used per the accepted CU-040 precedent. 3) Parse gate NOT run - the ask forbids parsers/builds for this lane; the controller verifies. Per pascard.md's parse-gate note, route-register shell 2 artifacts are expected to parse, but that is expectation, not a run result.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(buyer), SignedBy(seller); 3-arm constr dispatch. Verdict battery pairs-4.json CU-018 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 19 contexts.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. All balance legs (contract balance before/after), output-collection legs (seller/buyer outputs non-empty), exact payout sums, and inline-datum preservation need output/value traversal (KRD-15(5)/(6)); the Refund signer's-leg disjunction has no locked idiom (CU-008 precedent), so the artifact is replaced by a refusal. Battery CU-018-cardano-foundation-template-escrow-scalu.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-018-cardano-foundation-template-escrow-scalu.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 EscrowPaysSellerFullBalance).
