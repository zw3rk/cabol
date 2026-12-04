# LIMITATIONS — CU-038-cardano-foundation-template-upgradable-p

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Reject-all posture (ABA-22 rung b): both arms REJECT; net relation strictly stronger — accepts nothing where the source accepts verified Call and owner-signed value-preserving Upgrade spends.
- Call arm wholly inexpressible: withdrawal from ScriptCredential(logicHash) (:79-80) has no locked-surface spelling (no withdrawal access); leg fails closed. (probe ABA-08-ctx-withdrawals.abas)
- Single-proxy-input double-satisfaction guard (:51,56-59) inexpressible: no input enumeration/count on the locked surface; dropped (subsumed by reject-all). (probe ABA-08-ctx-inputs.abas)
- Continuation-output legs inexpressible: same-address output filter (:61-65) and inline-datum requirement (:67-69); no output/output-datum access; fail closed. (probe ABA-08-ctx-outputs.abas)
- Value-preservation equality (:71-74) inexpressible: exact conservation needs output enumeration (probe ABA-08-ctx-outputs.abas); minimum-amount predicates spell (probe ABA-20-value-predicate.abas); fail closed.
- Continuation-datum equalities LogicHashChanged/OwnerChanged (:83-84) and LogicHashMismatch (:91-92) inexpressible: they need output-datum reads; fail closed. (probe ABA-08-ctx-outputs.abas)
- Upgrade redeemer payload newLogicHash (:31) unreadable: no payload binding beyond bare SELECT CASE (ABA-20); subsumed by reject-all.
- Owner-signature conjunct (:88) expressible (IN Ctx.Signers exact) but not kept live: a REQUIRE before an unconditional REJECT is dead; per sibling CU-037's recorded choice for the same template.
- ProxyDatumV1 is a campaign datum-module stand-in (no schema products resolve at base); datum fields PascalCased (LogicHash, Owner); source ValidatorHash/PubKeyHash mapped to documentation-only shapes.
- Source failure-message strings (:95-104) reworded as idiomatic quoted REJECT strings; policy content preserved.
- Parse route not run (ask forbids parsers/builds): accepted-pending-route pending controller verification.

Lane uncertainties for the reviewer: Module/type spelling: this lane uses USES ProxyDatumV1 + DIM ... AS ProxyDatum (fixture pattern and 15/17 sibling convention); sibling CU-037 spells the DIM type AS ProxyDatumV1 — same module name, different type spelling; controller may reconcile at acceptance. The isSignedBy = signatories.contains pin was verified in the corpus-body copy at ea3f939bdc3b; if the campaign pin differs, recheck the exactness claim. The owner-signature conjunct is documented but not spelled as a live REQUIRE, following sibling CU-037's recorded choice; a reviewer preferring a spelled-but-dead REQUIRE should say so. Parse route not run (ask forbids parsers/builds; controller verifies) — accepted-pending-route per the style guide's verification protocol.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-038-cardano-foundation-template-upgradable-p.abas:82:23 (ledger diagnostic; r29 B4 record).

## cabol

- Single-proxy-input guard (source lines 56-59, anti double-satisfaction): credential count walk attested (CU-017/CU-018 idioms) but unbuilt in this reject-all arm — no surviving path weakens on it
- Continuation-output lookup at the proxy address (lines 61-65): full-address data-equals walk attested (CU-028 idiom) but unbuilt — covered by the fail-closed posture
- Continuation inline-datum requirement (lines 67-69): output-datum reads attested (CU-018 idiom) but unbuilt — covered by the fail-closed posture
- Value-preservation equality (lines 71-74): extensional spelling attested (bidirectional keyed policy/token map walks with data-equals in both directions — demonstrated by the lane 53 r3 focused review, correcting the r2 "no enumeration" claim); the arms using it are unbuilt, so Call/Upgrade stay rung (b)
- Call arm's withdrawal-from-logic-credential check (lines 79-80): membership spelling attested (split LIST-DATA/CONSTR-DATA MOVEs build the Script Credential Constr for the count probe — demonstrated by the lane 53 r3 focused review's closed_docs credential probe, correcting the r2 "no construction" claim); the full arm is unbuilt. Call arm fails closed (CBL-28 rung b): artifact rejects all Calls, stronger than source
- Call arm's continuation-datum equality legs (lines 83-84): datum compares attested but unbuilt — covered by the same fail-closed posture
- Upgrade arm's continuation-datum legs (lines 91-92): datum compares attested but unbuilt — lane 53 fail-closed the arm (CBL-28 rung b, `REJECT BECAUSE "UPGRADE CHECKS CANNOT BE VERIFIED"`); lane vector CU-038.mismatch-tag1 (owner-signed upgrade, empty outputs; source requires continuation output with the new datum) now rejects
- Upgrade redeemer field newLogicHash binds to UP-LOGIC-HASH but has no live policy consumer; bind retained to state the Constr 1 arity
- Net acceptance relation (CBL-28, lane 53 r2): strictly STRONGER than source on Upgrade (every owner-signed upgrade rejects) and on Call (reject-all); identical on datum presence and redeemer-shape rejection
- No parse/compile check run — barred by the lane work order; controller verifies

