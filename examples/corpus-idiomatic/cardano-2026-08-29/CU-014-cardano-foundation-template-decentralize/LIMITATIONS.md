# LIMITATIONS — CU-014-cardano-foundation-template-decentralize

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Mint purpose dropped at the LINKAGE boundary (LD-C3, one ScriptInfo constructor): all four MintAction arms (CreateIdentity/AddDelegate/PublishAttribute/Burn, source 84-253) are not restated; minting invocations reject at boundary decode.
- One-shot seed TxOutRef validator parameter (source 88-91) inexpressible — no validator-parameter construct; unused by the spending arm.
- policyId derivation from the spent input's script credential (source 264-268) inexpressible — no address/credential introspection.
- findTokenWithPrefix value/token-name prefix scan (source 353-367) inexpressible; the 'i'-token-on-input leg of TransferOwnership is not restated.
- TransferOwnership output legs (source 292-307): script-address return, quantity-1 token continuity, and new inline datum ownerPkh = newOwnerPkh inexpressible — arm is weaker than source (net relation stated in banner per CBL-28).
- RevokeDelegate fail-closed (CBL-28b): owner authority via findIdentityOwner reference-input scan (source 315, 370-384) and burn -1 (source 323-326) inexpressible; arm rejects all — stronger than source. — R5 narrowing: the reference-input fold CALL "sum-reference-input-value-of-asset" EXISTS, so the scan gap is honestly the nth positional read CALL "value-of-nth-reference-input-asset" (Unknown function; probe CAP-01), not the absence of every reference-input probe. — R6: shipping the nth scan alone would NOT close the arm — the policyId-from-script-credential, token prefix/quantity checks, output datum access, and the seed parameter stay unexpressed.
- RevokeAttribute fail-closed (CBL-28b): same reference-input authority and burn -1 (source 333-344) inexpressible; arm rejects all — stronger than source.
- Delegation validity window (getValidityStartTime >= validFrom, finite raw upper <= validUntil, source 205-211) dropped with the mint arm; CBL-27 readings pinned in banner (IS AT OR AFTER / IS BEFORE families) with scalus snapshot citations.
- blake2b_224 delegation/attribute token-name derivation (source 76, 80) dropped with the mint arm; no CALL spelling invented.
- Self-delegation intentionally allowed by source (source 152-155) — policy intent documented in banner, dropped with the mint arm.
- Delegation/attribute datum shapes (Constr 0; 5 and 3 fields) declared only in the banner — no attested LINKAGE spelling types a redeemer-selected three-way datum payload; dispatched via EVALUATE MATCHING binds.

Lane uncertainties for the reviewer: 1) WHEN CONSTR bind arity strictness unverified: a delegation datum (Constr 0, 5 fields) meeting arm 0's 1-field bind either rejects at unwrap (matching the source's decode failure) or binds field 0 and proceeds — flagged in the banner for the reviewer. 2) SPEND-DATUM composes OPTIONAL with plain USAGE DATA (no TAG): LOCK composes TAG 0 + OPTIONAL and LD-C3 calls OPTIONAL an independent clause, but the tagless form is not attested verbatim — flagged for review. 3) VALIDATE SIGNATURE uses the FC05 bare form on WS bind targets (the locked qualified form needs an OF-chain to a LINKAGE field). 4) Redeemer field 0 assumed to decode as 28 bytes into PIC X(28). 5) Parse gate NOT run (lane law: no parsers/builds; controller owns the gate).

