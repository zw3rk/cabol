# LIMITATIONS — CU-148-plutus-apps-use-case-pubkey

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source validator is parameterized by PaymentPubKeyHash (mkTypedValidatorParam, PubKey.hs:47-52); the locked surface has no validator-parameter construct (style-guide ABA-20 gap table), so the key hash travels in the datum field Owner - boundary deviation, accept condition unchanged.
- Source datum is unit (). type instance PubKeyContract (PubKey.hs:44-45); translated datum PubKeyDatum carries one field Owner AS PaymentKeyHash - consequence of the parameter-to-datum move above.
- Off-chain lock flow (Constraints.mustPayToTheScriptWithDatumInTx :79, mkTxConstraints/submitUnbalancedTx :81-82, awaitTxConfirmed :84, script-output ref discovery :85-87) is PAB client monad code with no on-chain locked-surface counterpart - not translated.
- Chain-index sync workaround (awaitChainIndexSlot polling loop and TipAtGenesis handling, :111-132, and the source TODO block :92-110) is off-chain client code - not translated.
- PubKeyError variants (ScriptOutputMissing, MultipleScriptOutputs, PKContractError, :54-59) are client-side error types - not translated; the on-chain surface fails via failed REQUIRE only.

Lane uncertainties for the reviewer: Schema module PubKeyDatumV1 (field Owner: PaymentKeyHash) follows the landed lanes' <Noun>DatumV1 convention (AuctionDatumV1, EscrowDatumV1, FactoryDatumV1); whether the controller's schema registry needs a matching entry is outside this lane. Name choices CONTRACT PlutusAppsPubKey / VALIDATOR Spend / local SpendDatum / field Owner are ABA-17 judgment calls a reviewer may relabel freely (validator name has no ABI effect, LD-A3). The parse route (dune exec adabasic -- parse) was NOT run - the ask forbids running parsers or compilers; locked-surface conformance was checked only by fixture/authority cross-reference, so the artifact stands accepted-pending-route pending the controller's parse run and the queued senior review (A5/A6).

## cabol

- Validator parameter moved into datum: source parameterizes mkValidator by PaymentPubKeyHash (PubKey.hs:38-39, 47-52); the locked surface has no parameterized-validator construct, so AUTHORIZED-PKH is carried in the spending datum (CBL-25/26 gap).
- Datum shape changed: source datum is unit () with no policy content. type instance PubKeyContract (PubKey.hs:44-45); replaced by the pkh-carrying PUBKEY-DATUM (consequence of the parameter move).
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

Lane uncertainties for the reviewer: Two disposition choices rest on sibling precedent rather than locked-fixture attestation, both flagged in the artifact header for the queued senior review: (1) the parameterized key as a 56-zero pkh/1 placeholder fact follows CU-029's recorded disposition, since no CLG-10-compliant literal exists in the source; (2) the datum slot is a named ignore (_Datum) admitting present-or-absent, although the source's lock always attaches the unit datum (mustPayToTheScriptWithDatumInTx (), PubKey.hs:79) — acceptance is unchanged because the validator never reads it, but a just(unit) spelling has no attested constructor. Purpose header token is 'spending' (validator guards spending; off-chain code mints nothing).

## karda

- No locked validator-parameter form (authority 1267-1269): the source's PaymentPubKeyHash instance parameter is relocated into the spending datum (PubKeyDatum.owner) — key chosen per lock-up instead of at script creation.
- The per-key distinct-script-address deployment property of typedValidator pk does not survive that relocation.
- Source's () datum replaced by a required-Just PubKeyDatum: a spend now requires a decodable datum on the spent UTxO where the source required none (datum-less spending unattested, KRD-15.3).
- No frozen PKH identity-literal spelling on the locked surface (KRD-15.1) — the root cause forcing the parameter relocation. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Off-chain client (pubKeyContract lock-tx build/submit/confirm await, awaitChainIndexSlot chain-index sync polling, PubKeyError sum type) has no on-chain representation; only the on-chain validator subset is translated.
- Introduced datum field name `owner` and require message `unauthorized` (source parameter anonymous, Bool validator has no failure text).
- Parse gate not run by this lane (L-4/A5): controller must verify accepted-pending-route; the base-commit route rejects locked forms (karda.md verification note, lines 239-252).

Lane uncertainties for the reviewer: PubKeyDatumV1 is named, not present as a repo file — same status as the fixture's VestingDatumV1 (surface library module per LD-K3's implementation contract, authority lines 943-954); its constrType definition is stated in the artifact header. Datum field name `owner` and require message `unauthorized` are introduced: the source parameter is anonymous (pk') and its Bool validator carries no failure text. Lane-independence note (L-1): while gathering authorities I also read sibling artifacts CU-029/CU-112 karda (importer+relocation precedents); my deviation analysis was derived from the authorities and coincides with CU-029's. Parse gate not run (barred by work order and L-4) — controller verifies per A5/A6; the base-commit route rejects locked forms per karda.md verification note.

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
