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
- Lane l88 r27 (batch C4, verified centrally):
- RECORDED GAP: this unit ships no artifact. The Sell arm accepts unconditionally and the Buy arm drops the fee-trail / private-listing / protocol conjuncts: both accept source-rejected transactions (CU-048.prefail.json logs the two mismatches). The Cancel arm (owner key signature) is faithfully rendered and stays live.
- Honest guard: require(NebulaTradeSettlementComplete(ctx.TxInfo)) on the Sell and Buy arms, naming the fee-trail + protocol + counterparty-value settlement the source demands (nebula.ak Sell/Buy; paid_fee, paid_protocol, paid_buyer/paid_seller over the fee trail, reference-input royalty scan, CIP-68 buyer checks).
- Measured refusal: proposed-CU-048.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 135:15; no artifact is written. See CU-048.verification.md for commands, exits and the runner logs.
- Batteries: CU-048.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-048.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- Sell branch accepts unconditionally (recorded fail-open, CU-047-Buy precedent): own-input lovelace read, royalty fee trail, protocol payment, and buyer payment are all below the surface; net relation: Sell strictly weaker than source.
- Royalty fee trail dropped (validation.ak:18-55,76-102): reference-input scan for exactly-one royalty token, RoyaltyInfo decode via datum-hash dict lookup, recipient-list recursion, fee formula accepted_lovelace * 10 / fee with min/max clamping - PAS-15(6)/(8)/(9)/(11).
- paid_buyer dropped (validation.ak:168-258): exact value-without-lovelace equality and CIP-68 policy/label/type/trait matching against a metadata reference input - Value ops, lists, dict, Option, ByteArray ops - PAS-15(9)/(11)/(12).
- - paid_protocol dropped (validation.ak:57-74): Option<PublicKeyHash> validator parameter plus output scan - PAS-15(6)/(8).
- Buy private_listing check dropped: Option<Address> datum field (PAS-15(8)); arms unsplittable without if/else (PAS-15(5)); script-owner arm needs an input scan (utils.ak:51-66, PAS-15(6)).
- Payment-datum tagging dropped on every paid leg: source pays only outputs carrying the inline PaymentDatum{spent output reference}, unique per address. The own input payment_datum output_reference (nebula.ak:16-18, utils.ak:91-107); ValuePaidToAtLeast checks address and amount only.
- Buy seller-amount substitution: source requires owner paid >= remaining_lovelace (accepted minus fees, uncomputable - no arithmetic, PAS-15(11)); artifact requires >= requested_lovelace - strictly stronger on that leg; net Buy relation: neither weaker nor stronger. [CAP:ARITH]
- Datum variant tag dropped: two-variant TradeDatum flattens to one record (PAS-15(3)); Sell no longer demands a Bid datum; decode echo - Buy's Integer read at field 1 fails on a source-shaped Bid datum (Constr payload there). [CAP:DATUM-NESTED]
- Address -> PaymentKeyHash coarsening: source owner is a full Address; full-address equality becomes payment-credential matching (PAS-15(10); CU-105/CU-007 precedent); against the byte-exact source wire schema every datum rejects at decode.
- Cancel script-owner arm dropped: tx_signed_by_address ScriptCredential arm (same-script input presence, utils.ak:43-66) unrepresentable on a key-hash-typed owner; SignedBy covers only the VerificationKeyCredential arm; net Cancel relation: matches the key arm, strictly stronger over the source's full owner domain.
- Validator parameters protocol_key/royalty_token have no form (no generics, PAS-21(3)); recorded in header, not relocated or instantiated; no key hash or policy-id literal fabricated.
- CIP-0067/0068 constants (label_length 4, label_100 000643b0, label_500 001f4d70, label_600 00258a50, type_key 74797065, traits_key 747261697473; constants.ak:1-25) recorded in header, not instantiated (no ByteArray const type on this surface).
- Scope: the W3-selection row-note bundles oneshot.ak + the 11.5KB validation lib with row CC-0048; this artifact translates only the pinned source-path nebula.ak (helpers read for policy context, not separately rendered).
- No validity-interval or mint constraint exists in the source and none was added; the parse gate was not run (the ask forbids running the parser) - the controller owns the parse check.

Lane uncertainties for the reviewer: Buy's seller-amount substitution (remaining_lovelace -> requested_lovelace) is a posture judgment: I kept the guarded leg per PAS-19(a)/(b) and the CU-005 Settle / CU-105 Buy precedent rather than a bare-accept Buy (the CU-047 alternative); a reviewer could prefer fail-open. The Address->PaymentKeyHash coarsening means no byte-exact source wire datum decodes into the artifact's record, so the header states the acceptance relation on the artifact's re-spelled ABI; under source-wire-schema framing every branch is fail-closed at decode. SignedBy ~= list.has(extra_signatories) is a semantic reading of the surface predicate, not a proven equivalence. Program name Nebula derived per PAS-14; the lane token uses the ask's pinned w3-cu-0048-pascard rather than PAS-21(2)'s wave- prefix. The parse gate was NOT run (the ask forbids running the parser); shell-2 route-register artifacts are expected to parse per the style guide's parse-gate note.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-4.json CU-048 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-048-nebula.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-048-nebula.abas:19:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-20-function-helper.abas (ABA-20), ABA-20-int-mod.abas (ABA-20), ABA-20-let-arith.abas (ABA-20).
- Refused by the open-world frontend: ABA-03-address-field.abas (ABA-03): the Address datum field type is an unknown type (address).

## karda

- Wave 3a (open-world re-expression): `PlutusV3.spending[Trade; Action; nebula]` with `Trade: PlutusV3.variant[`Listing`Bid ! (...)]`, `Address`/`Credential` constr and variant codecs and the Cancel arm `signedCred[tx; d.details.owner.payment]` (the owner's VKey credential is among `tx.sigs`); Sell and Buy are `0b`. The v0.1.0 `PlutusV3.anyValidator` / `field[...]` route no longer exists; this artifact replaces it.
- Sell/Buy (nebula.ak:23-41): paid_fee, paid_protocol, paid_buyer and paid_seller sum tagged payment outputs against the own input's value and the royalty token; not stated, so both arms fail closed.
- Script-credential owner: the source's tx_signed_by_address also admits an owner address whose payment credential is a script (signed by a script input, nebula utils); the artifact only admits a VKey credential, so that spend fails closed (disclosed DIFF).
- Strict decode (FAM-2): a redeemer with another constructor index or with fields, and datums with another tag or extra arities (ListingDetails, Address, BiddingDetails) that the source decodes leniently are rejected (fail-closed DIFFs).
- Net acceptance relation: 15-row original-shaped battery, 9 original accepts, 6 original rejects, 8 MATCH + 7 disclosed DIFFs at default and -O1, 0 wrong-accepts. Claim: PARTIAL.

Off-wire datum shape Constr 0 [B] (tag-0): rejected on both sides (verdicts match); rows reject-artifact-single-field-cancel, reject-artifact-single-field-sell, reject-artifact-single-field-int-redeemer.

Off-wire datum shape Constr 2 [Constr] (tag-2): the source accepts it and the artifact rejects it (fail-closed DIFF); rows extra-datum-tag2.

- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
