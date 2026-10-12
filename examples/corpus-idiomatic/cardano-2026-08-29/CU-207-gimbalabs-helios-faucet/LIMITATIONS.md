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

Lane uncertainties for the reviewer: Provenance: `shasum -a 256` run this ask printed aff230e8...f2c03, matching the controller's pre-verified hash. No parse/lint was run (prohibited by the ask; the base-2c2700dc route rejects the locked fixture anyway), so the artifact is offered accepted-pending-route per style-guide A5/A6. CASE label `Withdraw` assumes variant-name matching under the LD-A4 bare-REDEEMER shape; no typed redeemer binding exists to confirm. USES FaucetDatumV1 follows the W1 sibling convention (CU-017 EscrowDatumV1, CU-039 WithdrawDatumV1) though no backing schema registry exists at base. Header uses the ask's lowercase token list (matches W1 siblings), superseding ABA-02's CamelCase key spelling. Header date corrected to 2026-09-23 at W1 review round 1 (finding C-1): the authoring ask had supplied 2026-09-22, which the round-1 review established is not this artifact's translation date (unit created d22c4a3d6 and ABA-24 rules available only 2026-09-23; SOURCE.md, VERIFICATION.md and coverage.jsonl already record 2026-09-23 for this cell).

## cabol

- outputs_locked_by(vHash): no output-address introspection and no current-validator-hash binding on the locked surface - the exactly-one continuing-output gate (SPV5 first conjunct) is not restated (CBL-25; CU-005 gap precedent).
- outputs_sent_to(senderPkh): the at-least-one payment-output gate (SPV5 second conjunct) needs the same missing output scan - not restated.
- ctx.get_current_input().value: no current-input value binding exists on the surface - the spent faucet UTxO's value is not restated.
- SPV1 (spent faucet-token quantity minus continuing-output quantity == withdrawalAmount): per-asset Value map lookup unreachable without output/value access - not restated.
- SPV2 (first output to sender carries exactly withdrawalAmount faucet tokens): same value-lookup gap - not restated.
- SPV3 (first output to sender carries exactly 1 access token): same value-lookup gap - not restated.
- SPV4 (continuing output's datum is Inline and equals the spent datum): output inline-datum access plus whole-record structural equality (CBL-25 last bullet) - not restated.
- Net acceptance relation (CBL-28): strictly weaker than the source - every source-accepted transaction is accepted, plus any spend of a faucet UTxO whose datum decodes and whose redeemer is Withdraw, regardless of SPV1-SPV5 token movements; posture is rung (a), expressible-subset faithful translation.
- ACCESS_TOKEN_SYMBOL/FAUCET_TOKEN_SYMBOL are '#' empty-ByteArray deployment placeholders in the source; rendered as unreferenced PIC X(28) VALUE SPACES parameters (CBL-30 disclosed-placeholder) - no fabricated value. — R4-P2 (2026-10-13, R2 fix round — this bullet's derivation was missing from the round-1 mesh; derived per lane review): the declared WS-ACCESS-TOKEN-SYMBOL/WS-FAUCET-TOKEN-SYMBOL carriers (.cabol:84-85) are unreferenced — a declared-but-unconsumed parameter adds sidecar obligation, not capability — their only consumers are the recorded gap legs (the SPV value-lookup probes this artifact cannot restate), not the parameter channel. Named residual: dead-consumer (the CU-031 wallet_script_hash class); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Helios .trace(SPVn) labels survive only as banner/comment text; the trace intrinsic has no CABOL counterpart and is not a policy element.
- No parser/build was run by this lane (work-order prohibition); parse verification and the A6 accepted-pending-route diagnostic are the controller's.

Lane uncertainties for the reviewer: Source hash verified this session: `shasum -a 256` printed aff230e8...f2c03, matching the pin. Three judgment calls: (1) lane token: the artifact originally carried the row-based `w1-cc-0207-cabol` token pinned by the work order; W1 review round 1 (F-2, CBL-30(2)) corrected header lane and AUTHOR to the unit-based `w1-cu-207-cabol` matching the coverage.jsonl row, so the deviation no longer stands; (2) the two token symbols are declared but unreferenced: CBL-30(3) forbids leaving source parameters undeclared and datum relocation would change the trust model, so the VALUE SPACES alternative was taken; (3) TxInfo validity-range/signatories are FILLER (CU-084 precedent) because the faucet reads neither. Per the work order I ran no parser/build - parse verification and the A6 accepted-pending-route diagnostic reproduction belong to the controller. Sibling .abas/.pascard files exist in the unit directory from parallel lanes; untouched.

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
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:88-90) used for withdraw_tag/1: authority-sanctioned supplemental forms that no canonical `.clog` (FC00–FC07) uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (dispatch.clog:7) — pending-route with the whole artifact (A6).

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
- Redeemer unrepresented (W1 r1): the single constructor Withdraw (wire position 0) and its payloads senderPkh: PubKeyHash and accessTokenName: ByteArray are all absent — the artifact declares the redeemer unconstrained (`redeemer _`); the withdrawer-supplied payloads could not bind behavior regardless (PAS-15(3)) (trust-model deviation)
- SPV1 (faucet in-minus-out delta == withdrawalAmount) and SPV2 (exact token payment to sender) inexpressible — no current-input value read, no Value/asset-class operations (PAS-15(12)), no subtraction or equality (only >= evidenced, PAS-15(11))
- SPV3 (access token == 1) inexpressible on the same Value grounds; accessTokenName payload unread
- SPV4 inline-datum decode plus datum equality inexpressible — no inline-datum inspection or record equality on this surface
- SPV5 outputs_locked_by(vHash) length==1 and outputs_sent_to(senderPkh) length>=1 inexpressible — no output enumeration, no own-validator output filter, no collection length (PAS-15(6)/(8)); ValuePaidToAtLeast is a lovelace-at-least check, not a token-exact output filter, and was not misused for it
- SPV6 (redeemer.switch, else => false "SPV6: wrong redeemer", faucet.hl:59) dropped — no case dispatch can represent a single-constructor source enum: the surface requires a case action type to declare at least two constructors (PASC-P5-E016, tested v2-surface law, src/pascard/surface_resolve.ml:975-980) and inventing a second constructor would fabricate ABI (PAS-18, A7); under `redeemer _` no redeemer value is rejected, and the surface admits no reject statement (PAS-15(4))
- ACCESS_TOKEN_SYMBOL/FAUCET_TOKEN_SYMBOL empty-ByteArray policy-hash placeholders have no const form (no ByteArray/MintingPolicyHash typed consts); deployment placeholders, values not fabricated
- Trace diagnostics SPV1..SPV6 dropped — no trace or reject-with-message form on this surface; a failed require aborts silently
- Whole source policy sits below the expressive subset, so the artifact is a documented fail-open bare accept; net acceptance relation unconditionally strictly weaker than the source, modulo the recorded 1-field-vs-2-field datum-ABI deviation (uncertainty 3, still unknown) — every source-accepted transaction is accepted, and every transaction the source rejects through SPV1..SPV6 is accepted too
- PAS-19 posture review set (W1 r1): (c) documented fail-open — no higher rung reachable without fabrication: no sanctioned predicate can consume a lone Integer datum field (ValuePaidToAtLeast needs a recipient and the source's recipient is the dropped redeemer payload red.senderPkh, PAS-13 DON'T; a signer or time guard would fabricate policy the source does not have — SignedBy has no datum field to name, StartsAtOrAfter/StartsAfter would invent a time constraint the source lacks, PAS-03 DON'T/A7)
- Companion validator contracts/one-shot.hl (CF-0006262) in the same source tree is outside this artifact's pinned scope (source-path contracts/faucet.hl in header and ledgers) — not translated (review F-9 disclosure)

W1 r1 revision (review verdict REVISE; F-1 option A, F-3, F-4 applied): the unsanctioned one-constructor `type FaucetAction = (Withdraw)` + case dispatch was replaced by PAS-17 shell 3, CU-032-exact, `redeemer _`; header lane id corrected to `w1-cu-207-pascard`. Pre-correction sha256 60c4af853d777d53132ef81aebcc014d18ad3ce471b71f603e39f4a544847a4e; post-revision sha256 eafb20392e3e234d927d9d6da27514c206f0c37a4c28698eb47bb164bdb2cd42 (controller re-records the gate state per review F-2).

Lane uncertainties for the reviewer: 1) (resolved by W1 r1) the one-branch case dispatch was rejected exactly as pre-flagged here — the >=2-constructor law is a tested v2-surface rule; the replacement took the reviewer's option A, the CU-032 shell-3 `redeemer _` shape (reviewer parsed CU-032 EXIT=0); CU-201 is NOT a safe shape precedent — its own artifact fails parse at base (review F-7); use CU-084 (shell 4) or CU-032 (shell 3). 2) (moot after W1 r1) whether the route's typed dispatch rejects foreign-constructor redeemers — the dispatch was removed; SPV6 is a recorded capability gap. 3) Route decode behavior for a source-shaped 2-field datum against the 1-field record is unknown; the net-acceptance claim is modulo this — still disclosed. 4) Parse gate NOT run by the revise lane either (prohibited by the revise ask); the controller owns the re-run — expected `parsed-clean` EXIT=0 per the reviewer's CU-032/CU-084 control parses; the pre-correction `parse-rejected-route-prelock` state and `gate_verdict: OK` (VERIFICATION.md:41, coverage.jsonl) must be reclassified (review F-2: the rejection was a v2-surface resolve-phase arity law, not pre-lock; A6 does not apply, `a6_confirmed: false`). 5) A sibling .abas file was already present in the unit directory (timestamped before my write); untouched per the one-lane-one-artifact interlock.

