# LIMITATIONS — CU-207-gimbalabs-helios-faucet

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Whole-policy fail-closed: SPV1-SPV5 need tx input/output/value inspection that the locked surface lacks; Withdraw arm is REJECT "withdraw cannot be verified". Net acceptance relation: strictly stronger than source - accepts nothing where the source accepts correctly shaped withdrawals.
- Redeemer field access (red.senderPkh, red.accessTokenName) unattested beyond bare SELECT CASE REDEEMER (ABA-20) - recipient and access-token legs recorded, not expressible.
- MintingPolicyHash::new / AssetClass::new / Value::get have no locked-surface spelling (ABA-20 value predicates) - both asset-class checks are gaps.
- Inline-datum inspection and struct equality on the continuing output (SPV4, datumOut == datumIn) unattested - gap.
- Boolean AND combination of the four trace conditions unattested on the locked surface (ABA-20) - joint enforcement would need it even with value access.
- Const ByteArray literals (#, both symbols empty in source) have no spelling (ABA-16/FAM-2 open decision); not relocated to the datum per ABA-24(3) - relocation would change the trust model and no check becomes expressible.
- In-file type declarations are pre-lock only; datum imported as module FaucetDatumV1 (sibling convention; no real backing schema at base - accepted-pending-route).
- SPV trace labels survive only as comments; no TRACE construct on the surface.
- Renames disclosed: struct Datum -> FaucetDatum(FaucetDatumV1), validator faucet -> Faucet, PascalCase fields WithdrawalAmount/FaucetTokenName (ABA-17).
- DIM adds no new rejection class beyond the source: the source also fails on a missing/malformed datum when casting.

Lane uncertainties for the reviewer: Provenance: `shasum -a 256` run this ask printed aff230e8...f2c03, matching the controller's pre-verified hash. No parse/lint was run (prohibited by the ask; the base-2c2700dc route rejects the locked fixture anyway), so the artifact is offered accepted-pending-route per style-guide A5/A6. CASE label `Withdraw` assumes variant-name matching under the LD-A4 bare-REDEEMER shape; no typed redeemer binding exists to confirm. USES FaucetDatumV1 follows the W1 sibling convention (CU-017 EscrowDatumV1, CU-039 WithdrawDatumV1) though no backing schema registry exists at base. Header uses the ask's lowercase token list (matches W1 siblings), superseding ABA-02's CamelCase key spelling. Header date 2026-09-22 per the ask, not today.

## cabol

- outputs_locked_by(vHash): no output-address introspection and no current-validator-hash binding on the locked surface - the exactly-one continuing-output gate (SPV5 first conjunct) is not restated (CBL-25; CU-005 gap precedent).
- outputs_sent_to(senderPkh): the at-least-one payment-output gate (SPV5 second conjunct) needs the same missing output scan - not restated.
- ctx.get_current_input().value: no current-input value binding exists on the surface - the spent faucet UTxO's value is not restated.
- SPV1 (spent faucet-token quantity minus continuing-output quantity == withdrawalAmount): per-asset Value map lookup unreachable without output/value access - not restated.
- SPV2 (first output to sender carries exactly withdrawalAmount faucet tokens): same value-lookup gap - not restated.
- SPV3 (first output to sender carries exactly 1 access token): same value-lookup gap - not restated.
- SPV4 (continuing output's datum is Inline and equals the spent datum): output inline-datum access plus whole-record structural equality (CBL-25 last bullet) - not restated.
- Net acceptance relation (CBL-28): strictly weaker than the source - every source-accepted transaction is accepted, plus any spend of a faucet UTxO whose datum decodes and whose redeemer is Withdraw, regardless of SPV1-SPV5 token movements; posture is rung (a), expressible-subset faithful translation.
- ACCESS_TOKEN_SYMBOL/FAUCET_TOKEN_SYMBOL are '#' empty-ByteArray deployment placeholders in the source; rendered as unreferenced PIC X(28) VALUE SPACES parameters (CBL-30 disclosed-placeholder) - no fabricated value.
- Helios .trace(SPVn) labels survive only as banner/comment text; the trace intrinsic has no CABOL counterpart and is not a policy element.
- No parser/build was run by this lane (work-order prohibition); parse verification and the A6 accepted-pending-route diagnostic are the controller's.

Lane uncertainties for the reviewer: Source hash verified this session: `shasum -a 256` printed aff230e8...f2c03, matching the pin. Three judgment calls: (1) lane token written verbatim as the ask pins it (w1-cc-0207-cabol, row-based) rather than CBL-30(2)'s wave-<unit-slug> form - the work order's explicit value wins; (2) the two token symbols are declared but unreferenced: CBL-30(3) forbids leaving source parameters undeclared and datum relocation would change the trust model, so the VALUE SPACES alternative was taken; (3) TxInfo validity-range/signatories are FILLER (CU-084 precedent) because the faucet reads neither. Per the work order I ran no parser/build - parse verification and the A6 accepted-pending-route diagnostic reproduction belong to the controller. Sibling .abas/.pascard files exist in the unit directory from parallel lanes; untouched.

## cardalog

- Fail-closed reject-all (CLG-17(b)): entry faucet/1 carries no clause; the artifact rejects every admissible context - net acceptance strictly STRONGER than the source, mirroring the sibling adabasic artifact's REJECT-only arms.
- SPV1-SPV5 wholly inexpressible: no locked relation exposes inputs, outputs, values, asset-class construction, output counts, or datum equality (CLG-15); SPV1 additionally needs arithmetic construction, unattested (CLG-07).
- Redeemer payload (senderPkh, accessTokenName) is unbound: redeemer-pattern clause heads are unattested (CLG-15); the payload feeds only gapped legs (CU-019 treatment).
- Withdraw leg kept as tag fact withdraw_tag(0) with no selecting clause (CU-017 RecipientDeposit ladder shape); SPV5/SPV6 else-arms are subsumed by zero-solution rejection.
- Datum shape documented via the faucet_datum_v1 import only; the clauseless entry binds no head pattern, so the source's required input-datum decode gate is not separately spelled.
- No traversal_bound/2 declared: the source demands no signature; an unused bound is a located error (LD-D2).
- Symbol constants are bare `#` byte-array literals (no hex digits) in the pinned source; no hex literal is fabricated (CLG-19.3) and the constants have no call site.
- .trace("SPV..") wrappers dropped: off-chain debug output with no on-chain effect (CU-204 precedent).
- Every script purpose, Spending included, rejects via the clauseless entry; the source's spending-only attachment is subsumed by reject-all (CU-025 form).
- Locked-form artifact disposition: accepted-pending-route (A6); check route not run - forbidden for this lane, controller verifies.

Lane uncertainties for the reviewer: 1. The two symbol constants are bare `#` literals (no hex digits) in the pinned source; I read them as empty byte arrays, matching the sibling adabasic artifact's reading - if Helios rejects a digitless literal, that template variant itself does not compile; either way no hex is fabricated. 2. Withdraw = Constr 0 follows Helios enum declaration order (single constructor); reasoned from the pinned file, not executed. 3. The strictly-STRONGER net-acceptance claim is a by-hand Horn reading of LD-D1 (no solution rejects), machine-unverified. 4. I did not run the check route (forbidden for this lane); the accepted-pending-route (A6) disposition rests on the style guide's recorded HARNESS.md baseline, not a re-measurement here.

## karda

- No redeemer in the locked policy ABI (KRD-15(4)): the Withdraw dispatch and its senderPkh/accessTokenName fields are unrepresentable; no KRD-19(3) relocation exists (per-transaction choices, not instance parameters) — redeemer unrepresented.
- ACCESS_TOKEN_SYMBOL and FAUCET_TOKEN_SYMBOL (empty byte arrays, faucet.hl:15-16) unrepresented: no frozen byte-array literal spelling (KRD-12) and no placeholder literals (KRD-19(3)); their only consumers are inexpressible regardless.
- MintingPolicyHash::new / AssetClass::new asset-class construction has no locked construct.
- SPV1 faucet-stock conservation untranslated: needs current-input value, output traversal, and per-asset-class value reads (KRD-15(5); TxInfo views beyond signatories/validity unsanctioned, KRD-06).
- SPV2 payout-amount leg untranslated: sender-keyed output traversal and value.get have no sanctioned view.
- SPV3 access-token-count leg untranslated for the same reason (its asset class is also redeemer-named).
- SPV4 continuation-output inline-datum equality untranslated: output inline-datum inspection and output datum equality have no sanctioned view (the combinator constrains only the spent input's datum).
- SPV5 output-shape check untranslated: no validator-hash view or output-length traversal.
- SPV6 wrong-redeemer arm unreachable in-policy (single-variant redeemer; no redeemer in ABI); its reject behavior is subsumed by the fail-closed posture.
- Posture KRD-17(b) fail-closed: policy result is constant 0b; net acceptance relation is strictly stronger than the source — rejects every spend, accepts nothing the source accepts and nothing it rejects.
- FaucetDatum constrType field types: no attested spelling for an integer or ByteArray field (fixture module form attests only PubKeyHash/POSIXTime); concrete spellings owned by the product datum library implementation contract (CU-040 status-field precedent); gap recorded.
- No syntax route run: the ask forbids parsers/builds; locked-form verification deferred to the A6 accepted-pending-route integration gate.

Lane uncertainties for the reviewer: Provenance verified by running shasum -a 256 on the pinned local file; output equaled the controller's pre-verified digest, so provenance_ok is first-hand. The pinned source's two symbol constants are literally the empty byte array (faucet.hl:15-16) — read as the committed placeholder state of the PPBL example; translated as-written with no policy id invented. FaucetDatumV1 is described, not authored (one-artifact lane; datum modules are product-library implementation contract per the CU-029/CU-040/CU-031 precedent), so its exact integer/ByteArray field-type spellings remain the library's to pin. No parse/check route was run: the ask forbids running parsers/builds, and at the base commit the route rejects the locked surface anyway (style guide Verification note); verification is per A6 accepted-pending-route at the controller's integration gate.

## pascard

- faucetTokenName: ByteArray datum field dropped — no ByteArray field type on the surface; record ABI becomes 1 field vs source 2 (CU-005 precedent)
- Redeemer constructor payloads senderPkh: PubKeyHash and accessTokenName: ByteArray dropped (PAS-15(3)) — withdrawer-supplied operands can no longer bind behavior (trust-model deviation)
- SPV1 (faucet in-minus-out delta == withdrawalAmount) and SPV2 (exact token payment to sender) inexpressible — no current-input value read, no Value/asset-class operations (PAS-15(12)), no subtraction or equality (only >= evidenced, PAS-15(11))
- SPV3 (access token == 1) inexpressible on the same Value grounds; accessTokenName payload unread
- SPV4 inline-datum decode plus datum equality inexpressible — no inline-datum inspection or record equality on this surface
- SPV5 outputs_locked_by(vHash) length==1 and outputs_sent_to(senderPkh) length>=1 inexpressible — no output enumeration, no own-validator output filter, no collection length (PAS-15(6)/(8)); ValuePaidToAtLeast is a lovelace-at-least check, not a token-exact output filter, and was not misused for it
- ACCESS_TOKEN_SYMBOL/FAUCET_TOKEN_SYMBOL empty-ByteArray policy-hash placeholders have no const form (no ByteArray/MintingPolicyHash typed consts); deployment placeholders, values not fabricated
- Trace diagnostics SPV1..SPV6 dropped — no trace or reject-with-message form on this surface; a failed require aborts silently
- Whole source policy sits below the expressive subset, so the Withdraw branch is a documented fail-open bare accept; net acceptance relation strictly weaker modulo the recorded datum-ABI deviation; review sets the posture (PAS-19)

Lane uncertainties for the reviewer: 1) The one-branch case dispatch (single-constructor enum) is not directly attested: every register dispatch (FC05/FC06/CU-005 and W1 siblings) has >=2 branches; kept per PAS-18's KEEP law because the source genuinely dispatches with an else-reject. If the parse gate or review rejects the shape, the CU-201 fallback (no redeemer declaration, unconstrained redeemer) applies but accepts every redeemer value. 2) Whether the route's typed dispatch rejects foreign-constructor redeemers (my SPV6 mapping) was not verifiable in this lane. 3) Route decode behavior for a source-shaped 2-field datum against the 1-field record is unknown; the net-acceptance claim is modulo this. 4) Parse gate `dune exec pascard -- parse` NOT run — forbidden for this lane; controller owns verification. 5) A sibling .abas file was already present in the unit directory (timestamped before my write); untouched per the one-lane-one-artifact interlock.