## pascard
- Lane l88 r27 (batch B2, verified centrally):
- RECORDED GAP: Fail-open (guard-free revoke arms; owner-signed drains); located refusal, no artifact ships
- Transfer arm keeps owner-sig and adds TransferReturnsTokenWithNewOwnerDatum: new-owner sig, identity token returned to script with new-owner datum (DecentralizedIdentityValidator.scala:271-307).
- RevokeDelegate arm honest guard RevokeDelegateBurnsTokenByOwnerSig: owner-via-reference-inputs, delegation-token burn (DecentralizedIdentityValidator.scala:309-326).
- RevokeAttribute arm honest guard RevokeAttributeBurnsTokenByOwnerSig (DecentralizedIdentityValidator.scala:328-337).
- Battery refs: CU-014.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-014.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Minting-policy half entirely unmapped (CreateIdentity one-shot seed spend of the parameterized TxOutRef, AddDelegate, PublishAttribute, Burn): single-purpose artifact keeps the spending redeemer ABI; disclosed alternative subject per PAS-20 — a reviewer could prefer the minting half
- blake2b_224 token-name derivation and the i/d/a prefix scheme inexpressible: only evidenced hash form is the redeemer Sha256 predicate (PAS-13 DON'T names blake2b); no byte-string concatenation or prefix scan (PAS-15(11)) [CAP:HASH-BLAKE] [CAP:CONCAT]
- TransferOwnership new-owner countersignature (redeemer payload newOwnerPkh) dropped: the payload has a constructor-payload carrier on this surface, but the countersignature over it stays unspelled; leg strictly weaker — accepts owner-signed transfers the source rejects
- TransferOwnership i-token-carry check on the spent input (findTokenWithPrefix) inexpressible: no value/token inspection (PAS-15(12)) or collection iteration (PAS-15(6)) [CAP:MINT]
- TransferOwnership return-to-script-address output check at redeemer index identityOutIndex inexpressible: manual output scans forbidden (PAS-12), address/credential inspection unexercised (PAS-15(10)); the identity token need not stay script-locked [CAP:OUTPUT-SCAN]
- TransferOwnership updated-inline-datum check (newDatum.ownerPkh === newOwnerPkh) inexpressible: continuing-output datum inspection unexpressible (PAS-12/PAS-15(8)) [CAP:OUTPUT-SCAN]
- RevokeDelegate/RevokeAttribute branches are bare accept, documented fail-open: identity-owner signature located via reference inputs (findIdentityOwner) and the exact -1 burn are both inexpressible; a revoke spend need not burn, so the delegation/attribute token survives and the UTXO moves freely [CAP:REF-INPUT] [CAP:MINT]
- DelegationDatum (5 fields) and AttributeDatum (3 fields) undeclarable: ByteString-dominated field types not evidenced (PAS-04/PAS-15(10)); one datum record per program renders only IdentityDatum
- Datum field rename ownerPkh -> owner (camelCase to lowercase, PAS-14): wire shape unchanged, single field at Constr-0 position 0, ABI unchanged — naming only
- Delegation validity window (tx range within validFrom/validUntil, source :204-211) unmapped with the minting half; the upper fence takes the EndsBefore spelling on this surface
- Source signatories.exists membership rendered as SignedBy, the surface's only evidenced signer form (PAS-08); non-transferability of delegation/attribute tokens (script-address-only holding) not restatable on this surface
- Off-chain fullstack driver code and Scalus derives/imports untranslated: no host-language code (A7)
- Net acceptance relation vs the source: strictly weaker on every branch — every source-accepted identity-datum spend is accepted, plus owner-signed transfers without countersignature/token/return checks and all revoke spends
- Parse gate not run by this lane (forbidden by the ask; controller-owned verification): shell-1 route-register forms expected to parse, unverified here

Lane uncertainties for the reviewer: Parse gate not executed: the ask forbids parsers/builds (controller verifies); the artifact uses only PAS-17 shell-1 route-register forms the style guide expects to parse. Purpose choice disclosed: source has both purposes; kept spending following CU-005/CU-006 (same repo, same dual-purpose DataParameterizedValidator shape), and the parallel adabasic sibling artifact already in this unit directory also declares purpose: spending (read-only check). Program name derived mechanically from the unit slug per PAS-14/CU-006 precedent; the ask pinned no name. Revoke branches never touch Datum, so they impose no datum shape check — strictly fail-open, no accidental fail-closure. An .abas artifact from the sibling lane pre-exists in the directory; untouched per interlock I-6.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-3.json CU-014 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.

## adabasic

- Mint entry unrendered (MINTING CONTEXT validators spell and evaluate on this surface, probe ABA-20-minting-own.abas): mint() (:84-253) with CreateIdentity (:87-116), AddDelegate (:118-171), PublishAttribute (:173-244) and Burn (:246-251) has no artifact in this file.
- PublishAttribute's delegation window (:204-211) also needs the finite validity upper bound (:208-210); full-interval access has no locked spelling (ABA-20) — doubly inexpressible beyond the purpose gap.
- Token-name construction "i"/"d"/"a" ++ blake2b_224 (:68-80) needs bytestring concatenation and a crypto builtin — both unattested (ABA-20).
- TransferOwnership new-owner signature (:285-289) inexpressible: redeemer payload binding beyond LD-A4 constructor selection is unattested (ABA-20).
- TransferOwnership remaining legs — token lookup (:276-277), output-at-index (:292), own-address (:293-296), returned-token quantity (:298-301), inline new datum (:303-305), datum-reflects-new-owner (:307) — need output/value/iteration access (ABA-13/ABA-20); arm fails closed after the one kept leg (ABA-22 rung b).
- RevokeDelegate legs — token lookup (:311), reference-input owner scan (:315, :370-384), owner signature (:317-320), exact -1 burn (:323-326) — all inexpressible; REJECT fail-closed. (probe ABA-08-ctx-inputs.abas)
- RevokeAttribute legs (:330, :333, :341-344) same shape as RevokeDelegate; REJECT fail-closed.
- findTokenWithPrefix (:353-367) and findIdentityOwner (:370-384) need map/list iteration and value access (ABA-13).
- Three datum shapes share one script address; the single sanctioned typed decode spells IdentityDatum, so delegation-/attribute-datum runs reject at the DIM (instance/trust-model disclosure, CU-012 pattern).
- USES IdentityDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern; no schema products resolve at this base); DelegationDatum/AttributeDatum exist in comments only.
- Net acceptance relation: the artifact rejects every spend; the source accepts well-formed owner+new-owner-signed transfers and owner-signed revocations with reference inputs and exact burns — the artifact is strictly stronger (fail-closed).
- No ABA-21 helper mapping was needed: the rendered spend entry has no validity-range comparison; the source's only fences ride the unrendered mint entry.

