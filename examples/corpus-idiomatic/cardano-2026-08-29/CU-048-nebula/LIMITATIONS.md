# LIMITATIONS — CU-048-nebula

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Sell and Buy fail closed (CBL-28b): paid_fee, paid_protocol, paid_buyer, paid_seller and get_own_input need reference-input/output scans, multi-asset value introspection (lovelace_of, quantity_of, without_lovelace, flatten), datum-hash lookup, whole-address equality and dynamic list traversal - no locked construct (CBL-25); every source-accepted Sell/Buy rejects here.
- Validator parameters protocol_key (Option<PublicKeyHash>) and royalty_token (RoyaltyToken) are not declared: they feed only fail-closed legs and datum relocation would change the datum encoding and trust model (CBL-30(3), CU-094 precedent).
- Datum owner fields are full Addresses in the source; modeled as 28-byte payment-key hashes (CU-017 precedent, CBL-30(3) instance-shape change) - the modeled datum shape is not the source's on-chain encoding, and script-credential owners have no expressible decode.
- tx_signed_by_address's ScriptCredential branch (Cancel accepted when an input from the same script address is spent, utils.ak 51-66) is inexpressible and dropped; script-credential-owner Cancels reject.
- private_listing (Option<Address>) and requested_option (BidOption) stay opaque USAGE DATA: their sub-checks (private-listing signer gate, bid value/CIP-68 metadata trait constraints) are subsumed by the fail-closed Sell/Buy arms, not separately spelled.
- PaymentDatum output_reference tagging of paying outputs (payment-to-spent-input binding, nebula.ak 17-18, utils.ak 91-107) is part of the inexpressible payment checks and has no representation.
- No parse/compile run by this lane (ask forbids; controller verifies): artifact checked textually only - sha256 of source, header tokens, fixed columns, division/paragraph structure, period placement, foreign-syntax scan.

Lane uncertainties for the reviewer: 1) Decode behavior unverified: the ask bars this lane from running the parser/compiler (controller verifies), and the locked forms (USAGE DATA TAG, OPTIONAL, EVALUATE MATCHING, OCCURS DYNAMIC) are expected to be rejected by today's pre-lock route anyway (style-guide A6 caveat); I ran textual checks only (tokens, columns, divisions, periods, foreign-syntax scan). 2) How the pre-lock route's PIC-driven bind decodes a real Address (Constr) datum field into the PIC X(28) owner bind target is unresolved; the artifact states the modeled key-hash datum shape (CU-017 precedent), so the banner net-acceptance claim is policy-level, not decode-level. 3) Aiken tx.extra_signatories = V3 TxInfo field 8 (the set VALIDATE SIGNATURE tests) follows the accepted CU-094 banner reading; not re-verified against the Aiken stdlib this session. 4) Constr tags (TradeDatum 0/1, TradeAction 0/1/2, BidOption 0/1) are Aiken declaration-order encodings read off types.ak.

