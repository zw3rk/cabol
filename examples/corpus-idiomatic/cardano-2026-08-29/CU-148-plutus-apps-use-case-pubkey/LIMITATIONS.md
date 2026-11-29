# LIMITATIONS — CU-148-plutus-apps-use-case-pubkey

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source validator is parameterized by PaymentPubKeyHash (mkTypedValidatorParam, PubKey.hs:47-52); the locked surface has no validator-parameter construct (style-guide ABA-20 gap table), so the key hash travels in the datum field Owner - boundary deviation, accept condition unchanged.
- Source datum is unit () (PubKey.hs:44-45); translated datum PubKeyDatum carries one field Owner AS PaymentKeyHash - consequence of the parameter-to-datum move above.
- Off-chain lock flow (Constraints.mustPayToTheScriptWithDatumInTx :79, mkTxConstraints/submitUnbalancedTx :81-82, awaitTxConfirmed :84, script-output ref discovery :85-87) is PAB client monad code with no on-chain locked-surface counterpart - not translated.
- Chain-index sync workaround (awaitChainIndexSlot polling loop and TipAtGenesis handling, :111-132, and the source TODO block :92-110) is off-chain client code - not translated.
- PubKeyError variants (ScriptOutputMissing, MultipleScriptOutputs, PKContractError, :54-59) are client-side error types - not translated; the on-chain surface fails via failed REQUIRE only.

Lane uncertainties for the reviewer: Schema module PubKeyDatumV1 (field Owner: PaymentKeyHash) follows the landed lanes' <Noun>DatumV1 convention (AuctionDatumV1, EscrowDatumV1, FactoryDatumV1); whether the controller's schema registry needs a matching entry is outside this lane. Name choices CONTRACT PlutusAppsPubKey / VALIDATOR Spend / local SpendDatum / field Owner are ABA-17 judgment calls a reviewer may relabel freely (validator name has no ABI effect, LD-A3). The parse route (dune exec adabasic -- parse) was NOT run - the ask forbids running parsers or compilers; locked-surface conformance was checked only by fixture/authority cross-reference, so the artifact stands accepted-pending-route pending the controller's parse run and the queued senior review (A5/A6).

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

Lane uncertainties for the reviewer: Two disposition choices rest on sibling precedent rather than locked-fixture attestation, both flagged in the artifact header for the queued senior review: (1) the parameterized key as a 56-zero pkh/1 placeholder fact follows CU-029's recorded disposition, since no CLG-10-compliant literal exists in the source; (2) the datum slot is a named ignore (_Datum) admitting present-or-absent, although the source's lock always attaches the unit datum (mustPayToTheScriptWithDatumInTx (), PubKey.hs:79) — acceptance is unchanged because the validator never reads it, but a just(unit) spelling has no attested constructor. Purpose header token is 'spending' (validator guards spending; off-chain code mints nothing).

## karda

- Lane 90 r39 (review r38 N9, ADDENDUM 16): the translation is the review-r38 route probe (Spending-cast + constrTag datum/redeemer gates) with the 0xaa deployment-key instance literal. The purpose-agnostic PlutusV3.anyValidator form carries an explicit Spending cast of ctx`scriptInfo (non-spend purposes fail the cast -- the same boundary the source's typed validator owns). The redeemer gate is 0=constrTag ctx`redeemer and the datum gates are 0=constrTag md (Maybe cell) then 0=constrTag inn (first constr field): tag-only gates, the index-only equivalent of the source's derived () decoder, which reads no field and checks only the constr index (TH.hs:88-101; PubKey.hs:43-45,48-52). Extra-field Constr 0 datums/redeemers are accepted on both sides -- the r36/r37 exact-shape gates (now superseded) were stricter than the source.
- Parameter position (KRD-19(3)): the deployment key travels as an instance 0x literal (one artifact per key, the same per-instance property the source gets from typedValidator pk) -- not a script parameter and not a datum field. Supersedes the prior PubKeyDatum relocation bullets (kept in lane history).
- Net acceptance relation: the decision is the source's own -- txSignedBy over the deployment key (PubKey.hs:39) with the () datum/redeemer gates. No disclosed corners: 20 original-shaped rows, 20 MATCH, 0 wrong-accepts. Claim: FAITHFUL.
- The source module's wallet-side client code (pubKeyContract, awaitChainIndexSlot, PubKeyError, PubKey.hs:55-122) has no on-chain representation; the on-chain validator subset is translated faithfully.
- Lane 90 r39: `karda compile` exit 0 at default and -O1; `karda check` exit 0; 20-row original-shaped battery via pluc: 8 original accepts, 12 original rejects, 20 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at both levels.

Lane uncertainties for the reviewer: the exact-match reading of the derived () decoder was not re-derived from plutus-tx sources in this lane (see r36 verdict). Controller owns accepted-pending-route per A5/A6.
- Tag-0 extra-field probe shapes Constr 0 [int], Constr 0 [int, int], and Constr 0 [list] match their stated verdicts (battery rows datum-Constr0-extra-field, r37-datum-extra-field-stranger, r37-both-extra-fields-owner, r37-datum-Constr0-list-field-owner).
## pascard

