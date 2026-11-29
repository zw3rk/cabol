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

- Sell branch accepts unconditionally (recorded fail-open, CU-047-Buy precedent): own-input lovelace read, royalty fee trail, protocol payment, and buyer payment are all below the surface; net relation: Sell strictly weaker than source.
- Royalty fee trail dropped (validation.ak:18-55,76-102): reference-input scan for exactly-one royalty token, RoyaltyInfo decode via datum-hash dict lookup, recipient-list recursion, fee formula accepted_lovelace * 10 / fee with min/max clamping - PAS-15(6)/(8)/(9)/(11).
- paid_buyer dropped (validation.ak:168-258): exact value-without-lovelace equality and CIP-68 policy/label/type/trait matching against a metadata reference input - Value ops, lists, dict, Option, ByteArray ops - PAS-15(9)/(11)/(12).
- paid_protocol dropped (validation.ak:57-74): Option<PublicKeyHash> validator parameter plus output scan - PAS-15(6)/(8).
- Buy private_listing check dropped: Option<Address> datum field (PAS-15(8)); arms unsplittable without if/else (PAS-15(5)); script-owner arm needs an input scan (utils.ak:51-66, PAS-15(6)).
- Payment-datum tagging dropped on every paid leg: source pays only outputs carrying the inline PaymentDatum{spent output reference}, unique per address (nebula.ak:16-18, utils.ak:91-107); ValuePaidToAtLeast checks address and amount only.
- Buy seller-amount substitution: source requires owner paid >= remaining_lovelace (accepted minus fees, uncomputable - no arithmetic, PAS-15(11)); artifact requires >= requested_lovelace - strictly stronger on that leg; net Buy relation: neither weaker nor stronger.
- Datum variant tag dropped: two-variant TradeDatum flattens to one record (PAS-15(3)); Sell no longer demands a Bid datum; decode echo - Buy's Integer read at field 1 fails on a source-shaped Bid datum (Constr payload there).
- Address -> PaymentKeyHash coarsening: source owner is a full Address; full-address equality becomes payment-credential matching (PAS-15(10); CU-105/CU-007 precedent); against the byte-exact source wire schema no datum decodes.
- Cancel script-owner arm dropped: tx_signed_by_address ScriptCredential arm (same-script input presence, utils.ak:43-66) unrepresentable on a key-hash-typed owner; SignedBy covers only the VerificationKeyCredential arm; net Cancel relation: matches the key arm, strictly stronger over the source's full owner domain.
- Validator parameters protocol_key/royalty_token have no form (no generics, PAS-21(3)); recorded in header, not relocated or instantiated; no key hash or policy-id literal fabricated.
- CIP-0067/0068 constants (label_length 4, label_100 000643b0, label_500 001f4d70, label_600 00258a50, type_key 74797065, traits_key 747261697473; constants.ak:1-25) recorded in header, not instantiated (no ByteArray const type on this surface).
- Scope: the W3-selection row-note bundles oneshot.ak + the 11.5KB validation lib with row CC-0048; this artifact translates only the pinned source-path nebula.ak (helpers read for policy context, not separately rendered).
- No validity-interval or mint constraint exists in the source and none was added; the parse gate was not run (the ask forbids running the parser) - the controller owns the parse check.

Lane uncertainties for the reviewer: Buy's seller-amount substitution (remaining_lovelace -> requested_lovelace) is a posture judgment: I kept the guarded leg per PAS-19(a)/(b) and the CU-005 Settle / CU-105 Buy precedent rather than a bare-accept Buy (the CU-047 alternative); a reviewer could prefer fail-open. The Address->PaymentKeyHash coarsening means no byte-exact source wire datum decodes into the artifact's record, so the header states the acceptance relation on the artifact's re-spelled ABI; under source-wire-schema framing every branch is fail-closed at decode. SignedBy ~= list.has(extra_signatories) is a semantic reading of the surface predicate, not a proven equivalence. Program name Nebula derived per PAS-14; the lane token uses the ask's pinned w3-cu-0048-pascard rather than PAS-21(2)'s wave- prefix. The parse gate was NOT run (the ask forbids running the parser); shell-2 route-register artifacts are expected to parse per the style guide's parse-gate note.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-4.json CU-048 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## adabasic

