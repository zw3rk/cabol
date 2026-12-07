# LIMITATIONS — CU-148-plutus-apps-use-case-pubkey

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- PARTIAL (Wave 3a open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Spend SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 CONST-key spelling with a mined USES module is retired. The source validator `mkValidator pk' _ _ p = txSignedBy (scriptContextTxInfo p) (unPaymentPubKeyHash pk')` (PubKey.hs:38-39) is applied per instance with the key hash (PubKey.hs:47-48); the artifact states that parameter as `PARAMETER Key AS PaymentKeyHash`, so the instance key travels in the `--params` deployment sidecar (SUB-PARAM-1), never in source text or the datum. The compiled instance takes a bare ScriptContext.
- The source datum and redeemer are both `()` (PubKey.hs:44-45), decoded by mkUntypedValidator (PubKey.hs:52). The artifact declares `TYPE Unit CONSTR 0` (no fields) for each and reads them through `DIM ... = Ctx.Datum` / `Ctx.Redeemer`: a non-Constr value or another constructor tag fails the decode, as in the source, and a spend without a datum rejects. The sole gate is `REQUIRE Key IN Ctx.Signers` (txSignedBy). Purposes other than spending reject (no else handler, Aiken-style default).
- Two disclosed differences, both on stricter artifact decoding: datum `Constr 0 [B]` and redeemer `Constr 0 [B]` are accepted by the source (the TH-derived `()` decode, `unsafeReconstructCase`, tests the constructor index only and never reads the field list) and rejected by the artifact, whose product decode is arity-exact. The Wave 3a battery has 16 original-shaped rows: 14 agree (2 accepts, 12 rejects) and these 2 differ. The artifact never accepts a shape the source rejects on those rows.
- Off-chain lock flow (mustPayToTheScriptWithDatumInTx, submitUnbalancedTx, awaitTxConfirmed, script-output ref discovery, PubKey.hs:75-116) is PAB client monad code with no on-chain locked-surface counterpart, so it is not translated.
- The chain-index sync workaround (awaitChainIndexSlot polling loop and TipAtGenesis handling, PubKey.hs:111-132, TODO block PubKey.hs:92-110) is off-chain client code and is not translated.
- PubKeyError variants (ScriptOutputMissing, MultipleScriptOutputs, PKContractError, PubKey.hs:54-59) are client-side error types and are not translated; the on-chain surface fails via a failed REQUIRE only.

## cabol

- Validator parameter moved into datum: source parameterizes mkValidator by PaymentPubKeyHash (PubKey.hs:38-39, 47-52); the locked surface has no parameterized-validator construct, so AUTHORIZED-PKH is carried in the spending datum (CBL-25/26 gap).
- Datum shape changed: source datum is unit () with no policy content (PubKey.hs:44-45); replaced by the pkh-carrying PUBKEY-DATUM (consequence of the parameter move).
- Added omitted-datum guard: IF PUBKEY-DATUM IS NOT OMITTED ... ELSE REJECT has no source counterpart (compile-time key; unit datum always inline) - carrier necessity, not a strengthening of the signer check.
- Off-chain contract machinery untranslated: tx build/submit (mustPayToTheScriptWithDatumInTx, mkTxConstraints, adjustUnbalancedTx, submitUnbalancedTx, PubKey.hs:76-82), awaitTxConfirmed (:84), produced-output ref filtering (:85-87), unspentTxOutFromRef (:114) and the PubKeyError taxonomy (:54-64) are PAB client-side with no on-chain cabol surface.
- awaitChainIndexSlot chain-index sync polling (:119-132) is off-chain only; untranslated.
- typedValidator/wrap untyped-validator wrapping (:47-52) is compile-time parameterization machinery, not policy; untranslated. — R4-P2 (2026-10-13): the wrapping machinery is host-language meta-programming (per-instance program generation), not a Data parameter — the sidecar channel carries values, not combinators, so the machinery stays untranslated (named residual: compile-time parameterization machinery is not Data-parameterizable); the accepted artifact stands as history (goal §0.7).

Lane uncertainties for the reviewer: Purpose token classified spending from the typed-validator shape (datum, redeemer, ScriptContext) and mustPayToTheScriptWithDatumInTx usage (PubKey.hs:44-45, 79); the module names no purpose explicitly. Kept the OPTIONAL datum + IS NOT OMITTED guard to match LOCK/CU-041/CU-112 for SpendingScript's Maybe Datum even though the source's unit datum is always inline-present; the resulting REJECT branch is recorded as a deviation. Chose the full positional boundary declaration over a trimmed one because position is the encoding (CBL-09). Parse was NOT run (ask forbids parsers/compilers; controller verifies); locked forms are expected pending-route per style-guide A6.

## cardalog

- Validator-parameter key has no literal in the source; translated as a 56-zero pkh/1 instantiation placeholder fact (CU-029 disposition) — each deployment instantiates a distinct program. R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): the instantiation is now declarable as `:- param(key/1).`, but the deployment value is a key hash and SUB-PARAM-1 forbids identity literals in source AND sidecars, so the placeholder fact (or the clauseless-relation alternative) remains the honest spelling — the CLG-28 channel cannot carry this value; this accepted artifact stays byte-frozen (goal §0.7).
- Off-chain PAB driver pubKeyContract (lock/submit/awaitTxConfirmed, PubKey.hs:66-116) has no on-chain locked-surface counterpart; not translated (off-chain scaffolding)
- Chain-index sync workaround awaitChainIndexSlot (PubKey.hs:118-132) is off-chain indexer logic; not translated
- PubKeyError/AsPubKeyError (PubKey.hs:54-64) is an off-chain error type; no on-chain counterpart
- mkUntypedValidator wrapping and mkTypedValidatorParam boilerplate (PubKey.hs:48-52) are Plutus compiler wiring with no cardalog counterpart
- Datum slot named ignore admits a missing datum whereas the source lock always attaches the unit datum; acceptance unchanged (datum never read)
- Locked-surface schema module cardano_plutus_v3 not yet a resolvable product at base commit; artifact is accepted-pending-route (A6), no check run per ask (controller verifies)
- r31 REWRITE (lane 94 r31, B6): the () datum/redeemer decode is now enforced (just(D) head + datum_constr_tag(D, 0) + tx_redeemer_constr(0)) and the head is spending_script-narrowed, so the source's typed-wrapper rejections (non-unit datum/redeemer, missing datum, non-spending purpose) are all rendered. Battery CU-148-plutus-apps-use-case-pubkey_battery.py: 11/11 rows match (2 accept, 9 reject), default and -O1. Class FAITHFUL on the deployed instance (56-zero key placeholder, first bullet above). The r30 named-ignore datum bullet and the A6 route note are SUPERSEDED (check rc=0).