- Validator parameter PaymentPubKeyHash (typedValidator, PubKey.hs:47-52) has no script-parameter form on the locked surface: it became the sole datum field PubKeyDatum.owner (intentional deviation, CU-032 precedent).
- Source datum () replaced by the one-field PubKeyDatum record hosting the former parameter (datum-ABI deviation; forced by the parameter translation).
- No key-hash literal invented: key selection moves from validator configuration to output-datum configuration.
- Off-chain pubKeyContract driver (lock via mustPayToTheScriptWithDatumInTx, adjustUnbalancedTx/submitUnbalancedTx, awaitTxConfirmed, script-output-ref selection, PubKey.hs:68-116) untranslated: wallet/PAB host effects, no I/O on this surface (PAS-15(14)).
- awaitChainIndexSlot chain-index sync polling (PubKey.hs:119-132) untranslated: off-chain PAB indexing workaround, not on-chain policy.
- PubKeyError variants ScriptOutputMissing/MultipleScriptOutputs/PKContractError (PubKey.hs:54-59) untranslated: client error plumbing, not policy.
- Parse gate `dune exec pascard -- parse` NOT run (ask forbids running parsers/compilers); expected-parse status rests on route-register forms, unverified here.

Lane uncertainties for the reviewer: Field name `owner` (rather than `pk`) follows the CU-032 precedent for the identical allowed-spender role; the source names it only pk'. The datum ABI is doubly deviated (unit datum -> one-field datum hosting the former validator parameter); the only alternative on this surface, a typed const literal, would require fabricating a key hash, which this lane treats as forbidden. Purpose `spending` is inferred from the module's role (typed validator over mustPayToTheScriptWithDatumInTx script outputs) - the source declares no purpose explicitly. Parse gate not run: the ask forbids running parsers; the artifact uses route-register forms (like CU-032/CU-041) that the style guide expects to parse, but the parse check is the controller's.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.owner). Verdict battery pairs-2.json CU-148-plutus-apps-use-case-pubkey agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## karda-r36 battery (CU-148-plutus-apps-use-case-pubkey)

- Proven: full decision -- owner-signed spends accept; stranger-signed, unsigned, junk-redeemer (I 0, Constr 1 []), extra-field-datum, datum-less, and non-spending-purpose spends reject (PubKey.hs:39,43-45).
- Disclosed DIFFs (fail-closed): extra-field redeemer Constr 0 [I 1] and extra-field datum Constr 0 [I 5] -- the source's index-only () decode accepts them (TH.hs:88-101); the artifact's exact-shape gates reject.
- Rows: 9 tested (default and -O1, pinned pluc); 7 MATCH, 2 disclosed DIFFs, 0 wrong-accepts (see spec.json and T/l90-karda/r37/CU-148-plutus-apps-use-case-pubkey/).
- Deployment assumption: rows assume deployment key aa (instance literal).
- Supersedes the r34 3-row battery (signature-decision subset only); the r34 RECORDED-GAP is overturned.
## karda-r37 battery (CU-148-plutus-apps-use-case-pubkey)

- Supersedes the karda-r36 battery record (which counted the 2 extra-field rows as source-rejects): the r37 battery carries the ORIGINAL's verdict in `expect` — 1 original accept, 8 original rejects, 7 MATCH + 2 disclosed DIFFs (extra-field redeemer/datum), 0 wrong-accepts at default and -O1.
- Texts corrected per the executed source decoder: the source's index-only () decode (TH.hs:88-101) accepts the extra-field shapes; the artifact's exact-shape gates reject fail-closed.
## karda-r39 battery (CU-148-plutus-apps-use-case-pubkey)

- Supersedes the karda-r37 battery record (PARTIAL under the exact-shape gates): the r39 translation takes the ADDENDUM-16 route (constrTag gates accept the extra-field shapes exactly as the source does). 20 rows, 8 original accepts, 12 original rejects, 20 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1 (regenerated r39 battery log).
- Proven: full decision -- owner-signed spends (incl. ledger-range and last-of-3) accept, as do extra-field datum/redeemer Constr 0 shapes (exactly as the source's index-only () decode accepts them, TH.hs:88-101 -- battery rows redeemer-Constr0-extra-field, redeemer-Constr0-nested-field, datum-Constr0-extra-field, r37-both-extra-fields-owner, r37-datum-Constr0-list-field-owner); stranger-signed, unsigned, junk-redeemer (I 0, Constr 1 [], Map), junk-datum (Constr 1, I 5, bytes), datum-less, and non-spending-purpose spends reject (PubKey.hs:39,43-52; TH.hs:88-101).
- Deployment assumption: rows assume deployment key aa (instance literal).