- Sell arm fails closed (REJECT "sell cannot be verified"): the Bid-datum requirement, royalty-fee schedule (CIP-0067 reference input, accepted*10/fee with min/max clamps), protocol-key payment, and buyer-payment checks need output/reference-input/value/inline-datum inspection and datum-variant discrimination unavailable on the locked surface - strictly stronger than the source (rejects all sells).
- Buy arm fails closed (REJECT "buy cannot be verified"): the Listing-datum requirement, royalty computation on requested_lovelace, private-listing signer leg, protocol payment, and seller payment >= remaining are inexpressible - strictly stronger than the source.
- Cancel is expressed only as the payment-key arm of tx_signed_by_address (REQUIRE TradeDatum.Owner IN Ctx.Signers); the source's script-credential owner arm (signed by supplying an input at the owner script address, utils.ak:47) is inexpressible - identical for payment-key owners, strictly stronger for script owners.
- Datum union flattened: source TradeDatum = Listing|Bid variants each carry owner; the rendered datum record carries Owner once (both variants share it); variant payloads requested_lovelace, private_listing, requested_option are unrepresented and their consuming legs fail closed.
- Owner typing narrowed Address -> payment-key hash: the source resolves the address's payment credential (utils.ak:43-49); the surface only models payment-key-hash signers (Ctx.Signers).
- Validator parameters protocol_key (Option<PublicKeyHash>) and royalty_token (RoyaltyToken) were NOT relocated into the datum (ABA-24(3) default): no expressible leg consumes them (paid_protocol/paid_fee fail closed), so relocation would add dead schema surface; recorded as unrepresented parameters.
- The PaymentDatum{output_reference} double-satisfaction machinery (spent input's own output reference tagged inline on payment outputs, payment-output uniqueness via value_paid_to_with_datum, utils.ak:91-107) is inexpressible; subsumed by the fail-closed arms.
- CASE ELSE REJECT "unsupported redeemer" is unreachable in the source (its three-variant match is total); kept for explicit totality per ABA-12/LD-A4.
- No time legs: the source validator uses no validity-range logic, so Ctx.ValidityStart is unused (ABA-21 not triggered).
- Verification route (dune exec adabasic -- parse) NOT run by this lane per the ask; forms are fixture/authority/corpus-precedent sanctioned only - accepted-pending-route review required.

Lane uncertainties for the reviewer: The datum-variant union (Listing|Bid) cannot be decoded on this surface; I rendered a single record whose Owner field is the field both variants carry, so Cancel preserves the source policy without variant discrimination. If the controller-registered NebulaTradeDatumV1 schema keeps two variants instead, the Cancel leg needs re-derivation or fail-closed. I chose CU-047's accepted posture (express the signature-only leg, fail closed the value legs) over CU-017's (fail closed whole arms) because Cancel's only policy leg is the signer check; a reviewer may prefer uniform fail-closed. Ctx.Signers is assumed to model Aiken extra_signatories per ABA-15/FAM-2. The USES module name follows the corpus <Name>DatumV1 pattern; the schema registry is controller-owned. The parse route was not run by this lane (ask forbids it; controller verifies).

## karda


- Single-field record probe shape Constr 0 [bytes] rejects on both sides (battery rows reject-artifact-single-field-cancel, reject-artifact-single-field-sell, reject-artifact-single-field-int-redeemer; fail-closed on the strict tag-0 gate).
## karda

- PARTIAL (lane 90 r36): the Cancel decision path on the source's true wire shape with explicit redeemer
  dispatch. Sell/Buy dispatch to fail-closed arms (their payment legs — paid_fee, paid_protocol, paid_buyer,
  paid_seller over output/reference-input/value traversals — have no locked form, KRD-15(5)); the
  script-credential Cancel arm (an input from the same script hash, utils.ak:47-66) is dropped fail-closed.
  The artifact admits exactly verification-key-owner Cancels the source admits via nebula.ak:48-54. Battery
  r36-batteries/CU-048-nebula.log proves the rows at default and -O1 (pinned pluc).
- Net acceptance relation vs source: strictly stronger — every admitted spend is source-admissible via Cancel
  (the source's Cancel arm, nebula.ak:48-54, carries no other condition); it admits nothing the source rejects.
  The prior redeemer-blind form's Constr 0 [B O] wrong-accepts are refused at the shape gate.
- Redeemer dispatch Sell/Buy/Cancel (types.ak:76-80) is stated with inline Constr variants and
  `on[ctx`redeemer]` (locked Extension C); the datum is walked as raw Data with the Constr data-cell views
  (tag/arity gates over Listing/Bid, the owner Address, its payment credential, the key-hash bytes) instead of
  a module cast, because the source owner is a nested Address no PubKeyHash-typed module field can decode.
- Variant payloads requested_lovelace, private_listing, requested_option (types.ak:16-25) are arity-gated with
  the variants they feed (dropped with the Sell/Buy legs they serve).
- PaymentDatum output-reference payment tagging (nebula.ak:16-18, utils.ak:91-107) unrenderable — rides on the
  dropped output traversals.
- Royalty machinery unrenderable: reference-input scan for the royalty token, RoyaltyInfo decode, per-recipient
  recursion at price*10/fee with min/max clamps (validation.ak:18-55,76-102); CIP-0067 label checks
  (constants.ak:1-8).
- Validator parameters protocol_key and royalty_token not relocated into the datum (KRD-19(3) default declined
  per CU-020/CU-016: consumers sit in dropped legs, no Option spelling) — recorded gap. The R4-P2 channel note
  in the prior section stands as history.
- Sell/Buy payment legs (nebula.ak:21-47) wholly dropped: own-input lovelace price view (nebula.ak:23), paid_fee,
  paid_protocol, paid_buyer/paid_seller, the private-listing signer leg (nebula.ak:37-40).
- Old-Aiken decoder-leniency corners (all fail-closed, oracle-verified against the committed blueprint): redeemer Constr 3 [] with owner signature (Cancel fall-through, nebula.ak:20,48), redeemer Constr 2 [I 0] (extra field on Cancel), datum Constr 2 [ListingDetails] (Bid-branch fall-through, nebula.ak:49-52), and over-arity ListingDetails/BiddingDetails/Address payloads are accepted by the source and rejected here (7 disclosed DIFFs: script-credential owner Cancel dropped + Constr-3/extra-field redeemers + tag-2/over-arity datums; verdict.md). The artifact is shape-strict at the redeemer and inner-payload levels but lenient-identical to the source at the TradeDatum-outer and credential levels (datum-listing-outer-extra, datum-cred-extra MATCH; no wrong-accept either way).
- reviewer header token left 'queued'; no self-acceptance.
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

## karda-r38 battery (CU-048-nebula)

- Supersedes the karda-r37 battery record (15 rows): the r38 battery carries the ORIGINAL's verdict in `expect` -- 15 rows, 9 original accepts, 6 original rejects, 8 MATCH + 7 disclosed DIFFs (script-credential owner Cancel dropped + Constr-3/extra-field redeemers + tag-2/over-arity datums; source accepts, fail-closed), 0 wrong-accepts at default and -O1.
- The script-owner row is rebuilt original-shaped (extra input address un-double-wrapped; the wrapped arg the original refuses is gone) and renamed disclosed-cancel-script-owner-input.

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

# LIMITATIONS appendix for CU-048-nebula (CC-0048)

- Lane 90 r31 (corpus ledger): PARTIAL. Cancel-arm subset (owner signs): the artifact accepts exactly owner-signed spends, a strict subset of source acceptances. The battery r34-batteries/CU-048-nebula.log value-proves the subset (owner-signed Cancel accepted, stranger/unsigned rejected at default and -O1, pinned pluc). Dropped Sell/Buy legs recorded, not silenced, in the unit header.

# lane-90-r36 addendum for CU-048-nebula

- PARTIAL (Cancel arm exact on true wire shapes; Sell/Buy + script-credential arm dropped, 9 rows): karda artifact rewritten (locked surface, no src/ changes); full account in T/l90-karda/r36/CU-048-nebula/verdict.md; the rewritten `## karda` section above supersedes the prior section.
## karda-r37 battery (CU-048-nebula)

- Supersedes the karda-r36 battery record (9 rows): the r37 battery carries the ORIGINAL's verdict in `expect` -- 15 rows (9 carried + 6 new old-decoder-leniency rows), 8 original accepts, 7 original rejects, 9 MATCH + 6 disclosed DIFFs (all fail-closed), 0 wrong-accepts at default and -O1.
- Lane 90 r38 (review r37 B2): the script-owner row is rebuilt original-shaped (extra input address un-double-wrapped; the wrapped arg the original refuses is gone) and renamed disclosed-cancel-script-owner-input — see the karda-r38 battery section below for the current record.
- Texts corrected: the Sell-row encoder label now says TradeAction Sell = Constr 0 [] (was the copy-pasted Cancel label); the decoder-leniency corners are enumerated above instead of the stale "unresolved arity sensitivity" framing.
