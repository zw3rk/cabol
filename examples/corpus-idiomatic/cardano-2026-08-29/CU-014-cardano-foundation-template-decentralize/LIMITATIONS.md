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

- Lane w3d3 (FAITHFUL, 2026-12-08, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact stating BOTH endpoints of the DataParameterizedValidator, selected by the ScriptInfo purpose; the seed TxOutRef (scala:89) is one Data script parameter (r37-batteries/CU-014.params.json). Spending (scala:257-346): the own input is found by the spent out-ref and its script credential is the policy id (scala:264-268; row transfer-ownership-two-own-inputs accepts). findTokenWithPrefix (scala:353-367) takes the first positive-quantity token of the policy with the arm's prefix in value order (rows transfer-ownership-no-i-token, revoke-delegate-input-lacks-delegation-token, revoke-attribute-input-lacks-attribute-token, transfer-ownership-first-i-token-taken reject; rows transfer-ownership-input-two-tokens, transfer-ownership-input-i-token-quantity-two, transfer-ownership-first-i-token-returned accept). TransferOwnership (scala:271-307) needs the datum, both signatures and the output at identityOutIndex at the policy credential with one identity token and the new owner's inline datum (rows transfer-ownership-valid, transfer-ownership-extra-signers, transfer-ownership-output-index-second, transfer-ownership-second-script-output, transfer-ownership-output-extra-token, transfer-ownership-output-at-staked-script-address accept; rows transfer-ownership-owner-unsigned, transfer-ownership-new-owner-unsigned, transfer-ownership-token-not-returned, transfer-ownership-datum-owner-mismatch, transfer-ownership-output-quantity-two, transfer-ownership-output-at-key-address, transfer-ownership-output-datum-hash, transfer-ownership-output-index-out-of-range, transfer-ownership-datumless reject). RevokeDelegate and RevokeAttribute (scala:309-344) need the datum, the identity owner from the first reference input holding the identity token (scala:370-384), the owner signature and a burn of -1 (rows revoke-delegate-valid, revoke-delegate-first-identity-ref-owner-signs, revoke-attribute-valid accept; rows revoke-delegate-not-owner-signed, revoke-delegate-not-burned, revoke-delegate-no-identity-ref, revoke-delegate-first-identity-ref-wins, revoke-attribute-not-owner-signed, revoke-attribute-not-burned reject). Minting (scala:84-253): CreateIdentity (scala:87-116; rows mint-create-identity-valid, mint-create-identity-seed-at-second-index accept; rows mint-create-identity-seed-not-spent, mint-create-identity-output-at-key-address, mint-create-identity-mint-extra-token reject), AddDelegate (scala:118-171; rows mint-add-delegate-valid, mint-add-delegate-self-delegation accept; rows mint-add-delegate-owner-unsigned, mint-add-delegate-wrong-token-name, mint-add-delegate-ref-datum-hash reject), PublishAttribute (scala:173-244; rows mint-publish-attribute-valid, mint-publish-attribute-start-eq-valid-from, mint-publish-attribute-end-eq-valid-until accept; rows mint-publish-attribute-start-before-valid-from, mint-publish-attribute-end-after-valid-until, mint-publish-attribute-unbounded-upper, mint-publish-attribute-delegate-unsigned reject) and Burn (scala:246-251; rows mint-burn-valid, mint-burn-other-policy-ignored accept; row mint-burn-positive-quantity rejects). Unknown tags and bare integer redeemers reject (rows spend-redeemer-unknown-tag, mint-redeemer-unknown-tag, spend-redeemer-bare-int, mint-redeemer-bare-int). Battery r37-batteries/CU-014.json: CLAIM-VERIFIED FAITHFUL, 109 rows (29 accepts, 80 rejects), default and -O1, pinned pluc.
- Disclosed out-of-battery corners (lane w3d3): (1) the Scalus derived FromData and the DataParameterizedValidator default for the other purposes are not in the pinned file, so datums and redeemers decode strictly and no row asserts extra-field or wrong-tag datum corners or the rewarding, certifying, voting and proposing purposes (they reject). (2) tx.getValidityStartTime is a Scalus library call: the artifact reads the raw finite lower bound (closure ignored, non-finite rejects) and no row sits on an unbounded or open lower bound. (3) A fold over a map visits entries last to first, so the first-in-value-order token is the last qualifying assignment; rows transfer-ownership-first-i-token-taken and transfer-ownership-first-i-token-returned pin it. (4) Error strings are not carried. (5) The own input is the first input with the spent out-ref.
- (retired form, superseded w3d3) Lane l88 r27 (batch B2, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: Fail-open (guard-free revoke arms; owner-signed drains); located refusal, no artifact ships
- (retired form, superseded w3d3) Transfer arm keeps owner-sig and adds TransferReturnsTokenWithNewOwnerDatum: new-owner sig, identity token returned to script with new-owner datum (DecentralizedIdentityValidator.scala:271-307).
- (retired form, superseded w3d3) RevokeDelegate arm honest guard RevokeDelegateBurnsTokenByOwnerSig: owner-via-reference-inputs, delegation-token burn (DecentralizedIdentityValidator.scala:309-326).
- (retired form, superseded w3d3) RevokeAttribute arm honest guard RevokeAttributeBurnsTokenByOwnerSig (DecentralizedIdentityValidator.scala:328-337).
- (retired form, superseded w3d3) Battery refs: CU-014.prefail.json (fail-open/vacuous proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-014.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded w3d3) Minting-policy half entirely unmapped (CreateIdentity one-shot seed spend of the parameterized TxOutRef, AddDelegate, PublishAttribute, Burn): single-purpose artifact keeps the spending redeemer ABI; disclosed alternative subject per PAS-20 — a reviewer could prefer the minting half
- (retired form, superseded w3d3) blake2b_224 token-name derivation and the i/d/a prefix scheme inexpressible: only evidenced hash form is the redeemer Sha256 predicate (PAS-13 DON'T names blake2b); no byte-string concatenation or prefix scan (PAS-15(11)) [CAP:HASH-BLAKE] [CAP:CONCAT]
- (retired form, superseded w3d3) TransferOwnership new-owner countersignature (redeemer payload newOwnerPkh) dropped: the payload has a constructor-payload carrier on this surface, but the countersignature over it stays unspelled; leg strictly weaker — accepts owner-signed transfers the source rejects
- (retired form, superseded w3d3) TransferOwnership i-token-carry check on the spent input (findTokenWithPrefix) inexpressible: no value/token inspection (PAS-15(12)) or collection iteration (PAS-15(6)) [CAP:MINT]
- (retired form, superseded w3d3) TransferOwnership return-to-script-address output check at redeemer index identityOutIndex inexpressible: manual output scans forbidden (PAS-12), address/credential inspection unexercised (PAS-15(10)); the identity token need not stay script-locked [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) TransferOwnership updated-inline-datum check (newDatum.ownerPkh === newOwnerPkh) inexpressible: continuing-output datum inspection unexpressible (PAS-12/PAS-15(8)) [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) RevokeDelegate/RevokeAttribute branches are bare accept, documented fail-open: identity-owner signature located via reference inputs (findIdentityOwner) and the exact -1 burn are both inexpressible; a revoke spend need not burn, so the delegation/attribute token survives and the UTXO moves freely [CAP:REF-INPUT] [CAP:MINT]
- (retired form, superseded w3d3) DelegationDatum (5 fields) and AttributeDatum (3 fields) undeclarable: ByteString-dominated field types not evidenced (PAS-04/PAS-15(10)); one datum record per program renders only IdentityDatum
- (retired form, superseded w3d3) Datum field rename ownerPkh -> owner (camelCase to lowercase, PAS-14): wire shape unchanged, single field at Constr-0 position 0, ABI unchanged — naming only
- (retired form, superseded w3d3) Delegation validity window (tx range within validFrom/validUntil, source :204-211) unmapped with the minting half; the upper fence takes the EndsBefore spelling on this surface
- (retired form, superseded w3d3) Source signatories.exists membership rendered as SignedBy, the surface's only evidenced signer form (PAS-08); non-transferability of delegation/attribute tokens (script-address-only holding) not restatable on this surface
- (retired form, superseded w3d3) Off-chain fullstack driver code and Scalus derives/imports untranslated: no host-language code (A7)
- (retired form, superseded w3d3) Net acceptance relation vs the source: strictly weaker on every branch — every source-accepted identity-datum spend is accepted, plus owner-signed transfers without countersignature/token/return checks and all revoke spends
- (retired form, superseded w3d3) Parse gate not run by this lane (forbidden by the ask; controller-owned verification): shell-1 route-register forms expected to parse, unverified here

(retired form, superseded w3d3) Lane uncertainties for the reviewer: Parse gate not executed: the ask forbids parsers/builds (controller verifies); the artifact uses only PAS-17 shell-1 route-register forms the style guide expects to parse. Purpose choice disclosed: source has both purposes; kept spending following CU-005/CU-006 (same repo, same dual-purpose DataParameterizedValidator shape), and the parallel adabasic sibling artifact already in this unit directory also declares purpose: spending (read-only check). Program name derived mechanically from the unit slug per PAS-14/CU-006 precedent; the ask pinned no name. Revoke branches never touch Datum, so they impose no datum shape check — strictly fail-open, no accidental fail-closure. An .abas artifact from the sibling lane pre-exists in the directory; untouched per interlock I-6.
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(owner); 3-arm constr dispatch. Verdict battery pairs-3.json CU-014 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.

## adabasic

- Wave 3d-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Identity MULTI CONTEXT Ctx`: `CASE SPENDING` and `CASE MINTING` arms over the shared `Cardano_ir` lowering). The original DecentralizedIdentityValidator.scala is a DataParameterizedValidator: one script is both the minting policy (DecentralizedIdentityValidator.scala:84-253) and the spending validator (:257-346), and the spend leg reads its own script hash as the policy id (:264-268). The v0.1.0 disclosure (the minting leg belongs to a different purpose) is retired: both legs are in the artifact and every other purpose rejects (the source defines only mint and spend).
- Parameter: the source `param` (the one-shot seed `TxOutRef`, :89) is the `PARAMETER SeedTxId AS ByteString` / `PARAMETER SeedIdx AS Integer` pair applied from the `--params` sidecar (SUB-PARAM-1); CreateIdentity compares `IN_TXID`/`IN_INDEX` of the input at `seedIndex`.
- Mint leg (`Ctx.Subject` is the policy): CreateIdentity (:87-116) needs the seed input at `seedIndex`, an output at `identityOutIndex` with an inline `IdentityDatum` at the script, the first positive `i`-prefixed token of that output minted once and nothing else minted under the policy. AddDelegate (:118-171) needs the reference input's inline `IdentityDatum` owner to sign, the delegation output at the script with an inline `DelegationDatum` for the identity token (the first positive `i` token of the reference input), the recomputed token `d ++ blake2b_224(identityTn ++ delegatePkh)` minted once, held by the output and alone minted. PublishAttribute (:173-244) needs the delegation reference input (inline `DelegationDatum` at the script holding its recomputed delegation token), the delegate's signature, the raw validity interval inside `[validFrom, validUntil]`, and the attribute output (inline `AttributeDatum` for the same identity holding the recomputed token `a ++ blake2b_224(identityTn ++ key)`, minted once and alone). Burn (:246-251) needs every quantity minted under the policy to be negative; with nothing minted it accepts (`forall` over an empty token map).
- Spend leg: the own input's script hash is the policy (`Ctx.OwnScriptHash`); the datum is the script-info datum and is required (:273, :312, :329). The leg token is the first positive token under the policy whose name starts with `i`, `d` or `a` (findTokenWithPrefix, :353-367, a fold over the decoded nested value map with a `SLICE` prefix test). TransferOwnership (:271-307): the current owner and the new owner sign; the output at `identityOutIndex` (a `FOR EACH ... AT` position) sits at the policy script with quantity 1 of the identity token and an inline `IdentityDatum` naming the new owner. RevokeDelegate and RevokeAttribute (:309-344): the identity owner, taken from the first reference input holding the identity token with an inline `IdentityDatum` (findIdentityOwner, :370-384), signs, and the mint sums to -1 for the leg token.
- Validity window: `tx.getValidityStartTime` (:205) is scalus-core `v3/Contexts.scala:1175-1177` at scalus ea3f939bdc3beb9e7390b4609c46420d3a53c8e6, which returns 0 for a non-finite lower bound; the artifact reproduces it (rows `publish attribute: no lower bound, validFrom 0` accepts, `validFrom 500` rejects). The upper bound must be finite (:208-211). The template's own scalus pin is not part of the fetched bytes, so the library semantics (`getValidityStartTime`, `Value.quantityOf` and `Value.tokens`, an absent policy is an empty token map) are read from that scalus checkout.
- Decoding: datums, redeemers and the validity interval decode strictly (FAM-2); keys are ByteStrings, as the source's PubKeyHash wraps an unchecked ByteString. Ledger-impossible value shapes are not measured.
- Result: 83-row wire battery with the approved pluc at default and -O1 (17 accept/accept, 66 reject/reject, 0 disclosed). Class FAITHFUL. No on-chain size or execution-unit claim is made here.

## karda

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[`data; SpendAction; spend]`. The source is one DataParameterizedValidator hosting a minting policy (:84-253) and a spending validator (:257-346); one Karda script has one purpose, so the artifact states the spending endpoint only. The datum is taken as `data and each arm decodes its own record (IdentityDatum, DelegationDatum, AttributeDatum), as the source's d.getOrFail(..).to[..] does. The v0.1.0 route (E2905 refusal) no longer exists; this artifact replaces it.
- RevokeDelegate (:309-326) and RevokeAttribute (:328-344) are decided: the spent input holds the datum-derived token ("d" ++ blake2b_224(identityTn ++ delegatePkh), "a" ++ blake2b_224(identityTn ++ key), :71-80), the identity owner is read from the unique reference input holding the identity token (:370-384) and signed, and the same token is burned (-1). TransferOwnership (:271-307) fails closed: its identity token name is found by scanning the input's value for the prefix "i" (:353-367) and the surface cannot enumerate a Value.
- Net acceptance relation: 25-row original-shaped battery, 7 original accepts, 18 original rejects, 21 MATCH + 4 disclosed DIFFs. Claim: PARTIAL.

Disclosed DIFFs (all fail-closed): transfer-ownership-valid is accepted by the source and rejected by the artifact (TransferOwnership is not decided). revoke-delegate-two-own-inputs is accepted by the source (the spent input is located by its reference) and rejected by the artifact (it needs exactly one own-script input). revoke-delegate-other-d-token is accepted by the source (it burns whichever d-prefixed token the input holds) and rejected by the artifact (it burns the datum-derived token). mint-endpoint-burn is accepted by the source's minting endpoint and rejected by the spending-only artifact.

Off-wire datum shapes (the wire type is AttributeDatum `Constr 0 [B, B, B]`; the spend handler decodes a different record per action): the datum `Constr 0 [B, B, I, I, B]` (DelegationDatum, extra-field relative to the wire) is decided on both sides with matching verdicts on the RevokeDelegate accept and reject rows, and the two rows revoke-delegate-two-own-inputs and revoke-delegate-other-d-token are rejected by the artifact while the source accepts them (fail-closed reject DIFFs). The datum `Constr 0 [B]` (IdentityDatum, fewer-field relative to the wire) is rejected on both sides in the three TransferOwnership reject rows (verdicts match), and the row transfer-ownership-valid is rejected by the artifact while the source accepts it (fail-closed reject DIFF).

- Not exercised by the battery: an input holding several d- or a- prefixed tokens at once, where the source takes the first and the artifact the datum-derived token; and several reference inputs holding the identity token, where the source takes the first and the artifact rejects.
- The datum decode is strict (family rule); extra-field or wrong-tag datums are not probed here.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
