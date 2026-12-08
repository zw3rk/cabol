# LIMITATIONS — CU-234-hebi-example-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- check_paid expressible but unwired (r7): CALL "count-tx-outputs-at-address-with-lovelace-at-least" with the datum vendor address and price floor restates the per-output lovelace bucket plus whole-address equality (the r5 "no paid-check spelling" claim stays retracted; the paid check ships since June 2026). Discrimination (paid 3000 ACCEPT, exact price 1000 ACCEPT, underpaid 999 REJECT, split 600+600 REJECT, wrong pkh REJECT, seller pkh under a different staking credential REJECT, second own-script input ACCEPT) was verified at value level by the review-r6 F1 senior-review scratch evaluation on the r6 artifact at default and -O1 — not by battery rows. As-shipped Buy fails closed on the guard below, so every Buy rejects; no CBL-28(b) posture is claimed for below-floor payments (those reject by the source's own check).
- check_single_utxo_spent inexpressible (resolving the spending purpose's TxOutRef to the own input's address has no spelling; the at-script counts key by the validator hash and the at-address counts by an explicit address; CBL-25) - Buy fails closed (CBL-28 rung b, keyed to this guard, not to the paid check): gap row buy-shaped (ACCEPT/REJECT, strictly stronger on Buy); buy-double-spend is an exact REJECT row (source and artifact both reject); probe CAP-08 CALL "count-tx-inputs-at-own-address".
- Net acceptance relation: Buy strictly stronger (every Buy rejects here); Unlist exact wherever the transaction spends at most one own-address UTxO, weaker exactly where more than one is spent; decode pins (28-byte owner, Address TAG 0 shape, nullary redeemer binds) reject-only
- Source context authored against hebi.ledger.api_v2 (V2: ScriptContext Constr 0 [tx_info, purpose], 12-field TxInfo, Spending Constr 1 [TxOutRef]); locked LINKAGE encodes the campaign's V3 boundary (no V2 spelling exists) - disclosed boundary adaptation, positions the policy reads coincide
- TIME-RANGE declared FILLER (source has no time policy), unlike LOCK/CU-112
- Banner line 6 (source-sha256) exceeds col 72 (comment-only; identical to accepted CU-105:6)
- LIMITATIONS.md and SOURCE.md not written by this lane (single-artifact ask) - controller assembles from banner + this self-report
- Parse/verification not run by lane (L-4) - controller-owned A5/A6

Lane uncertainties for the reviewer: Parse gate NOT run (L-4 forbids; controller owns A5/A6) - locked forms (USAGE DATA TAG, OPTIONAL, IS OMITTED, VALIDATE SIGNATURE OF...USING, EVALUATE MATCHING) are expected rejected by the pre-lock route per style-guide A6, so accepted-pending-route is the expected status. Checks I did run: source shasum matches pin; column/header/balance/forbidden-construct scans clean; LINKAGE signature-identical and PROCEDURE skeleton line-identical to accepted CU-105. Lane id spelled wave-cu-234-hebi-example-contracts-cabol per CBL-30(2)/CU-231; W6 siblings CU-232/233 used short w6-cu-NNNN-cabol - controller may normalize. reviewer left literal "queued" (template), not the extended W6 sibling wording. Hebi isinstance is tag-level, so WHEN CONSTR n () empty binds may reject arity-mismatched redeemers the source's Buy branch admits after check_paid - strictly-stronger-only edge, stated in banner. V2-vs-V3 boundary adaptation is disclosed in-banner; signatories position 8 and Spending TxOutRef coincide across both shapes.

## pascard