Lane uncertainties for the reviewer: Two disposition choices rest on sibling precedent rather than locked-fixture attestation, both flagged in the artifact header for the queued senior review: (1) the parameterized key as a 56-zero pkh/1 placeholder fact follows CU-029's recorded disposition, since no CLG-10-compliant literal exists in the source; (2) the datum slot is a named ignore (_Datum) admitting present-or-absent, although the source's lock always attaches the unit datum (mustPayToTheScriptWithDatumInTx (), PubKey.hs:79) — acceptance is unchanged because the validator never reads it, but a just(unit) spelling has no attested constructor. Purpose header token is 'spending' (validator guards spending; off-chain code mints nothing).

## karda

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[`unit; `unit; pk]` with the 0xaa deployment key as an instance literal and the source's own decision, txSignedBy over the deployment key (PubKey.hs:39), as a single masked membership fold over `tx.sigs`. The v0.1.0 `PlutusV3.anyValidator` / `constrTag` route no longer exists; this artifact replaces it.
- Strict decode (FAM-2): the open-world surface decodes the `unit datum and redeemer exactly (Constr 0 with no fields). The source's derived () decoder is index-only (TH.hs:88-101) and accepts extra-field Constr 0 values; the artifact rejects them (fail-closed DIFFs, never a wrong-accept).
- Parameter position: the deployment key travels as an instance 0x literal -- not a script parameter and not a datum field.
- Net acceptance relation: the artifact's decision is the source's txSignedBy over the deployment key with the () gates; 20-row original-shaped battery, 8 original accepts, 12 original rejects, 15 MATCH + 5 disclosed DIFFs, 0 wrong-accepts. Claim: PARTIAL.