Lane uncertainties for the reviewer: I ran no parser or compiler (the ask bars builds/parsers; the controller verifies). Per the style guide's A6 caveat the locked-surface forms (USAGE DATA TAG, OPTIONAL, OCCURS DYNAMIC, EVALUATE MATCHING, qualified VALIDATE SIGNATURE) are expected to be rejected by today's pre-lock route. The redeemer wire shape (Call = Constr 0 [], Upgrade = Constr 1 [hash]) is read from the Scalus enum declaration order, not from an executed encoder — the same derivation convention CU-022/CU-037 used for this repo. CU-037 (Aiken variant of the same template) made the identical rung-a Upgrade / rung-b Call split; I matched it for template-level consistency, but per-unit reconciliation is the controller's call.

## cardalog

- Call leg fail-closed (CLG-17(b)): withdrawal-from-logic-credential proof (source:79-80) has no locked/pre-lock relation; call_tag(0) kept, no clause selects it; leg always rejects where source conditionally accepts.
- Upgrade leg strictly wider: continuation-datum guards logicHash==newLogicHash and owner-unchanged (source:91-92) inexpressible; only the owner signature (source:88) is retained.
- Shared single-proxy-input double-satisfaction guard (source:53-59) inexpressible: no own-inputs-by-credential enumeration relation.
- Shared continuation-output lookup and inline-datum requirement (source:61-69) inexpressible: no output/inline-datum relation.
- Shared value-preservation guard (source:71-74) inexpressible: no value relation.
- Own-input lookup tx.findOwnInputOrFail(ownRef) (source:51) has no locked relation; its address/value feed only the inexpressible guards above.
- Redeemer payload newLogicHash (source:31) not decoded: redeemer-payload clause heads unattested (CLG-15); no call site since its only use (source:91) is inexpressible.
- Datum schema module proxy_datum_v1 and the locked forms themselves are accepted-pending-route (A6): not resolvable/parseable at base commit; check not run by this lane (controller verifies; never execute corpus code).
- Source error strings (source:95-104) are diagnostics with no on-chain counterpart; rejection is ordinary clause failure (LD-D1).
- Net acceptance relation (CLG-17): neither weaker nor stronger than the source overall — strictly wider on the Upgrade leg (gapped shared and continuation guards), strictly narrower on the Call leg (fail-closed); as stated in the artifact header (.clog:79-83).
- Redeemer tag dispatch (tx_redeemer_constr/1 + the LD-D3 predicate/argument/determinism directive forms) is pre-lock-attested / authority-sanctioned supplemental only, not fixture-attested — pending-route on the locked surface (CLG-12, CLG-15).