Lane uncertainties for the reviewer: purpose: records 'spending' — the rendered entry — while the source is a combined minting+spending DataParameterizedValidator; the mint entry is disclosed as a capability gap (CU-012 precedent for the same repo's combined Scalus validators). DIM-forces-IdentityDatum follows CU-012's multi-datum disclosure; a DIM-less reject-all ladder was considered and rejected because it would drop the datum-presence/shape check the source enforces. The parse route (dune exec adabasic -- parse) was NOT run: the work order forbids parsers/builds; verification is controller-owned, and the A5/A6 accepted-pending-route protocol applies to any locked form the pre-lock route rejects. Reviewer is queued; nothing here is self-accepted.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-014-cardano-foundation-template-decentralize.abas:90:27 (ledger diagnostic; r29 B4 record).

## karda

- Minting endpoint mint() (:84-253) wholly unmapped: a minting combinator is sanctioned since KRD-27 (R3-MK lane, merged 2026-10-08); the endpoint stays unmapped (recorded gap stands), kept as contract-not-code per the CU-084/CU-201 disposition; artifact purpose stays the source's spending endpoint — re-derivation against the landed boundary is open, not pursued in this lane.
- DataParameterizedValidator seed-TxOutRef parameter (:89-91) unmapped with the mint endpoint (only mint reads it; no KRD-19(3) datum relocation arises). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- SpendAction dispatch (:45-49, :270) unreachable: locked policy ABI is [tx;datum] only, no redeemer view (KRD-15(4)); TransferOwnership/RevokeDelegate/RevokeAttribute arms cannot be selected.
- TransferOwnership new-owner countersignature (:285-289) inexpressible: newOwnerPkh is redeemer payload.
- TransferOwnership token-return legs (:292-307) inexpressible: output-at-index, value quantityOf and output inline-datum decode are unsanctioned views (KRD-15(5)/(6)).
- findTokenWithPrefix 'i'/'d'/'a' token-name recovery (:353-367) inexpressible: no Value-to-token-map traversal view. — R4BS fix round 2 (2026-10-13): the byte-prefix part is spellable now (bytes[`slice(datum`asset_name; 0; 1)] = "i" checks green, KRD-34 proposal); the Value-to-token-map traversal gap stands (tx`mint and tx`outputs refuse KARD-E2827). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- findIdentityOwner reference-input owner lookup (:370-384) inexpressible: no referenceInputs view (KRD-15(6)).
- Exact -1 burn checks (:322-326, :340-344) and Burn's all-quantities-negative rule (:246-251) inexpressible: no tx.mint view.
- Delegation validity window (:204-211) rides the unmapped mint endpoint; the finite-upper-bound fence has no sanctioned TxInfo view even as spelling; the >= lower fence would keep >= under KRD-16 were it reachable.
- blake2b_224 delegation/attribute token-name derivation (:76, :80) has no sanctioned view.
- DelegationDatum (:19-26) and AttributeDatum (:29-34) have no attested constrType spelling for their ByteString fields — named in comments only; such runs reject at the datum boundary (combinator fixes one datum type).
- Posture KRD-17(b) fail-closed: policy body 0b admits nothing; net acceptance relation against the source is strictly stronger (accepts nothing the source accepts, nothing it rejects).
- Syntax route not run (ask forbids builds/parsers; controller verifies): accepted-pending-route class per the style guide verification note.

