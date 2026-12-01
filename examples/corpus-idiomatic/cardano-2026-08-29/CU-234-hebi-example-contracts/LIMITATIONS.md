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

- check_single_utxo_spent (marketplace.py:39-48, applied to both branches at :61) inexpressible: input enumeration/counting and own-input resolution (resolve_spent_utxo :59; hebi/prelude.py:60-62) have no form on this surface (PAS-15(6)) — dropped, identical recorded gap in CU-105 and CU-094.
- Net acceptance relation vs source: strictly weaker — the shared single-contract-UTxO guard is fail-open on both branches; each kept require is a conjunct of the source's own branch condition (PAS-19 wording in header).
- vendor: source Address narrowed to PaymentKeyHash (no Address field type, PAS-15(10)); full-address equality becomes payment-credential matching via ValuePaidToAtLeast (CU-105/CU-094 precedent).
- Assert message strings dropped — no reject channel (PAS-15(4)/PAS-07); a failed require aborts silently.
- Datum/redeemer shape conformance expressed as typed record/enum decoding; this hebi revision carries no check_integrity calls, so nothing beyond decode conformance is claimed.
- Parse gate NOT run — forbidden by the ask; controller verifies per A5/A6. Shell-2 route-register artifact in the style guide's expected-to-parse class (static token census and clause-order grep run instead).

Lane uncertainties for the reviewer: One semantic seam, inherited from accepted CU-105 and flagged there for senior review: ValuePaidToAtLeast's pinned aggregation (per-output vs summed) vs the source's per-output lovelace-bucket scan (txo.value.get(b'').get(b'') >= price, marketplace.py:33). Mapping follows CU-105/CU-094 precedent. vendor-as-PaymentKeyHash matches only the payment credential of the source Address; no full-Address form exists on this surface. No coverage.jsonl exists in the repo yet; lane id w6-cu-234-pascard follows W6 sibling CU-233's header convention — controller owns ledger registration. Source hash re-verified this session (exact match); resolve_spent_utxo semantics grounded in hebi/prelude.py:60-62 (read this session).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 2-arm constr dispatch. Verdict battery pairs-4.json CU-234 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.

## adabasic

- Buy leg fail-closed: check_paid (some output paying >= price lovelace to the vendor Address, marketplace.py:29-36, applied :63) is inexpressible — no output iteration, lovelace-amount predicate, or address comparison (ABA-13/ABA-08/ABA-20); the artifact rejects all buys including correctly paid ones (strictly stronger on this leg).
- check_single_utxo_spent (exactly one own-address input, :39-48, applied :61) is inexpressible — no input iteration/counting, no own-address projection; the Unlist leg accepts without the anti-double-spend guard (strictly weaker on this leg).
- CASE ELSE rejects unknown redeemers mirroring the source's own "Wrong redeemer" assert (:66-67); the hebi source has no check_integrity leg to approximate (diff-verified vs the opshin sibling this session).
- USES ListingDatumV1 is a campaign datum-module stand-in (no resolvable schema product at base 2c2700dcc); shape mirrors Listing: Price Int, Vendor Address, Owner PubKeyHash; controller owns schema provisioning.
- Datum fields Price and Vendor are decoded but never read — their only consumer, check_paid, is the fail-closed leg.
- No time fence exists in the source, so no ABA-21 boundary reading was chosen and no deadline statement was written.
- Only marketplace.py (the row-pinned path) is translated; the collection's other eight example files in examples/smart_contracts/ are outside the pinned path and disclosed as not translated.
- Parse route not run by this lane (forbidden by the work order); verification is controller-owned per checklist A5/A6 accepted-pending-route.
- LIMITATIONS.md/SOURCE.md/VERIFICATION.md not written by this lane (one-artifact lane law; W6 sibling units carry only the five language artifacts) — gap records for the controller are in this result.

Lane uncertainties for the reviewer: Parse route NOT run — the work order forbids parsers/builds/compilers; the controller owns verification. Every code form is fixture/authority-sanctioned per a code-only token census run this session (only CONTRACT/TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM AS/SELECT CASE/CASE/CASE ELSE/REQUIRE/IN/ACCEPT/REJECT/END tokens; zero tabs; artifact is accepted-pending-route per checklist A5/A6). USES ListingDatumV1 has no resolvable schema product at the campaign base (same parity as the fixture's own VestingDatumV1); schema provisioning is controller-owned. Reviewer judgment call: the Unlist leg drops the source's single-contract-UTxO guard (inexpressible), giving net relation neither weaker nor stronger; a reviewer preferring reject-all (ABA-22) would tighten it. CASE labels Buy/Unlist are bare LD-A4 supplemental labels — the locked surface has no redeemer type declaration. LIMITATIONS.md/SOURCE.md/VERIFICATION.md were not lane-written (one-artifact lane law; W6 siblings CU-231/232/233 ship only the five language artifacts — controller assembles meta files).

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

- check_single_utxo_spent (source 39-48, applied to both legs at 61) is inexpressible: no own-address or input-enumeration relation on the locked surface (CU-094/CU-105 precedent) - dropped, recorded gap (CLG-15).
- Buy's check_paid (source 29-36: some single output >= price lovelace at the vendor address) is inexpressible: no output/value relation or aggregate attested on the locked surface - dropped, recorded gap (CLG-15).
- Net acceptance relation (CLG-17): weaker than the source - strict superset on both legs; Buy accepts tag+datum only, Unlist adds the owner signature but still drops the single-UTxO precondition.
- Redeemer tag dispatch over tx_redeemer_constr + LD-D3-declared tag facts/selectors is the FC05/FC06 idiom, pending-route on the locked surface (CLG-15); artifact is accepted-pending-route (A6).
- Datum module listing_datum_v1 is not a resolvable product at the base commit; the datum schema is carried by the import and the clause-head pattern only (CLG-15, A6).
- Vendor typed as address (whole-address equality, source line 33), not reduced to a payment key hash; Vendor stays a named ignore - no silent retyping.
- Source assert message strings have no message-carrying form on this surface and are dropped with their checks.
- No parse/check route run by this lane (forbidden by the work order); controller verification pending - reviewer token left 'queued' per CLG-19.

Lane uncertainties for the reviewer: Provenance verified this session: `shasum -a 256` output equals the ask's value; source read in full; hebi/prelude.py:60-62 and hebi/type_inference.py:637,645,673 read for the resolve_spent_utxo and constructor-default grounding; no check_integrity exists in the pinned hebi tree (grep), so unlike CU-105 no integrity-call mapping is claimed. Listing's Constr 0 rests on the compiler default (type_inference.py:637), not a source pin — the head pattern is positional, so the artifact is unaffected either way. listing_datum_v1 reuses CU-105's module name for the same Listing datum under the sibling <datum>_v1 convention; the resolvable schema product is controller-owned. No parser/build/route check was run — forbidden for this lane; the artifact ships accepted-pending-route (A6) like all locked-form precedents.