Lane uncertainties for the reviewer: Posture judgment: Upgrade leg kept expressible-subset (CLG-17(a)) rather than fail-closed, on the CU-037 precedent (same contract's aiken row, same language, this wave) that the owner-administration leg's trust anchor is the owner signature; the gapped continuation/value guards make it strictly wider and are fully disclosed. Flagged for the queued senior review. Constr numbering (Call=0, Upgrade=1) rests on Scalus declaration-order Data derivation per the CU-022 precedent, not an executed encoder (corpus code is read/hash only). Datum module name proxy_datum_v1 mirrors the CU-037 sibling; controller should reconcile if the registry pins a different name.

## karda

- Redeemer dispatch (Call vs Upgrade, scala:76-92) inexpressible: the locked policy receives no redeemer (KRD-15(4)); the owner-signature guard therefore fires on Call spends too, which the source does not demand.
- LogicNotInvoked withdrawal check (scala:79-80) dropped: no sanctioned withdrawals TxInfo view or ScriptCredential construction on this surface (KRD-15(5)/(6)).
- MultipleProxyInputs double-satisfaction guard (scala:56-59) dropped: no input traversal view by credential.
- MissingContinuation and ContinuationMustHaveInlineDatum (scala:61-69) dropped: no output traversal or OutputDatum inspection.
- ValueMustBePreserved (scala:71-74) dropped: no output/input value views.
- Call-arm continuation-datum equalities LogicHashChanged and OwnerChanged (scala:83-84) dropped: continuation datum unreachable.
- Upgrade-arm continuation-datum equalities LogicHashMismatch and OwnerChanged (scala:91-92) dropped: continuation datum unreachable.
- ProxyRedeemer enum (scala:28-31) untranslated: no redeemer type exists in the locked form.
- ScriptHash datum-field spelling open (scala:26 logicHash): module record relies on the family's script-hash type; only PubKeyHash/POSIXTime constrType spellings are attested (authority 947-953).
- Net acceptance relation (KRD-17): neither weaker nor stronger - weaker on Upgrade accepts (structural legs dropped, source Upgrade accepts are a subset of artifact accepts); on Call it adds the owner signature and drops the structural legs, so source Call accepts without the owner signature are rejected (incomparable).
- No route/compile check run (ask forbids running parsers or compilers; controller verifies) - locked-form artifact recorded accepted-pending-route per style-guide verification note.

Lane uncertainties for the reviewer: ProxyDatumV1 is imported, not inlined (KRD-14); its logicHash field needs a script-hash constrType type, and the locked contract attests only PubKeyHash and POSIXTime spellings (authority lines 947-953). I followed the CU-037 sibling precedent (same template) recording the family's script-hash type as an open spelling; the controller's integration gate resolves the actual installed-module spelling. No syntax route check was run: the ask forbids parsers/compilers, and the style guide's verification note records the route rejects locked forms at this base commit (A6 accepted-pending-route), so conformance is by inspection against the fixture, authority LD-K1/K2/K3, and guide rules KRD-01..KRD-19. The stated net acceptance relation is my manual analysis of the two policies, not a machine-checked equivalence claim.

## pascard
- Lane l88 r27 (batch B3, verified centrally):
- RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): The pre-conversion Upgrade arm is fail-OPEN: owner-signed upgrades are accepted without the continuation checks the source demands — continuation output present, value preserved, datum carrying the new logic hash with the owner unchanged (UpgradeableProxyValidator.scala:56-74,86-92) — value-proven by r27 battery CU-038.prefail (1 accept-of-reject row at default and -O1, pinned pluc). The honest guard data is the source redeemer `Upgrade(newLogicHash: ValidatorHash)` (:28-31): the rotation target the continuation datum must carry. The proposed replacement binds `constr 1 (newLogicHash: ValidatorHash)`; redeemer fields admit only Bytes or Integer, so `pascard check` and `pascard compile` (default and -O1) refuse with the located diagnostic `CU-038…pascard:91:29: error: [PASC-EP-E008] redeemer field 'newLogicHash' takes type Bytes or Integer, not 'ValidatorHash'`. The withdrawal observation (Call), the continuing-output datum reads, and the value preservation stay inexpressible; Call stays fail-closed (56-zero nobody). `pascard parse` still exits 0. R27 battery CU-038.json verifies the refusal (CLAIM-VERIFIED RECORDED-GAP).