## pascard
- Lane w3d2 (Wave 3d-2; claim superseded by the FAITHFUL w3d3 bullet below): the RECORDED-GAP refusal form and every dropped-leg bullet below are retired; the Sell, Buy and Cancel legs of nebula.ak:10-57 are rendered over the compositional surface with the validator parameters as typed deployment parameters (ProtocolKey, RoyaltyPolicy, RoyaltyName from the sidecar r37-batteries/CU-048.params.json). Rendered: the strict TradeDatum (Listing Constr 0 | Bid Constr 1, full Address, BidOption, TraitOption) and the Sell/Buy/Cancel redeemer; the own-input resolution (rows rej-sell-own-input-missing, rej-cancel-own-input-missing); unique tagged payments through the inline PaymentDatum with whole-address equality (rows rej-sell-fee-output-duplicated, rej-sell-fee-output-untagged, rej-sell-bidder-stake-part-differs); the royalty reference input and the fee trail with floored division, min/max clamps and the per-recipient output check (rows acc-sell-honest-value-bid, rej-sell-fee-underpaid-by-one, acc-sell-min-fee-clamp-met, rej-sell-min-fee-clamp-raw-paid, acc-sell-max-fee-clamp-met, rej-sell-max-fee-clamp-underpaid-by-one, rej-sell-zero-fee-divisor, rej-sell-first-royalty-ref-malformed-second-valid); the protocol payment (rows rej-sell-protocol-not-paid, rej-buy-protocol-not-paid); paid_buyer for SpecificValue and for both policy arms including the CIP-67 label bars and the CIP-68 metadata type/trait checks (rows acc-sell-buyer-lovelace-ignored, rej-sell-buyer-extra-token, rej-sell-policy-bid-first-asset-reserved, acc-sell-constrained-sold-name-label-500, rej-sell-constrained-trait-excluded-present, rej-sell-constrained-metadata-missing-traits-key); paid_seller against the remaining lovelace (rows acc-buy-honest, rej-buy-seller-underpaid-by-one, acc-buy-seller-is-fee-recipient-single-output, rej-buy-seller-is-fee-recipient-two-outputs, acc-buy-fees-exceed-requested); the private-listing key and script owner signatures (rows acc-buy-private-listing-key-owner-signed, rej-buy-private-listing-script-owner-key-input-same-hash); and Cancel by the datum owner of either variant (rows acc-cancel-listing-owner-signs, acc-cancel-script-owner-input-at-script, rej-cancel-key-owner-script-input-same-hash). Battery r37-batteries/CU-048.json value-proves 117/117 rows at default and -O1 with the pinned pluc (37 artifact accepts, 77 rejects, 3 disclosed rows). Disclosed divergence D1 (fail-closed, Tx.Datums missing): the source resolves a DatumHash datum of the royalty reference input and of the metadata reference input through tx.datums (utils.ak:24-33) and the surface exposes no datums collection, so the artifact rejects where the source accepts (rows FAILCLOSED-sell-royalty-info-by-datum-hash, FAILCLOSED-buy-royalty-info-by-datum-hash, FAILCLOSED-sell-constrained-metadata-by-datum-hash; unresolvable-hash rows rej-sell-royalty-datum-hash-unresolved and rej-sell-royalty-datum-hash-resolves-to-garbage reject on both sides); no row where the artifact accepts and the source rejects exists. Disclosed out-of-battery corners: the typed datum decode is stricter than Aiken's lazy field access (a malformed field the source never reads rejects here); the battery deployment fixes ProtocolKey to Some, so no row reaches the None arm of paid_protocol; None -> True (validation.ak:72); negative-operand integer division follows Aiken's floored divideInteger and no row instantiates it; the PaymentDatum is built from the ledger out-ref Data of the V3 wire. The compiled program is about 18.7 KB flat (measured with pluc at default and -O1), over the 16 KB transaction limit, so it deploys as a reference script.
- Datum shape (consumed-subset rule): the spending-datum rows carry the original wire shape of TradeDatum, Listing as Constr 0 [x] and Bid as Constr 1 [y] with one record field each, so the datum encoding is the original's; TradeDatum, Listing, Bid (types.ak:71-74); ListingDetails (types.ak:16-20); BiddingDetails (types.ak:22-25). The record-count comparison anchors the original datum on DatumMetadata, a three-field record; DatumMetadata (types.ak:46-50) is the CIP-68 metadata datum read from a reference input, not the spending datum, so the Constr 0 rows fall under the consumed-subset rule and the Constr 1 rows are the Bid variant beyond that anchor.
- Lane w3d3 (FAITHFUL, datum-hash closure): the former disclosed divergence D1 is closed. GetData renders utils.get_data (utils.ak:24-33) for the royalty reference input (validation.ak:93-94) and the CIP-68 metadata reference input (validation.ak:221-222): inline datums read directly, datum hashes resolved through Tx.DatumByHash, and NoDatum or an unresolved hash reject (rows acc-sell-royalty-info-by-datum-hash, acc-buy-royalty-info-by-datum-hash, acc-sell-constrained-metadata-by-datum-hash, rej-sell-royalty-datum-hash-unresolved, rej-sell-royalty-datum-hash-resolves-to-garbage). The three FAILCLOSED- rows are retired into the acc- rows.
- (retired form, superseded w3d2) Lane l88 r27 (batch C4, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP: this unit ships no artifact. The Sell arm accepts unconditionally and the Buy arm drops the fee-trail / private-listing / protocol conjuncts: both accept source-rejected transactions (CU-048.prefail.json logs the two mismatches). The Cancel arm (owner key signature) is faithfully rendered and stays live.
- (retired form, superseded w3d2) Honest guard: require(NebulaTradeSettlementComplete(ctx.TxInfo)) on the Sell and Buy arms, naming the fee-trail + protocol + counterparty-value settlement the source demands (nebula.ak Sell/Buy; paid_fee, paid_protocol, paid_buyer/paid_seller over the fee trail, reference-input royalty scan, CIP-68 buyer checks).
- (retired form, superseded w3d2) Measured refusal: proposed-CU-048.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 135:15; no artifact is written. See CU-048.verification.md for commands, exits and the runner logs.
- (retired form, superseded w3d2) Batteries: CU-048.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-048.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- (retired form, superseded w3d2) Sell branch accepts unconditionally (recorded fail-open, CU-047-Buy precedent): own-input lovelace read, royalty fee trail, protocol payment, and buyer payment are all below the surface; net relation: Sell strictly weaker than source.
- (retired form, superseded w3d2) Royalty fee trail dropped (validation.ak:18-55,76-102): reference-input scan for exactly-one royalty token, RoyaltyInfo decode via datum-hash dict lookup, recipient-list recursion, fee formula accepted_lovelace * 10 / fee with min/max clamping - PAS-15(6)/(8)/(9)/(11).
- (retired form, superseded w3d2) paid_buyer dropped (validation.ak:168-258): exact value-without-lovelace equality and CIP-68 policy/label/type/trait matching against a metadata reference input - Value ops, lists, dict, Option, ByteArray ops - PAS-15(9)/(11)/(12).
- (retired form, superseded w3d2) - paid_protocol dropped (validation.ak:57-74): Option<PublicKeyHash> validator parameter plus output scan - PAS-15(6)/(8).
- (retired form, superseded w3d2) Buy private_listing check dropped: Option<Address> datum field (PAS-15(8)); arms unsplittable without if/else (PAS-15(5)); script-owner arm needs an input scan (utils.ak:51-66, PAS-15(6)).
- (retired form, superseded w3d2) Payment-datum tagging dropped on every paid leg: source pays only outputs carrying the inline PaymentDatum{spent output reference}, unique per address. The own input payment_datum output_reference (nebula.ak:16-18, utils.ak:91-107); ValuePaidToAtLeast checks address and amount only.
- (retired form, superseded w3d2) Buy seller-amount substitution: source requires owner paid >= remaining_lovelace (accepted minus fees, uncomputable - no arithmetic, PAS-15(11)); artifact requires >= requested_lovelace - strictly stronger on that leg; net Buy relation: neither weaker nor stronger. [CAP:ARITH]
- (retired form, superseded w3d2) Datum variant tag dropped: two-variant TradeDatum flattens to one record (PAS-15(3)); Sell no longer demands a Bid datum; decode echo - Buy's Integer read at field 1 fails on a source-shaped Bid datum (Constr payload there). [CAP:DATUM-NESTED]
- (retired form, superseded w3d2) Address -> PaymentKeyHash coarsening: source owner is a full Address; full-address equality becomes payment-credential matching (PAS-15(10); CU-105/CU-007 precedent); against the byte-exact source wire schema every datum rejects at decode.
- (retired form, superseded w3d2) Cancel script-owner arm dropped: tx_signed_by_address ScriptCredential arm (same-script input presence, utils.ak:43-66) unrepresentable on a key-hash-typed owner; SignedBy covers only the VerificationKeyCredential arm; net Cancel relation: matches the key arm, strictly stronger over the source's full owner domain.
- (retired form, superseded w3d2) Validator parameters protocol_key/royalty_token have no form (no generics, PAS-21(3)); recorded in header, not relocated or instantiated; no key hash or policy-id literal fabricated.
- (retired form, superseded w3d2) CIP-0067/0068 constants (label_length 4, label_100 000643b0, label_500 001f4d70, label_600 00258a50, type_key 74797065, traits_key 747261697473; constants.ak:1-25) recorded in header, not instantiated (no ByteArray const type on this surface).
- Scope: the W3-selection row-note bundles oneshot.ak + the 11.5KB validation lib with row CC-0048; this artifact translates only the pinned source-path nebula.ak (helpers read for policy context, not separately rendered).
- (retired form, superseded w3d2) No validity-interval or mint constraint exists in the source and none was added; the parse gate was not run (the ask forbids running the parser) - the controller owns the parse check.

(retired form, superseded w3d2) Lane uncertainties for the reviewer: Buy's seller-amount substitution (remaining_lovelace -> requested_lovelace) is a posture judgment: I kept the guarded leg per PAS-19(a)/(b) and the CU-005 Settle / CU-105 Buy precedent rather than a bare-accept Buy (the CU-047 alternative); a reviewer could prefer fail-open. The Address->PaymentKeyHash coarsening means no byte-exact source wire datum decodes into the artifact's record, so the header states the acceptance relation on the artifact's re-spelled ABI; under source-wire-schema framing every branch is fail-closed at decode. SignedBy ~= list.has(extra_signatories) is a semantic reading of the surface predicate, not a proven equivalence. Program name Nebula derived per PAS-14; the lane token uses the ask's pinned w3-cu-0048-pascard rather than PAS-21(2)'s wave- prefix. The parse gate was NOT run (the ask forbids running the parser); shell-2 route-register artifacts are expected to parse per the style guide's parse-gate note.
- (retired form, superseded w3d2) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-4.json CU-048 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## adabasic

- FAITHFUL (Wave 3d-2 narrow slice, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Trade SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. Result: 34 battery rows (11 accept/accept, 23 reject/reject, 0 disclosed; approved pluc, default and -O1). The original is an Aiken V2-layout validator that is not executed here: every original verdict is a source-derived oracle cited to nebula.ak lines and the contexts fed are V3 ScriptContexts.
- Stated: the datum is the original `TradeDatum` = `Listing(ListingDetails)` Constr 0 | `Bid(BiddingDetails)` Constr 1 with the full `Address` (Constr 0 [Credential, Option<StakeCredential>]) and the `BidOption` / `TraitOption` types (nebula.ak:14; types.ak:16-25,57-74), the redeemer is `TradeAction` Sell 0 | Buy 1 | Cancel 2 (nebula.ak:20; types.ak:76-80). `get_own_input` (nebula.ak:16; utils.ak:14-22) is a `FOR EACH` over `Ctx.Inputs` requiring the spent input among the inputs. Cancel (nebula.ak:48-54) reads the owner of either datum variant and applies `tx_signed_by_address` (nebula.ak:53; utils.ak:43-66): a key-credential owner must be among `Ctx.Signers` (utils.ak:45-46); a script-credential owner needs some input at that script hash, a `FOR EACH` over `Ctx.Inputs` with `IN_AT_SCRIPT(I, S)` (signed_with_input, utils.ak:51-66; the own input counts). Sell over a Bid with a SpecificValue request (nebula.ak:21-31) states `paid_fee` over an inline `RoyaltyInfo` with an empty recipient list (validation.ak:76-102 vacuous: the first reference input with exactly one royalty token, `IN_ASSET` + `IN_INLINE_DATUM`, list.find order), `paid_protocol` with protocol_key None (validation.ak:56-69) via a `PARAMETER ProtocolKey` sidecar, and the `paid_buyer` arm-1 single-match payment with the inline `PaymentDatum` of the spent input (utils.ak:91-107; validation.ak:130-167; lovelace leg ignored). Buy over a Listing (nebula.ak:32-47) states the same fee trail, the private-listing signer check (absent or signed; nebula.ak:34-36), `paid_protocol`, and `paid_seller` (remaining lovelace at the owner with the payment datum; nebula.ak:37-40). The validator parameters protocol_key/royalty_token are `PARAMETER ByteString` applied from the battery sidecar (deployment protocol_key None, royalty_token (ROY_CS, ROY_TN)).
- Not stated, fail closed (no battery row, hence no disclosure entry): a DatumHash royalty datum (needs the transaction-datums dictionary: no `ETxDatumLookup` on the locked surface, a Phase 3d-1 blocker); a non-empty recipient list (per-recipient fee/min/max legs need the recipient wire order re-verified from source); `SpecificPolicyIdWithConstraints` arms 2-3 (CIP-68 metadata dictionary keys and label bytes not re-verified from source, validation.ak:168-258); a Some protocol key at a script address (`OUTPUT_PAYS_PKH` covers key credentials only). `RoyaltyInfo` version/extra legs are decoded but unexamined.
- Not fed by any row: datums whose Address stake part or Option fields are malformed and a datum hash or reference-script on the own input (the artifact decodes the typed record strictly; the original decoder is not executed here), and Sell/Buy under other deployment parameters. The Aiken test blocks (utils.ak:68-87, validation.ak:104-166,260-330,343-391), fixture.ak and the sibling oneshot.ak validator are off-surface for this unit.

## karda

- Wave 3d-3 (FAITHFUL, 2026-12-09): the validator parameters protocol_key (Option KeyHash, nebula.ak:11) and royalty_token (RoyaltyToken{policy_id, asset_name}, nebula.ak:12-13, types.ak:66-69) ride as script parameters applied from the deployment sidecar r36-batteries/CU-048-nebula.params.json (protocol None, royalty dd*28 / roy). The datum and redeemer are read raw, mirroring Aiken's lazy decoder and last-branch `when` fallthrough (verified by running the repo's pinned plutus.json build under the pinned pluc): a redeemer Constr 3+ dispatches as Cancel (rows extra-redeemer-constr3-owner, extra-redeemer-cancel-field); a datum tag 2+ dispatches as Bid (row extra-datum-tag2); extra record fields are ignored by the positional field reads (rows extra-datum-listing-arity, extra-datum-address-arity, extra-datum-bid-arity).
- Cancel (nebula.ak:48-54): the owner is read from either datum variant and tx_signed_by_address (utils.ak:43-66) decides: a VKey credential holds iff the key is an extra signatory, a Script credential iff some input (the own input included) sits at that script hash. The own input is found by out ref (get_own_input, nebula.ak:16, utils.ak:14-22); a missing own input rejects every arm (row rej-cancel-own-input-missing).
- Sell (nebula.ak:21-31): the Bid datum is required (row reject-sell-listing) with the SpecificValue request arm only (validation.ak:168-186); accepted_lovelace is the own input lovelace (nebula.ak:23). The fee trail (validation.ak:76-102) reads the first reference input holding one royalty token and demands its inline RoyaltyInfo carry no recipients, so the whole accepted amount remains (rows acc-sell-honest, rej-sell-no-royalty-ref, rej-sell-royalty-qty-two, rej-sell-royalty-hash-unresolved). paid_protocol takes the None arm in this deployment (validation.ak:72). paid_buyer arm 1 compares the non-ADA part of the requested Value with the non-ADA part of the exactly-one tagged bidder output value (rows rej-sell-buyer-wrong-token, rej-sell-buyer-untagged, rej-sell-buyer-wrong-tag, rej-sell-buyer-paid-twice).
- Buy (nebula.ak:32-47): the Listing datum is required (row rej-buy-bid-datum); the fee trail runs over the datum requested_lovelace (nebula.ak:34); a Some private_listing demands the private signer (rows acc-buy-private-signer, rej-buy-private-owner-signs, acc-buy-private-script-owner-input, rej-buy-private-script-owner-no-input); paid_seller demands at least the remaining lovelace through the tagged seller outputs (validation.ak:332-341; rows acc-buy-honest, rej-buy-seller-underpaid, rej-buy-seller-untagged, rej-buy-no-royalty-ref).
- Disclosed fail-closed corners (no row diverges): a DatumHash royalty datum rejects (no transaction-datums lookup on this surface); a non-empty recipient list rejects; BidOption arms beyond SpecificValue reject (CIP-68 metadata keys not re-verified); a Some protocol key at a script address rejects (the scan covers key credentials only); buyer legs demand a unique addr+inline candidate output.
- Datum rows: the on-wire TradeDatum shapes are Constr 0 [Constr] (Listing) and Constr 1 [Constr] (Bid).
- Off-wire datum shape Constr 2 [Constr] (tag-variant): the source falls through to the Bid arm; accepted on both sides when the owner signs (verdicts match); row extra-datum-tag2.
- Off-wire datum shape Constr 0 [B] (tag-0, field-kind): rejected on both sides (verdicts match); rows reject-artifact-single-field-cancel, reject-artifact-single-field-sell, reject-artifact-single-field-int-redeemer.
- Bare integer datum (I, bare-instead-of-constr): rejected on both sides (verdicts match); row rej-cancel-integer-datum.
- Net acceptance relation: 46-row original-shaped battery, 18 original accepts, 28 original rejects, 46 MATCH + 0 disclosed DIFFs. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1 (params sidecar applied); `karda check` exit 0.

## cardalog

- Sell leg fail-closed (CLG-17(b)): every conjunct inexpressible; source conditionally accepts a correctly paying bid-acceptance, so all source-accepted Sells reject here.
- Buy leg fail-closed (CLG-17(b)): fee trail, protocol payment, private-listing check and buyer value checks all inexpressible; accepting on tag+head would authorize unverified transitions.
- paid_fee wholly untranslated: reference-input royalty-token scan, RoyaltyInfo decode, per-recipient recursion, fee = accepted*10/fee with min/max clamping (multiplication/division, recursion, dict/Option decode unattested, CLG-15).
- paid_protocol untranslated: Option<PublicKeyHash> checked via an output scan - no output/address relations exist.
- paid_buyer untranslated: without-lovelace value equality, value flatten/find, CIP-68 label/type/trait checks (bytearray ops, dict.get, list any/all over Included/Excluded traits) - no forms.
- paid_seller untranslated: no output/value relations; remaining_lovelace = accepted_lovelace - fees is uncomputable (no arithmetic in policy position), so no partial Buy spelling (CU-047 declined-partial precedent).
- Own-input payment-datum tagging dropped: outputs must carry the unique inline PaymentDatum{output_reference of the spent input} (nebula.ak:16-18, utils.ak:91-107) - no output-datum relations.
- private_listing Option<Address> check untranslated: no Option field form or dispatch on the locked surface; even its Some arm is only partially expressible.
- tx_signed_by_address ScriptCredential arm (signed_with_input, utils.ak:47-66, same-script-hash input scan) untranslated - Cancel covers only the key-credential arm and is strictly stronger over script-credential owners.
- owner Address coarsened to payment_key_hash (no Address field type; CU-041/CU-047 precedent) - full-address policy becomes payment-credential matching; acceptance stated on the artifact's lane-declared datum ABI.
- Validator parameters protocol_key/royalty_token recorded in the header only: no parameter syntax, no relocation, no deployment facts (their policy uses live only inside dropped legs; no literals fabricated, CLG-19.3).
- Redeemer tag dispatch uses pre-lock tx_redeemer_constr/1 (CLG-08/09, FC05/FC06 idiom) - pending-route on the locked surface.
- LD-D3 predicate/argument/determinism directives used - authority-sanctioned supplemental forms, not fixture-attested (CLG-12).
- Datum module trade_datum_v1 and its constructors are lane-declared - schema modules are not resolvable products at the base commit; artifact is accepted-pending-route per A6.
- Aiken test blocks (utils.ak:68-87, validation.ak:104-166/260-330/343-391), fixture.ak, and sibling oneshot.ak are off-scope; source has no validity-interval constraint and none was added.

Lane uncertainties for the reviewer: Sell posture diverges from the pascard sibling (which documented fail-open): this lane took CLG-17(b) fail-closed because ordinary clause failure is the rejection path on the locked surface and Sell authorizes real payment transitions; the controller reconciles per unit. tx_signer/2 is assumed to read the signatory/extra-signatories collection (the CU-041/CU-047 pinned reading); schema modules are unresolvable products at the base commit, so nothing executable was run here. Datum module name and constructors are lane-declared (A6 pending-route); no authority pins constructor naming - CU-149's type-prefixed variant convention was followed. Tag numbers assume Aiken declaration order = Constr index (CU-047 precedent); types.ak:76-80 declares no explicit constructor numbering, so tags were read, not compiler-verified.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #1: - Sell and Buy fail closed (CBL-28b): paid_fee, paid_protocol, paid_buyer, paid_seller and get_own_input need reference-input/output scans, multi-asset value introspection (lovelace_of, quantity_of, without_lovelace, flatten), datum-hash lookup, whole-address equality and dynamic list traversal - no locked construct (CBL-25); every source-accepted Sell/Buy rejects here.
- pascard #2: - Royalty fee trail dropped (validation.ak:18-55,76-102): reference-input scan for exactly-one royalty token, RoyaltyInfo decode via datum-hash dict lookup, recipient-list recursion, fee formula accepted_lovelace * 10 / fee with min/max clamping - PAS-15(6)/(8)/(9)/(11).
- pascard #3: - paid_buyer dropped (validation.ak:168-258): exact value-without-lovelace equality and CIP-68 policy/label/type/trait matching against a metadata reference input - Value ops, lists, dict, Option, ByteArray ops - PAS-15(9)/(11)/(12).
- adabasic #1: - Sell arm fails closed (REJECT "sell cannot be verified"): the Bid-datum requirement, royalty-fee schedule (CIP-0067 reference input, accepted*10/fee with min/max clamps), protocol-key payment, and buyer-payment checks need output/reference-input/value/inline-datum inspection and datum-variant discrimination unavailable on the locked surface - strictly stronger than the source (rejects all sells).
- karda #7: - Sell arm wholly dropped (nebula.ak:21-31): own-input lovelace price view (nebula.ak:23), paid_fee, paid_protocol, paid_buyer - output/reference-input/value traversals (KRD-15(5)).
- karda #10: - Royalty machinery unrenderable: reference-input scan for the royalty token, RoyaltyInfo decode, per-recipient recursion at price*10/fee with min/max clamps (validation.ak:18-55,76-102); CIP-0067 label checks (constants.ak:1-8).
- cardalog #3: - paid_fee wholly untranslated: reference-input royalty-token scan, RoyaltyInfo decode, per-recipient recursion, fee = accepted*10/fee with min/max clamping (multiplication/division, recursion, dict/Option decode unattested, CLG-15).

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.

## r32 (lane 94, review r31 B3/ADDENDUM 16)
- Class: PARTIAL, rows=15 accepts=5/5 rejects=10/10 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-048-nebula_battery.py (new).
- Rewrite: the r31 lane-flat datum ABI is retired; the sibling schema module
  trade_datum_v1.clog mirrors TradeDatum on the ORIGINAL wire shape
  (types.ak:16-25,57-74) and resolves as a unit-dir file. Cancel matches the
  source on both credential arms (tx_signer/2 + same-script input scan);
  Sell/Buy keep no clause (fail-closed, CLG-17(b)) — the fee-trail legs are
  inexpressible, so source-accepting paid trades are disclosed under-accepts,
  not rows. Zero over-accepts.
# LIMITATIONS appendix for CU-048-nebula (CC-0048)

- Lane 90 r31 (corpus ledger): PARTIAL. Cancel-arm subset (owner signs): the artifact accepts exactly owner-signed spends, a strict subset of source acceptances. The battery r34-batteries/CU-048-nebula.log value-proves the subset (owner-signed Cancel accepted, stranger/unsigned rejected at default and -O1, pinned pluc). Dropped Sell/Buy legs recorded, not silenced, in the unit header.

# lane-90-r36 addendum for CU-048-nebula

- PARTIAL (Cancel arm exact on true wire shapes; Sell/Buy + script-credential arm dropped, 9 rows): karda artifact rewritten (locked surface, no src/ changes); full account in T/l90-karda/r36/CU-048-nebula/verdict.md; the rewritten `## karda` section above supersedes the prior section.