Lane uncertainties for the reviewer: 1. Datum-module stand-in: imports:`PlutusV3`IdentityDatumV1; follows the fixture VestingDatumV1 / twin CU-013 IdentityDatumV1 pattern (no module products resolve at base commit); note CU-013's IdentityDatum has two fields (owner, delegates) while this unit's has one (ownerPkh) — controller should reconcile per-unit module bodies at integration. 2. A reviewer could prefer no-export (CU-201) over exporting an IdentityDatum-typed reject-all entry; I followed the unit siblings (PasCard, AdaBasic) and twin CU-013, which all export a spending entry typed by the identity datum. 3. PasCard's header disclosed the minting half as an alternative row subject; I kept spending (as both siblings did) since it is the expressible endpoint. 4. Syntax route not run (ask forbids builds/parsers; controller verifies); artifact is accepted-pending-route class per the style guide verification note.

## cardalog

- No minting-purpose head constructor is attested, so all four mint legs fail-closed (CLG-17(b)): source conditionally accepts them, artifact accepts none (stronger on those legs).
- CreateIdentity one-shot seed check (source 89-91) requires the validator TxOutRef parameter (CLG-19.3: no call site, no deployment fact fabricated) and tx-inputs indexing — no relation for either.
- CreateIdentity output checks (script credential, inline datum, quantity===1, tokens.size===1, source 94-116) — no output-shape or mint-field relation.
- AddDelegate owner signature (source 126-129) reads a reference-input datum — no reference-input relation; leg fail-closed.
- AddDelegate delegation mint/output checks (source 136-171) — value/mint-field gapped.
- PublishAttribute delegate signature and delegation-token-holding check (source 175-202) — reference-input/value gapped; leg fail-closed.
- PublishAttribute validity fences (source 204-211): validFrom bound unreachable (rides in the ref-input datum); validUntil fence has no upper-bound validity relation (CLG-16 mirror reading unspellable).
- Burn forall-negative mint check (source 246-251) — unexposed tx mint field plus forall/2 excluded (CLG-15).
- RevokeDelegate/RevokeAttribute fail-closed: findIdentityOwner reference-input lookup (source 370-384), input prefix scan (311/330), burn===-1 (322-326/340-344) all gapped; a shape+tag clause would accept unsigned revocations.
- TransferOwnership: new-owner countersignature (source 285-289) rides in redeemer payload — no redeemer-payload relation.
- TransferOwnership: i-prefix token scan on the spent input (source 276-277) — no value/token-map relation.
- TransferOwnership: return-to-script output at identityOutIndex holding the token (source 292-301) — no output/address/index relation.
- TransferOwnership: new inline datum ownerPkh===newOwnerPkh (source 303-307) — output datum unreachable.
- Token-name builders ("i"/"d"/"a" ++ blake2b_224, source 68-80) have no Horn spelling — not translated as code, only cited.
- tx_redeemer_constr/1 tag dispatch is pre-lock surface — pending-route (CLG-15).
- Datum schema modules are named locked-surface imports but not resolvable products at the base commit — accepted-pending-route per A6.
- Three same-kind datum-module imports extrapolate the attested single-schema-module import pattern (fixture vesting_datum_v1; CU-112/CU-117 vesting_params_v1) — unattested as a triple, disclosed in header.
- Net acceptance relation is STRICTLY STRONGER than the source r32 (narrowing; transfer leg dropped, all other legs fail-closed) — stated in header per CLG-17; no semantic-equivalence claimed.

