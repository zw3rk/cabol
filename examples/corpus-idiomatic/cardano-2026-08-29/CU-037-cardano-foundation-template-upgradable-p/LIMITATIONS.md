# LIMITATIONS — CU-037-cardano-foundation-template-upgradable-p

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-037-cardano-foundation-template-upgradable-p.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-037-cardano-foundation-template-upgradable-p.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-20-minting-own.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20).

## cabol

- Mint handler absent: one tagged LINKAGE declares only SPENDING-INFO TAG 1 (LD-C3), so INIT/MINT reject at boundary decode; INIT's seed-consumption bootstrap and MINT's guards (proxy.ak 67-146) are not restated.
- SPEND arm fail-closed (CBL-28 rung b): the pointed-logic withdrawal delegation (proxy.ak 265-273) has an attested Script-credential membership spelling (split LIST-DATA/CONSTR-DATA MOVEs build the Script Credential Constr for `count-tx-withdrawals-at-credential` — demonstrated by the lane 53 r3 focused review's closed_docs credential probe, correcting the r2 "no construction" claim); the full delegation arm is unbuilt, so it stays rung b. Net stronger than source — SPEND accepts nothing.
- UPDATE arm fail-closed (lane 53 r2, CBL-28 rung b): state-token presence (186-187), the continuing output with rotated inline datum (195-226), and the new-owner opt-in (231-234) have attested constructs (lane 53 r2 outref/output/datum walks plus the sha3 name derivation below) but the full arm is unbuilt, so the arm rejects (`REJECT BECAUSE "UPDATE CHECKS CANNOT BE VERIFIED"`); lane vector CU-037.mismatch-tag1 (owner-signed update, empty outputs; source requires continuing output with rotated datum) now rejects. Net on UPDATE: strictly stronger than source.
- Validator parameter utxo_ref not relocated (build deferred): its only use is the state-token name sha3_256(txid ++ int.to_string(index)) (proxy.ak 55-61), which lane 53 r2 proves expressible by execution — `CALL "sha3_256"` correct vs hashlib (probe PK), COMPUTE MOD/DIV decimal split (Q1/Q2), cons-bytestring digit prepend over an empty start (Q4R/Q5R); scratch probes under T/fidelity/r2 (sha3probe.cabol, sha3PK.arg).
- Spent-input self-credential check (proxy.ak 166, expect Script(policy_id) = payment_credential) not restated in this unbuilt arm — data-constr address reads plus the outref walk (CU-017/CU-028 idioms) attest the form; implicit in the spending boundary's on-chain role meanwhile.
- Core delegation mechanism (withdrawal from the pointed logic script gates MINT and SPEND, proxy.ak 137-145/265-273) is unexpressed: the withdrawal-membership spelling is attested (see SPEND bullet) but the full delegation arm is unbuilt.
- Artifact requires the spending datum before SPEND dispatch where the source's regular UTxOs may omit it; acceptance set unchanged (SPEND rejects regardless) — only the rejection reason differs.
- ScriptHash mapped to PIC X(28) USAGE BYTE-STRING (CU-005 ASSET-POLICY precedent); the source's Aiken ByteArray is length-untyped, the fixed 28-byte width is the Plutus ScriptHash width.

Lane uncertainties for the reviewer: Redeemer constructor tags follow Aiken declaration order (SPEND=0, UPDATE=1; MINT=0, INIT=1) — standard Aiken ordering, not re-verified against a compiled blueprint. Posture follows the accepted CU-005 precedent for a mint+spend source (spending boundary declared, mint branch a recorded gap); no W1 sibling with a surviving mint branch exists to cross-check. SPEND fail-closed is CBL-28 rung (b); UPDATE is rung (b) reject-all per the code (`REJECT BECAUSE "UPDATE CHECKS CANNOT BE VERIFIED"` — an earlier draft note claiming open-with-signature rung (a) was wrong and is corrected here); the net relation (stronger on UPDATE, stronger on SPEND, total on minting) is stated in the banner. INIT/UPDATE full-arm builds are deferred to a later session; the sha3/decimal primitives they need are proven. Grammar ASSERT OUTPUT/MINTED-VALUE forms exist but are unattested on the locked surface (absent from LOCK, FC00–FC07, and all corpus artifacts) and semantically mismatched; not used. Parser not run — forbidden by the ask; locked forms are expected to be rejected by today's route per A6.

## cardalog

- Mint handler untranslated: INIT (proxy.ak:67-100) and MINT (proxy.ak:105-146) have no attested minting-purpose head constructor; fail-closed - the spending_script head rejects all minting purposes where the source conditionally accepts.
- Validator parameter utxo_ref (proxy.ak:37) has no locked construct and no call site; it feeds only gapped checks; no deployment fact fabricated (CU-019/CU-201 precedent, CLG-19.3).
- state_token_name = sha3_256(seed txid || index) (proxy.ak:55-61,175-181) inexpressible: no hash, bytearray-concat, or int-to-string relations on the locked surface.
- State-vs-regular UTxO discrimination state_token_still_locked (proxy.ak:186-187) unexpressible (no value/token inspection): the UPDATE leg accepts non-state UTxOs - fail-open widening.
- Continuing state-UTxO output check and its inline decode of new_script_owner (proxy.ak:195-216) inexpressible (no output enumeration/decode relations).
- Owner-rotation opt-in disjunction or { new == old, key_signed(new) } (proxy.ak:231-234) dropped: rotation accepts with the old signature alone - fail-open widening.
- Own-input lookup + payment-credential Script(policy_id) expect (proxy.ak:165-166) has no locked relation (tautological in the source's execution model).
- SPEND leg fail-closed (CLG-17(b)): every guard inexpressible (non-state test proxy.ak:186-187; reference-input pointer decode proxy.ak:242-263; withdrawals membership proxy.ak:265-273) - spend_tag(0) kept, no clause selects it; source conditionally accepts; net relation per CLG-17 stated in the artifact header: neither weaker nor stronger overall (wider on UPDATE, narrower on SPEND and both mint legs).
- Redeemer tag dispatch (tx_redeemer_constr + LD-D3 predicate/argument/determinism directives) is pre-lock attested only - pending-route on the locked surface (CLG-15).
- Datum module proxy_datum_v1 named but unresolvable at base commit - accepted-pending-route (A6, CLG-15); script_pointer typed as a family script hash, an unattested surface type.
- Tag numbering follows Aiken declaration order read from the source (proxy.ak:22-35); no parser, compiler, or build was run (prohibited by the ask) - only shasum -a 256 provenance verification and grep conformance sweeps were executed; controller verifies.

Lane uncertainties for the reviewer: Constructor tag numbers (SPEND=0, UPDATE=1, MINT=0, INIT=1) follow Aiken declaration-order semantics read from the source type declarations (proxy.ak:22-35); not executed (no builds allowed). Leg postures follow sibling precedents: CU-005 for spending-only coverage of a mint+spend source, CU-017 for the fail-closed SPEND leg, CU-019/CU-201 for the parameter with no call site - a reviewer might instead prefer CU-201's _ScriptInfo widening for the mint legs. The header lane token w1-cu-037-cardalog is unit-based per CLG-19.2 and matches coverage.jsonl (corrected in W1 revise round 1 from the authoring ask's retired CC-row shape w1-cc-0037-cardalog). proxy_datum_v1 types script_pointer as the family's script hash though no script-hash surface type is attested; the module is unresolvable at base commit anyway (pending-route). The UPDATE leg takes CLG-17(a) expressible-subset with recorded fail-open gaps rather than fail-closed; the SPEND leg takes (b).

## karda

- Mint handler (INIT/MINT) renders as no code: a minting combinator is sanctioned since KRD-27 (R3-MK lane, merged 2026-10-08); no minting entry is registered (recorded gap stands), so every INIT/MINT action rejects — strictly stronger than the source on the minting half; re-derivation against the landed boundary is open, not pursued in this lane.
- SPEND/UPDATE redeemer dispatch is dropped (no redeemer reaches the locked policy, KRD-15(4)); UPDATE's signature leg therefore fires on SPEND calls too, adding a signature requirement the source's SPEND arm does not make.
- State-token discipline is unexpressible: the token name needs sha3_256 over the seed reference (no hash primitive attested) and every presence/continuity leg needs input/output/value traversal (KRD-15(5)/(6)) — UPDATE's continuation-output, state-token-carry, and owner-rotation opt-in legs are dropped (weakens UPDATE).
- Delegation leg — withdrawal from the datum's script_pointer — is unexpressible: no withdrawals TxInfo view and no Script-hash credential construction are attested (KRD-15(6)); dropped for both MINT and SPEND.
- Datum-presence deviation forced by the surface: the source ignores its spend datum parameter and constrains an inline ProxyDatum only on UPDATE; the locked combinator requires a Just ProxyDatum on every spend, so the source's datum-less SPEND acceptances reject.
- Validator parameters utxo_ref (OutputReference) and policy_id (the script's own hash) are unrepresented: no validator-parameter form (KRD-19(3)), no identity-literal spelling (KRD-12); datum relocation would add unused fields since their consumers are inexpressible regardless (CU-021 unrepresented-parameter precedent). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Net acceptance relation (KRD-17): neither weaker nor stronger — weaker on UPDATE (drops the continuation legs), incomparable on SPEND (adds signature+datum, drops non-state-UTxO+delegation), total rejection on the minting half; no acceptance here is provably a source acceptance.
- ProxyDatumV1's script_pointer field type (ScriptHash) has no attested locked-surface constrType spelling (only PubKeyHash/POSIXTime are attested); the module record relies on the family script-hash type — open spelling, disclosed in the artifact comment.
- Syntax route not run: the ask forbids running parsers/compilers and the base-commit route rejects the locked fixture itself (style-guide verification note); the artifact is accepted-pending-route (A6) pending controller verification.

Lane uncertainties for the reviewer: Posture judgment: I render UPDATE's owner-signature conjunct as the unconditional policy (KRD-17 rung (a) default; accepted precedents CU-005/CU-021 render the expressible leg set of one decision path) rather than the CU-017/CU-019 fail-closed 0b posture; a reviewer could prefer 0b because the leg is one of three UPDATE conjuncts and fires on SPEND calls where the source demands no signature. The net relation is stated as "neither weaker nor stronger" in the artifact per KRD-17. ProxyDatumV1 is described in a comment but not inlined (locked law: datum types come from imported modules); its script_pointer field type (ScriptHash) has no attested locked constrType spelling — disclosed as an open spelling, following CU-021's module-description pattern. The syntax route was not run (ask forbids compilers; base-commit route rejects the locked fixture per the style guide's verification note), so the artifact is accepted-pending-route (A6) for controller verification.

## pascard
- Lane w3d3 (FAITHFUL, 2026-12-08, Wave 3d-3): the r27 refusal form (fail-open Update arm, mint and spend not rendered together) is retired and the unit ships ONE artifact for the dual-purpose validator proxy(utxo_ref) (proxy.ak:37), exact on the original wire shape (ProxyDatum Constr 0 [script_pointer, script_owner], ProxyMintRedeemer MINT 0 / INIT 1, ProxySpendRedeemer SPEND 0 / UPDATE 1, proxy.ak:22-35). Mint INIT (proxy.ak:67-100): seed spent (rows init-seed-not-spent, init-seed-wrong-index, init-seed-wrong-txid reject), exactly one output at from_script(policy_id) holding the policy with an inline ProxyDatum (rows init-valid, init-valid-staked-script-output-ignored accept, rows init-two-script-outputs, init-only-staked-output, init-output-datum-hash, init-datum-bare-integer reject), one minted token name equal to sha3_256(txid ++ decimal index), the quantity unread (rows init-valid-mint-quantity-two accepts, rows init-two-token-names-minted, init-wrong-token-name, init-token-name-binary-index reject) and the datum owner signing (row init-owner-unsigned rejects). Mint MINT (proxy.ak:105-146): the state token not minted (row mint-state-token-minted rejects) and the first state reference input's pointer withdrawn from as Script(script_pointer) (rows mint-valid, mint-valid-nonzero-withdrawal accept, rows mint-no-withdrawal, mint-withdrawal-key-credential, mint-first-ref-pointer-not-withdrawn reject). Spend UPDATE (proxy.ak:194-236): the spent UTxO holds the state token, the first state output carries an inline ProxyDatum, the old owner signs and a changed owner cosigns (rows upd-valid, upd-valid-owner-rotation-cosigned accept, rows upd-input-not-state-utxo, upd-unsigned, upd-rotation-new-owner-unsigned, upd-first-state-output-bad reject). Spend SPEND (proxy.ak:241-274): the spent UTxO is not the state UTxO and the first state reference input's pointer is withdrawn from (rows spend-valid, spend-valid-plain-ada-utxo accept, rows spend-state-utxo, spend-no-withdrawal, spend-ref-datum-not-proxy reject). Every other purpose fails (proxy.ak:278-280; rows purpose-rewarding-fails, purpose-certifying-fails reject). Battery r37-batteries/CU-037.json (+ CU-037.params.json, seed utxo_ref txid 0x11*32 index 12): 102 rows (33 accepts, 69 rejects), default and -O1 agree on every row.
- Disclosed out-of-battery corners (lane w3d3): the seed utxo_ref instance is restricted to 0 <= index < 10^10, the decimal rendering of int.to_string being built arithmetically (a negative or larger index is refused at run time; row init-valid fixes index 12). The artifact decodes ProxyDatum, the redeemers and the seed parameter strictly; the source reads only script_owner on INIT (proxy.ak:84), so a malformed pointer field on INIT is a corner no row asserts. Error strings are not carried (a failed require rejects without a message). Constructor names carry a Proxy prefix (wire indices unchanged).

- (retired form, superseded w3d3) Minting leg (INIT + MINT, proxy.ak:63-147) not rendered: locked surface admits one purpose per single-file program and the lane law is one artifact (I-6, PAS-01) — all INIT guards (seed utxo_ref consumed, exactly one script output with the minted state token, inline ProxyDatum whose script_owner signs, token_amount == 1, token name == sha3_256(seed)) and MINT guards (state token not reminted, withdrawal from the datum-pointed logic script) dropped with the leg (CU-005/CU-001 precedent).
- (retired form, superseded w3d3) Validator parameter utxo_ref: OutputReference (proxy.ak:37) stays unrepresented and is deliberately NOT relocated into the datum — relocation keeps the seed reference owner-mutable and changes the policy (PAS-21(3) exception; CU-025 precedent) — so state-token identity stays unenforced.
- (retired form, superseded w3d3) State-token derivation sha3_256(txid ++ int_to_string(index)) (proxy.ak:53-61, 175-181) unexpressible: no sha3_256 family (PAS-13 names it a gap), byte concatenation, int-to-string, or token-name inspection on the locked surface. [CAP:HASH-BLAKE] [CAP:CONCAT] [CAP:MINT]
- (retired form, superseded w3d3) UPDATE state-UTxO anchor (!state_token_still_locked, proxy.ak:229) unexpressible (no token inspection of the spent input): Update no longer distinguishes the real state UTxO from planted UTxOs at the proxy address. [CAP:INPUT-ENUM] [CAP:MINT]
- (retired form, superseded w3d3) UPDATE new-owner opt-in (new == old or new owner co-signs, from the continuing output's inline datum, proxy.ak:231-234) unexpressible (no output scan / output-datum read, PAS-12, PAS-15(6)/(8)) — Update accepted a strict superset of source UPDATE acceptance (fail-open, weaker). [CAP:OUTPUT-SCAN]
- (retired form, superseded w3d3) RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): the unit ships no artifact. The r22 Update arm is fail-OPEN (an owner-signed UPDATE without the state-token anchor or continuing output is accepted here and rejected by the source; value-proven by r27 battery CU-037.prefail at default and -O1). The anchor/continuation/opt-in guards are inexpressible, and the policy spans the mint endpoint (INIT/MINT, proxy.ak:38-148) and the spend endpoint, so one file cannot host it (PAS-01): the unit declares both honest casts and refuses with the located `[PASC-EP-E011] conflicting purpose casts` (104:3); `pascard parse` still exits 0. R27 battery CU-037.json: CLAIM-VERIFIED RECORDED-GAP.
- (retired form, superseded w3d3) SPEND branch fail-closed (PAS-19(b)): both source conditions (spent UTxO is not the state UTxO with the state token still locked, withdrawal from the datum-pointed logic script included, proxy.ak:267-272) are inexpressible and accepting would authorize unverified proxy drains — the branch requires the 56-zero const nobody to have signed, rejecting everything including source-valid delegated spends (strictly stronger on SPEND; deliberate liveness loss). [CAP:INPUT-ENUM]
- (retired form, superseded w3d3) Datum field script_pointer: ScriptHash typed PaymentKeyHash — nominal coarsening (only PaymentKeyHash/Integer field types evidenced, PAS-15(10)); positional ABI preserved (field 0); the pointer is never dereferenced on this surface.
- (retired form, superseded w3d3) Datum field script_owner: VerificationKeyHash typed PaymentKeyHash (CU-029 precedent: same 28-byte key-hash family, evidenced spelling).
- (retired form, superseded w3d3) Redeemer ABI: ProxySpendAction = (Spend, Update) preserves source constructor order SPEND=Constr 0 / UPDATE=Constr 1 (PAS-18); mint-side ProxyMintRedeemer (MINT=0, INIT=1) has no rendering (dropped leg). [CAP:MINT]
- (retired form, superseded w3d3) Inline-datum requirements (expect InlineDatum on input/output/reference datums, proxy.ak:83,134,216,222,262) are below the surface's resolution: Datum decodes the spending datum regardless of inline vs full form.
- (retired form, superseded w3d3) Own-input lookup + payment-credential expect (proxy.ak:165-166, find_input + Script(policy_id) = payment_credential) not restated — address/credential introspection stays outside the locked views; tautological at ledger invocation (a spending program only ever runs on a UTxO paying the script's own address), mirroring the cabol/cardalog cells.
- (retired form, superseded w3d3) Source else(_) { fail } for every other purpose (proxy.ak:278-280) is implicit: a single-purpose spending program never runs at other purposes on this surface (CU-005 precedent).
- (retired form, superseded w3d3) Withdrawal-based delegation — the contract's core mechanism — stays outside the locked views, which carry neither withdrawals nor a reference-input context member (capability gap beyond PAS-15(8)); recorded, never silenced [CAP:REF-INPUT].
- (retired form, superseded w3d3) Parse gate not run: lane law L-4 and the ask forbid lanes running parsers/compilers; controller verifies (route-register shell-2 forms expected to parse).
- (retired form, superseded w3d3) Net acceptance relation vs the source spend entry: neither weaker nor stronger overall — Spend branch strictly stronger (rejects all), Update branch strictly weaker (superset); the source minting entry is not rendered at all.

(retired form, superseded w3d3) Lane uncertainties for the reviewer: 1) Header `purpose: spending/minting` states the source's dual purpose (the ask's own example format; CU-005 cabol precedent); W1 pascard siblings CU-001/CU-025 used the single rendered value `spending` — controller may normalize. 2) SPEND fail-closed via the 56-zero `SignedBy` const: CU-019 used the identical spelling as an instantiation placeholder, and no accepted artifact has used it as a deliberate branch closure; reviewer may prefer a documented fail-open bare accept (CU-005 WITHDRAW precedent, pre-PAS-19) — PAS-19(b) applied as written. 3) Shell-2 assembly combining const + record + enum + case has each part individually accepted (CU-019/CU-029/CU-005) but no single accepted artifact combines all four; parse unverified per lane law L-4 (controller verifies). 4) Field spellings `script_pointer`/`script_owner` keep source snake_case per accepted CU-005 precedent (`highest_bidder`) against PAS-14's single-word examples.

- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(script_owner); 2-arm constr dispatch. Verdict battery pairs-3.json CU-037 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.
## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- adabasic #4: - SPEND leg fails closed: the non-state-UTxO token check, the reference-input datum read, and the withdrawal-from-pointed-script delegation have no locked construct (ABA-20).
- adabasic #7: - The DIM decode is a mild strengthening for the SPEND arm, whose source deliberately ignores the spent datum (Option<Data>, _datum) and reads the pointer from a reference input; disclosed in the comments (CU-019 precedent); the net relation is unaffected since the artifact accepts nothing.
- cardalog #8: - SPEND leg fail-closed (CLG-17(b)): every guard inexpressible (non-state test proxy.ak:186-187; reference-input pointer decode proxy.ak:242-263; withdrawals membership proxy.ak:265-273) - spend_tag(0) kept, no clause selects it; source conditionally accepts; net relation per CLG-17 stated in the artifact header: neither weaker nor stronger overall (wider on UPDATE, narrower on SPEND and both mint legs).
- pascard #13: - Withdrawal-based delegation — the contract's core mechanism — is wholly unmapped: the locked surface has no withdrawals or reference-input context member (capability gap beyond PAS-15(8)); recorded, never silenced.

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
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the UPDATE state-token continuation, inline-datum and delegation-withdrawal legs need output/withdrawal traversal the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-037-cardano-foundation-template-upgradable-p.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-037-cardano-foundation-template-upgradable-p.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 UpdateRotatesProxyPointer).