- Lane w3d2 (FAITHFUL, Wave 3d-2): the retired refusal is replaced by the full Listing/Buy/Unlist marketplace (marketplace.py:55-69). Datum Listing is Constr 0 [price, vendor, owner] with the vendor kept as the whole ledger Address carried as Data and compared structurally (marketplace.py:4-11,33); redeemer Buy constr 0 / Unlist constr 1 (marketplace.py:14-26) decode strictly, any other constructor failing like assert False (marketplace.py:64-67); other purposes fail the SpendingScript cast, like the source's assert False (marketplace.py:68-69). The shared guard runs before dispatch as in the source: the own input is selected by resolve_spent_utxo from the ScriptInfo out-ref (marketplace.py:59-61) and exactly one input resolves to its whole address (check_single_utxo_spent, marketplace.py:39-48,61). Buy needs one single output at the whole vendor address with at least price lovelace (check_paid, marketplace.py:29-36,62-63); Unlist needs the datum owner among the signatories (marketplace.py:51-52,64-65). Battery r37-batteries/CU-234.json value-proves 20/20 rows at default and -O1 with the pinned pluc (7 accepts, 13 rejects, zero disclosed divergences). Disclosed out-of-battery corners: the ledger shape is the Plutus V3 ScriptContext with the datum read from the spending ScriptInfo, while OpShin reads datum fields lazily by position, so a positionally readable but malformed datum (wrong constructor tag, or a non-integer price or non-Address vendor under Unlist) is accepted by the source on the arm that never reads the bad field and rejected here by the strict typed decode; the isinstance redeemer check reads only the constructor id, so a Buy/Unlist with surplus fields is accepted by the source and rejected here by the strict decode. Assert message strings are dropped (a failed require aborts); the hebi.prelude star import is library plumbing.
- (retired form, superseded w3d2) Lane l88 r27 (batch E5, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP: Fail-open (guard-free source-rejecting paths accept); located refusal, no artifact ships
- (retired form, superseded w3d2) Buy arm (constr 0) honest guard BuySpendsExactlyOneOwnInput: check_single_utxo_spent, exactly one own-address input on the Buy path (marketplace.py:39-48); inputs are unread on the surface.
- (retired form, superseded w3d2) Unlist arm (constr 1) honest guard UnlistSpendsExactlyOneOwnInput: the same count == 1 guard on the Unlist path (:61).
- (retired form, superseded w3d2) Battery refs: CU-234.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-234.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded w3d2) check_single_utxo_spent (marketplace.py:39-48, applied to both branches at :61) inexpressible: input enumeration/counting and own-input resolution (resolve_spent_utxo :59; hebi/prelude.py:60-62) have no form on this surface [CAP:INPUT-ENUM] (PAS-15(6)) — dropped, identical recorded gap in CU-105 and CU-094.
- (retired form, superseded w3d2) Net acceptance relation vs source: strictly weaker — the shared single-contract-UTxO guard is fail-open on both branches; each kept require is a conjunct of the source's own branch condition (PAS-19 wording in header).
- (retired form, superseded w3d2) vendor: source Address narrowed to PaymentKeyHash (Address stays outside the evidenced field-type register, PAS-15(10)); full-address equality becomes payment-credential matching via ValuePaidToAtLeast (CU-105/CU-094 precedent).
- (retired form, superseded w3d2) Assert message strings dropped — no reject channel (PAS-15(4)/PAS-07); a failed require aborts silently.
- (retired form, superseded w3d2) Datum/redeemer shape conformance expressed as typed record/enum decoding; this hebi revision omits check_integrity calls, so nothing beyond decode conformance is recorded.
- (retired form, superseded w3d2) Parse gate NOT run — forbidden by the ask; controller verifies per A5/A6. Shell-2 route-register artifact in the style guide's expected-to-parse class (static token census and clause-order grep run instead).

Lane uncertainties for the reviewer: One semantic seam, inherited from accepted CU-105 and flagged there for senior review: ValuePaidToAtLeast's pinned aggregation (per-output vs summed) vs the source's per-output lovelace-bucket scan (txo.value.get(b'').get(b'') >= price, marketplace.py:33). Mapping follows CU-105/CU-094 precedent. vendor-as-PaymentKeyHash matches only the payment credential of the source Address; no full-Address form exists on this surface. No coverage.jsonl exists in the repo yet; lane id w6-cu-234-pascard follows W6 sibling CU-233's header convention — controller owns ledger registration. Source hash re-verified this session (exact match); resolve_spent_utxo semantics grounded in hebi/prelude.py:60-62 (read this session).
- (retired form, superseded w3d2) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 2-arm constr dispatch. Verdict battery pairs-4.json CU-234 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.
## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-234-hebi-example-contracts.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-234-hebi-example-contracts.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13).

## karda

- Redeemer dispatch (Buy/Unlist, marketplace.py:62-67) inexpressible (KRD-15(4)); Unlist signer leg stated redeemer-blind (CU-021/CU-011) — Buy loses its anonymity, Unlist carries no payment leg.
- check_paid dropped (:29-36, applied :63): tx.outputs traversal, output-address equality, lovelace lookup are unsanctioned views (KRD-15(5)) — net stronger here: no anonymous source-valid Buy can spend.
- check_single_utxo_spent dropped (:39-48, applied :61): tx.inputs traversal and own-address resolution unsanctioned (KRD-15(5)) — net weaker here: owner-signed spends unlocking multiple contract UTxOs are admitted.
- 'Wrong redeemer' else (:66-67) dropped with the redeemer view (malformed redeemer tags unchecked); 'Wrong script purpose' (:68-69) is the combinator's owned purpose assertion.
- Datum-module field spellings: bare-integer price and address-union vendor have no attested locked constrType spelling; the module record owns both (CU-006/CU-011 convention) — recorded gap, not invented syntax.
- Net acceptance relation against the source: neither weaker nor stronger (KRD-17), stated with weaker/stronger sentences in the artifact header.
- Route check NOT run: the ask forbids parsers/builds/compilers; per the style guide's Verification note the route rejects the locked surface at the campaign base commit, so the artifact ships accepted-pending-route (A6) — controller verifies at the wave integration gate.
- hebi variant makes no check_integrity calls (contrast the opshin twin CU-105), so no integrity residue arises beyond the combinator's nominal constrType decode; no validator parameter exists to relocate (KRD-19(3)).