Lane uncertainties for the reviewer: 1. purpose token divergence: the pascard/abas siblings of this unit wrote "purpose: spending" with the minting half unmapped; I kept "minting+spending" per the four cardalog dual-purpose precedents — the controller may want to reconcile the unit's purpose tokens across languages. 2. Posture: I ruled fail-closed for the mint legs rather than CU-201's _ScriptInfo widening, because the overlapping tag spaces would let _ScriptInfo heads accept spending contexts under guard-free mint policies; the reasoning is in the header for the reviewer to confirm or overturn. 3. The three-datum-module import extrapolates the attested single-schema-module import pattern (fixture vesting_datum_v1; CU-112/CU-117 vesting_params_v1); a triple import is unattested. 4. The locked-surface check route was NOT run (lanes may not build/parse; controller verifies) — artifact is accepted-pending-route per A6; my checks were grep-level only.


## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #6: - RevokeDelegate fail-closed (CBL-28b): owner authority via findIdentityOwner reference-input scan (source 315, 370-384) and burn -1 (source 323-326) inexpressible; arm rejects all — stronger than source.
- cabol #7: - RevokeAttribute fail-closed (CBL-28b): same reference-input authority and burn -1 (source 333-344) inexpressible; arm rejects all — stronger than source.
- pascard #7: - RevokeDelegate/RevokeAttribute branches are bare accept, documented fail-open: identity-owner signature located via reference inputs (findIdentityOwner) and the exact -1 burn are both inexpressible; a revoke spend need not burn, so the delegation/attribute token survives and the UTXO moves freely
- adabasic #6: - RevokeDelegate legs — token lookup (:311), reference-input owner scan (:315, :370-384), owner signature (:317-320), exact -1 burn (:323-326) — all inexpressible; REJECT fail-closed.
- adabasic #11: - Net acceptance relation: the artifact accepts no spends; the source accepts well-formed owner+new-owner-signed transfers and owner-signed revocations with reference inputs and exact burns — the artifact is strictly stronger (fail-closed).
- karda #7: - findIdentityOwner reference-input owner lookup (:370-384) inexpressible: no referenceInputs view (KRD-15(6)).
- cardalog #4: - AddDelegate owner signature (source 126-129) reads a reference-input datum — no reference-input relation; leg fail-closed.
- cardalog #6: - PublishAttribute delegate signature and delegation-token-holding check (source 175-202) — reference-input/value gapped; leg fail-closed.
- cardalog #9: - RevokeDelegate/RevokeAttribute fail-closed: findIdentityOwner reference-input lookup (source 370-384), input prefix scan (311/330), burn===-1 (322-326/340-344) all gapped; a shape+tag clause would accept unsigned revocations.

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

## r31 (lane 94 r31, B5)
- Class: PARTIAL (was RECORDED-GAP E3102), rows=10 accepts=1/1 rejects=5/9 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-014-cardano-foundation-template-decentralize_battery.py (verify 10-row table).
- Change: sibling identity/delegation/attribute datum modules installed (E3102 retired); honest TransferOwnership leg exact; Revoke + all mint legs fail-closed.
- Disclosure: 4 over-accepts (countersig, token-carry, datum-update, payload-blind tag). CAP-DATUM-SCHEMA-MODULE + CAP-SIGNER-TYPED-DATUM-FIELD retired.

## r32 (lane 94, review r31 B2/B5)
- Class: PARTIAL (was PARTIAL with 4 disclosed + 8 undisclosed over-accepts), rows=10 accepts=0/1 rejects=9/9 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-014-cardano-foundation-template-decentralize_battery.py (verify 10-row table).
- Change: the r31 "honest TransferOwnership leg exact" claim is WITHDRAWN (reviewer's 22-row probe: 12 over-accept rows, only 4 disclosed). The leg is dropped (CU-214 posture): transfer_ownership_tag/1 keeps its tag fact, no clause selects any tag, so the entry predicate rejects every context (CLG-17(b) fail-closed, compiler warning). Sibling datum modules stay (no E3102); Revoke + all mint legs still fail-closed.
- Disclosure: honest TransferOwnership accepts are disclosed under-accepts (row 1); countersig, token-carry, datum-update and payload-blind tag classes now both-reject. Zero over-accept rows.
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the TransferOwnership/RevokeDelegate/RevokeAttribute owner-dispatch, reference-input and burn legs need traversal the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-014-cardano-foundation-template-decentralize.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-014-cardano-foundation-template-decentralize.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 TransferOwnershipRotatesIdentity).