- Withdrawal/logic-invocation check (source :79-80): the surface leaves withdrawal checks unrendered (CU-037 precedent), so the artifact carries no logic-invocation leg.
- Own-input lookup tx.findOwnInputOrFail(ownRef) (source :51) has no form on this surface — plumbing whose consumers (:57 credential, :63 address, :72 value) are the recorded gaps above
- Single-proxy-input count (:56-59) inexpressible — no input-set access or counting [CAP:INPUT-ENUM]
- Continuation-output lookup and inline-datum requirement (:61-69) inexpressible — no output scanning (PAS-15(6)/(8)) [CAP:OUTPUT-SCAN]
- Value preservation (:71-74) inexpressible — no Value ops (PAS-15(12)); ValuePaidToAtLeast deliberately not substituted (different policy) [CAP:VALUE-SUM]
- Call-branch state checks (:83-84) inexpressible — no continuation-datum access, no record-field equality (PAS-15(11)) [CAP:DATUM-NESTED]
- Upgrade redeemer payload newLogicHash (:31) has a constructor-payload carrier on this surface; target-hash check (:91) stays unspelled [CAP:HASH-BLAKE]
- Source failure-message strings (:95-104) are diagnostics with no carrier on this surface (PAS-15(4): no reject(...)); no policy lost
- Source constructor (UpgradeableProxyValidator.scala:29) stays renamed on this surface — call is a reserved word of the PasCard lexer (src/pascard/lexer.mll:38); rendered Invoke at declaration position 0, so the wire ABI (Call=0, Upgrade=1) is unchanged
- Upgrade branch net weaker than source: any owner-signed tx accepted, including value-extracting ones (:88 kept; :91-92 dropped)
- Call branch net stronger than source: rejects all, including source-valid Calls (fail-closed nobody, PAS-19(b)) — liveness loss recorded
- Nominal coarsening: ValidatorHash→PaymentKeyHash (logic_hash) and PubKeyHash→PaymentKeyHash (owner) — 28-byte 56-hex shape kept, nominal type not
- Net acceptance relation vs source spend entry: neither weaker nor stronger overall (Call strictly stronger, Upgrade strictly weaker); source's stake-side logic script is a separate validator absent from this source file and is not rendered

Lane uncertainties for the reviewer: Posture split follows the CU-037 sibling-unit precedent (its SPEND fail-closed / UPDATE owner-gated): Call fail-closed, Upgrade keeps the expressible owner gate; the queued senior review may prefer fail-closed Upgrade too, since the owner-signed superset admits value-extracting txs the source forbids. Sibling .abas/.clog/.karda lanes for this same unit were writing into the shared directory concurrently; per PAS-20 the controller should reconcile posture and net-relation wording across the unit's five artifacts. Parse gate: not run by this lane (lanes never build); the controller's round-1 gate rejected the as-authored artifact on the reserved-word constructor (PASC-P5-E010 at :108:21), the reviewer reproduced that diagnostic and verified the Invoke rename parses clean (exit 0), and the controller re-records the gate after this revise (expected parsed-clean, not parse-rejected-route-prelock — a6/accepted-pending-route inapplicable per review F-1b).

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), SignedBy(owner); 2-arm constr dispatch. Verdict battery pairs-3.json CU-038 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.
## Lane 90 r31 RECORDED-GAP conversion appendix

- Lane 90 r31 (corpus ledger): RECORDED-GAP. Fail-open Upgrade path (guard-free on the Upgrade continuation, value-preservation, inline-datum, and logic-invocation legs (UpgradeableProxyValidator.scala:59-92); the pre-gap form ACCEPTED an owner-signed teaching spend with no continuation output and no logic-script withdrawal, which the source REJECTS (MissingContinuation :61-65, LogicNotInvoked :79-80); pre-gap form ACCEPTED a source-shaped spend the source REJECTS, value-proven r34-batteries/CU-038-cardano-foundation-template-upgradable-p.prefail.log CLAIM-NOT-VERIFIED default/-O1); the guard has no locked-surface form, so the converted form states the honest Upgrade continuation preserves value and owner guard with the inexpressible UpgradeContinuationPreservesValue operand and refuses with located KARD-E2905 instead of shipping (no artifact at check/compile default/-O1; r34-batteries/CU-038-cardano-foundation-template-upgradable-p.log CLAIM-VERIFIED).