Lane uncertainties for the reviewer: The redeemer-blind soundness argument (source arms share no contradicting fence; policy reads only datum fields) is argued from the read source, not machine-checked — the same seam CU-105 flagged for senior review. Whether the controller's datum product carries ListingDatumV1 with spellings for the bare-integer (price) and address-union (vendor) fields is decided at module-authoring time outside this lane; the artifact resolves it 'from the installed module set like the fixture's VestingDatumV1' per the adjudicated convention. W6 header/lane-id conventions were taken from in-flight CU-231/CU-232 artifacts (w6-cu-NNN-karda); the mapping follows accepted CU-105.

## cardalog

- check_single_utxo_spent (source 39-48, applied to both legs at 61) approximated (r31) by the own payment credential: own_script_hash/1 plus count(tx_input_value_at_script/4) <= 1 — a spend always carries its own input, so <= 1 is == 1 here; a sibling-credential second input rejects. Exact on the battery.
- Buy's check_paid (source 29-36: some single output >= price lovelace to the whole vendor address) fail-closed (r35): the whole Buy leg is dropped — no clause selects buy_tag(0). The r31 pubkey read and the r34 script-hash read each admitted shapes the source's whole-address == rejects (battery row B5, review-r34 Z1); the whole-address comparison is inexpressible (CLG-15). Disclosed liveness loss: honest buys (battery Rows 1, 15 and 17) reject.
- Net acceptance relation (CLG-17), r35: buy strictly stronger (rejects every context); unlist exact with the own-credential single-UTxO count — the artifact accepts nothing the source rejects (zero over-accepts).
- Redeemer tag dispatch over tx_redeemer_constr + LD-D3-declared tag facts/selectors is the FC05/FC06 idiom, pending-route on the locked surface (CLG-15); artifact is accepted-pending-route (A6).
- Datum module listing_datum_v1 is not a resolvable product at the base commit; the datum schema is carried by the import and the clause-head pattern only (CLG-15, A6).
- Vendor typed as address (whole-address equality, source line 33), not reduced to a payment key hash; Vendor stays a named ignore - no silent retyping.
- Source assert message strings have no message-carrying form on this surface and are dropped with their checks.
- No parse/check route run by this lane (forbidden by the work order); controller verification pending - reviewer token left 'queued' per CLG-19.

Lane uncertainties for the reviewer: Provenance verified this session: `shasum -a 256` output equals the ask's value; source read in full; hebi/prelude.py:60-62 and hebi/type_inference.py:637,645,673 read for the resolve_spent_utxo and constructor-default grounding; no check_integrity exists in the pinned hebi tree (grep), so unlike CU-105 no integrity-call mapping is claimed. Listing's Constr 0 rests on the compiler default (type_inference.py:637), not a source pin — the head pattern is positional, so the artifact is unaffected either way. listing_datum_v1 reuses CU-105's module name for the same Listing datum under the sibling <datum>_v1 convention; the resolvable schema product is controller-owned. No parser/build/route check was run — forbidden for this lane; the artifact ships accepted-pending-route (A6) like all locked-form precedents.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=7 accepts=2/2 rejects=2/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-234-hebi-example-contracts_battery.py.
- Disclosure: Buy/Unlist gates faithful on tag+datum+owner; vendor-payment and single-UTxO preconditions dropped (disclosed accept-more).

## r31 (lane 94 r31, B6)
- Class: PARTIAL, rows=15 accepts=4/4 rejects=10/11 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-234-hebi-example-contracts_battery.py (rewritten: reviewer 15-row table).
- Changes: whole-address vendor payment rendered (pubkey + script clauses); own-credential single-UTxO count added. CAP-FOLD + CAP-INPUT-COUNT retired.
- Disclosure: vendor key with foreign staking credential (row B5) disclosed payment-credential approximation. M3 (non-Address vendor on unlist path) accepts both sides under lazy-decode reading; strict alternative UNVERIFIED.

## r35 (lane 94 r35, review-r34 B2)
- Class: PARTIAL, rows=18 accepts=2/5 rejects=13/13 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-234-hebi-example-contracts_battery.py (review-r34 probe rows Z1-Z3 added as rows 16-18; B9 re-verdicted to artifact REJECT).
- Change: whole Buy leg dropped fail-closed (the r34 script-hash leg read only the 28-byte hash, so a payout to the vendor script hash without its staking credential accepted here while the source's whole-Address == rejects, Z1; whole-address comparison inexpressible) — no clause selects buy_tag(0).
- Disclosure: honest buys Rows 1 (B1 pubkey-vendor), 15 (B9 script-vendor whole address) and 17 (Z2 script-vendor whole address) are disclosed under-accepts; Rows 2-14, 16 and 18 match (U1 and M3 are the honored accepts).
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. check_paid needs tx.outputs traversal, output-address equality, and lovelace value lookup; check_single_utxo_spent needs tx.inputs traversal and own-address resolution (KRD-15(5)); the owner-signature conjunct stays verbatim in the converted body but the unit refuses as a whole. Battery CU-234-hebi-example-contracts.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-234-hebi-example-contracts.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 MarketplaceSalePaysVendor).