Disclosed DIFFs (all fail-closed, strict `unit decode): the redeemer Constr 0 [I 1] and the nested-field redeemer are rejected by the artifact while the source accepts them; the datum Constr 0 [I] (extra-field) is rejected by the artifact while the source accepts it; the owner-signed datum Constr 0 [I, I] with an extra-field redeemer is rejected by the artifact while the source accepts it; the datum Constr 0 [List] is rejected by the artifact while the source accepts it.

Matching off-wire datum shapes: tag-1 (Constr 1 []) is rejected on both sides (verdicts match); the stranger-signed extra-field datum Constr 0 [I] is rejected on both sides (verdicts match, signature gate).

- The source module's wallet-side client code (pubKeyContract, awaitChainIndexSlot, PubKeyError, PubKey.hs:55-122) has no on-chain representation.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## pascard

- Validator parameter PaymentPubKeyHash (typedValidator, PubKey.hs:47-52) is a typed script parameter on the locked surface (PAS-26 `params ... owner: PaymentKeyHash`, valued per instance from the deployment sidecar r31-batteries/CU-148.params.json): key selection stays at script configuration, exactly like the source's mkTypedValidatorParam instantiation. No key-hash literal is invented and no key moves into the datum (lane l88 r31, review r30 B1; the retired r27 form relocated the parameter into the datum — superseded).
- Source datum declaration: DatumType type instance for PubKeyContract (PubKey.hs:44-45). It is the empty record UnitDatum (tag 0, exactly zero fields). Decided strictness difference (review r31 B2(a)): the source ACCEPTS Constr 0 [I 1] (plutus-tx TH nullary-constructor decoder checks only the index and ignores fields) while the artifact rejects (r31 battery row reject-malformed-datum-field, source-accept/artifact-reject). Constr 1 [] is rejected by both (index mismatch; row reject-malformed-datum-tag1).
- DISCLOSED V2-TO-V3 DIFFERENCE (review r31 N5): the mint-purpose twin is notionally source-accept (V1/V2 3-argument validator at minting returns a lambda) and artifact-reject (SpendingScript cast fails on a minting ScriptInfo; battery row reject-mint-purpose-twin).
- DISCLOSED DIFFERENCE (review r30 N3): the redeemer stays unconstrained (no case dispatch), so any redeemer is accepted here while the source — a Plutus V2 typed validator — rejects every non-unit redeemer in its () decoder (battery rows accept-unconstrained-redeemer-int, accept-unconstrained-redeemer-constr1: original reject, artifact accept — disclosed accept-more). The V2 source runs the V3 context here; the read validity/signatory/mint legs coincide.
- Off-chain pubKeyContract driver (lock via mustPayToTheScriptWithDatumInTx, adjustUnbalancedTx/submitUnbalancedTx, awaitTxConfirmed, script-output-ref selection, PubKey.hs:68-116) untranslated: wallet/PAB host effects, no I/O on this surface (PAS-15(14)).
- awaitChainIndexSlot chain-index sync polling (PubKey.hs:119-132) untranslated: off-chain PAB indexing workaround, not on-chain policy.
- PubKeyError variants ScriptOutputMissing/MultipleScriptOutputs/PKContractError (PubKey.hs:54-59) untranslated: client error plumbing, not policy.

Lane uncertainties for the reviewer: none open — the parameter form (PAS-26), the unit-datum record and the any-redeemer disclosure are value-proven in r31-batteries/CU-148.json (9/9 rows at default and -O1, pinned pluc).
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(owner) (typed script parameter, PAS-26 — the retired datum.owner form is superseded). Verdict battery pairs-2.json CU-148-plutus-apps-use-case-pubkey agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
- Lane l88 r31 (2026-11-25): parameter carried as the PAS-26 script parameter it is; datum is the source () wire shape; battery rebuilt from the original's encoding (r31-batteries/CU-148.json, 9 rows: 4 accepts + 5 rejects).
Lane uncertainties for the reviewer: Field name `owner` (rather than `pk`) follows the CU-032 precedent for the identical allowed-spender role; the source names it only pk'. The datum ABI is doubly deviated (unit datum -> one-field datum hosting the former validator parameter); the only alternative on this surface, a typed const literal, would require fabricating a key hash, which this lane treats as forbidden. Purpose `spending` is inferred from the module's role (typed validator over mustPayToTheScriptWithDatumInTx script outputs) - the source declares no purpose explicitly. Parse gate not run: the ask forbids running parsers; the artifact uses route-register forms (like CU-032/CU-041) that the style guide expects to parse, but the parse check is the controller's.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.owner). Verdict battery pairs-2.json CU-148-plutus-apps-use-case-pubkey agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=7 accepts=2/2 rejects=3/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-148-plutus-apps-use-case-pubkey_battery.py.
- Disclosure: Signer gate exact on placeholder key; non-unit datum/redeemer disclosed accept-more; minting uncovered.
