# LIMITATIONS — CU-144-plutus-apps-use-case-multisig

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- n-of-m threshold (MultiSig.hs:62-65) inexpressible on locked surface (no loop ABA-13; no list count/element access; no AND/OR per ABA-20 table): rendered fail-closed REJECT, one message for the one inexpressible leg (ABA-22 rung b).
- Net acceptance relation: strictly stronger than the source; the artifact rejects every transaction, the source accepts when at least minNumSignatures configured signatories signed.
- ABA-24(3) parameter relocation not taken: signatories/minNumSignatures remain validator parameters, datum left unit as in source; relocation recovers no expressiveness because the consuming policy needs list traversal and counting.
- 1-of-m weakening alternative (datum key IN Ctx.Signers, CU-148 pattern) deliberately not taken: it would accept spends the source rejects (fail-open on the threshold).
- Off-chain lock/unlock endpoints (MultiSig.hs:80-100) dropped: client tx-builder code with no on-chain counterpart on this surface.
- traceIfFalse trace 'not enough signatures' has no separate on-chain trace spelling here; subsumed by the single REJECT message.
- Contract name `FamilyMultiSig` per round-1 reviewer adjudication (F-3; ABA-17 literal Family shape; CU-112 r1→r2 rename precedent); the CU-148 `PlutusApps*` naming ruling is in conflict and is referred to controller cross-unit reconciliation.
- Parse route not run by this lane (ask forbids parsers; lane law L-4): controller owns the A5/A6 parse/verify record.

Lane uncertainties for the reviewer: 1) Datum-relocation ceremony: I chose no USES/datum record (CU-032 precedent for m-of-n in this language) because relocated signatories/minNumSignatures could not drive any policy; a reviewer might prefer a MultiSigDatumV1 record carrying the two fields purely for forward compatibility. 2) Contract name: the round-1 draft followed the same-repo sibling CU-148 (PlutusAppsPubKey); round-1 review F-3 overruled that and the artifact now carries FamilyMultiSig per ABA-17 (CU-112 r1-to-r2 rename precedent) — see the adjudication bullet above; the CU-148 PlutusApps* conflict is referred to controller cross-unit reconciliation. [Recorded 2026-09-24 per w1-r2 R2-1.] 3) REJECT message uses the CU-017 'cannot be verified' family rather than CU-032's 'not expressible'; both precedented. Everything else is grounded: source sha256 verified this session via shasum -a 256 (matches controller pre-verification); purpose spending is unambiguous (spendUtxosFromTheScript, MultiSig.hs:95).

## cabol

- Validator parameter MultiSig{signatories, minNumSignatures} (makeLift) relocated into the spending datum: locked surface has no parameterized-validator construct (LD-C3) — instance/trust-model change per CBL-30(3), parameter selection moves to output-datum configuration.
- No list-length intrinsic (CBL-25): signatory table OCCURS 5 TIMES, loop bound literal 5 (FC03 canonical bound); signatories beyond 5 uncounted — net acceptance relation: accepted set is a subset of the source's (fail-closed direction) for >5-signer instances, neither weaker nor stronger for <=5-signer instances.
- Off-chain endpoints lock/unlock (Contract-monad tx assembly: mustPayToTheScriptWithDatumInTx, spendUtxosFromTheScript, mustBeSignedBy, submitUnbalancedTx) have no on-chain expression; only validate is translated.
- Source datum and redeemer are unit (); after relocation the datum carries the parameters (disclosed above) and the redeemer remains opaque/unused — boundary shape change, no policy change.
- Source doc note 'should not exceed length signatories' is a comment, not enforced on-chain even in the source; not translated as a check (no strengthening beyond source, A2).
- No time policy in the source; TxInfo TIME-RANGE kept as the locked anchor's typed field but unreferenced (CU-032 item-5 pattern).

Lane uncertainties for the reviewer: Parse/compile intentionally not run (lane law: controller verifies); locked-surface forms (USAGE DATA TAG n, OCCURS DYNAMIC, OPTIONAL, typed usages) are expected to fail today's pre-lock route per style-guide A6 — artifact follows the accepted pending-route posture of CU-032/CU-148/CU-041. The qualified CONTAINS on the OCCURS DYNAMIC tx-signatory operand merges two accepted precedents (CU-032 counted loop at lines 127-132; CU-041 qualified CONTAINS at lines 78-79) but no single accepted artifact exhibits the exact combination — queued for reviewer confirmation. The OCCURS 5 cap follows FC03/CU-032; if the controller pins a different bound for CU-144 cross-language consistency, the artifact needs re-issue. Sibling-language lanes for CC-0144 were not visible to this lane; cross-language consistency is controller-reconciled. Decoding of datum slots beyond the configured list length is compiler-defined (not verifiable here without a build).

## cardalog

- Validator parameter MultiSig (signatories list + minNumSignatures integer) has no locked construct; rendered as declared deployment relations multisig_signer/1 + min_num_signatures/1 with values fixed at deployment and no fabricated literals (CU-019 disposition, CLG-19.3). R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): min_num_signatures/1 is declarable as `:- param(min_num_signatures/1).` with its integer value bound at compile from the deployment sidecar (the locked-module compile publication stays the recorded A6/CLG-25 boundary); multisig_signer/1's key-hash values are identity — SUB-PARAM-1 forbids them in source AND sidecars — so the signer relation kept the clauseless deployment-fact convention until r7. R7 (lane 91, B4/CLOG-E3013): clauseless-called now refuses at check time, and :- param refuses at lowering (CLOG-LOCKED-ROUTE), so both relations keep their documented declarations with explicitly empty clauses (a literal 0 head where the out-mode threshold call needs a producer) — the guarded legs reject loudly with unchanged verdicts; the byte-freeze is superseded for this artifact.
- As written (no deployment facts) the entry accepts no context; for any instantiated deployment (S, M) the acceptance relation equals the source's count check — neither weaker nor stronger (CLG-17 net-relation sentence in header).
- traceIfFalse diagnostic text "not enough signatures" (source :65) has no attested relation; rejection is ordinary clause failure — the message is dropped.
- count/2 aggregate is route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05); the FC03:13 CLG-11 caveat is closed on this route.
- `dune exec cardalog -- check` accepts the locked module surface (CLG-21; re-gated at the L2A HEAD, exit 0 — see VERIFICATION); lowering remains accepted-pending-route per A6 (`cardalog compile` still refuses locked modules, CLOG-LOCKED-ROUTE).
- R29 (lane 94, ADDENDUM 16, supersedes the two bullets above): the unit is rewritten to the deployed instance S = {s1,s2,s3} / threshold 2 — signatories enrolled as frozen source facts (FC06 buyer precedent; SUB-PARAM-1 forbids key hashes only in sidecars), threshold via `:- param` + sidecar. `cardalog compile` (default and -O1) serves the applied instance, no audit warning. Battery `test/cardalog/corpus_batteries/CU-144-plutus-apps-use-case-multisig_battery.py`: 9 rows, b=2 d=5 disclosed=2 (datum/redeemer looseness: the source wraps both at type (), the artifact head ignores them). Class: PARTIAL.
- Off-chain PAB legs (contract loop :58-59, lock :80-86, unlock :90-100 incl. UTxO selection and mustBeSignedBy tx assembly) have no on-chain locked-surface counterpart and are untranslated (CU-148 precedent).
- Source states no validity-interval constraint, so none is added (no CLG-16 time-fence helper present in this source).

Lane uncertainties for the reviewer: Parameter disposition: I chose the CU-019 deployment-relation pattern over the CU-029/CU-148 zero-placeholder pkh fact because a zero placeholder cannot represent a signatory list of unknown length plus an integer threshold without fabricating a singleton signer set and a threshold value; the reviewer may prefer the placeholder idiom for consistency with CU-148. count/2 over a two-argument partially-instantiated goal (multisig_present(TxInfo, _)) mirrors FC03/FC05 pre-lock usage but is not fixture-attested; the future route's acceptance is unverified. LD-D3 directive forms and the locked entry spelling are authority-sanctioned but not resolvable at the campaign base (schema modules are not products yet); no route check was run — the ask forbade running builds/parsers/compilers (controller verifies), and the HARNESS.md baseline (2026-09-22) shows today's route rejects the locked surface regardless.

## karda

- Parameter relocation (KRD-19(3)): signatories and minNumSignatures travel as constrType fields of the decoded spent datum, not the script instance — signer-set/threshold selection moves to output-datum configuration (trust-model change); the per-parameter distinct script address of typedValidator ms does not survive.
- constrType field spellings unattested on the locked surface: signatories as a list of PubKeyHash and minNumSignatures as a bare arbitrary-precision integer (only PubKeyHash/POSIXTime attested); owned by the named-but-unbuilt MultiSigDatumV1 module record, gaps recorded per the adjudicated CU-019 FactoryDatumV1 convention.
- Source datum () replaced by a required-Just MultiSigDatum on every spend (KRD-15(3), combinator boundary) — a recorded deviation forced by the surface.
- Redeemer () never reaches the policy (KRD-15(4)); the source ignores it too, so no acceptance change.
- Off-chain client code (MultiSigSchema selectList, lock/unlock endpoints, utxosAt/spendUtxosFromTheScript/mustBeSignedBy, adjustUnbalancedTx/submitUnbalancedTx) has no locked-surface representation; only the on-chain validator subset is translated.
- FC03 count idiom's int' mask cast is pre-lock (KRD-15(5)); the count reduces the boolean membership mask with +/ directly.
- Source docstring invariant minNumSignatures <= length signatories (MultiSig.hs:51-52) is not on-chain policy there; not enforced here either — no invented guard.
- Net acceptance relation: strictly stronger than the source on any fixed signer set and threshold — the decision condition is the source's own (present >= minNumSignatures over the same operands) plus the required-Just datum demand; the S/m relocation to the spent datum is the separately disclosed trust-model change.
- Syntax route check not run (lane law: no builds/parsers); locked-surface artifact is accepted-pending-route (A6) — the base-commit route rejects the locked fixture per the style-guide verification note.
- MultiSigDatumV1 module must be provided at integration (resolved from the installed module set like the fixture's VestingDatumV1).

Lane uncertainties for the reviewer: 1) Sibling-lane tension: CU-025/CU-026 ruled a list-typed constrType field an unbridgeable gap, while accepted-practice CU-019 (pilot review O-6: 'named-but-unbuilt module ... convention, not fabrication'), CU-038 and CU-040 let the module record own unattested field spellings. I followed the CU-019 adjudication because CU-144's entire policy is then expressible via the style guide's own N-of-M count idiom (W1-selection.md picked this row as 'the simplest multisig row'); CU-025's refusal also had view-starvation grounds absent here. Flag for senior review. 2) int' excluded per KRD-15(5); the authority's own LD-K1 fragment reduces a boolean comparison vector, so +/ over the membership mask is the locked substitute. 3) Route check not run — the ask forbids builds/parsers; artifact is accepted-pending-route (A6). 4) MultiSigDatumV1 must be provided at integration (CU-019 convention).

## pascard

- Validator parameters (signatories, minNumSignatures) have no surface form and datum relocation was NOT taken: a relocated signatory set has no evidenced record-field type (PAS-04 closes field types to PaymentKeyHash/Integer; the CU-032 header records the set-typed datum field as unevidenced) — the PAS-21(3) instantiation placeholder stands in for the whole threshold policy; no key hash invented.
- Capability gap (W1 round-1 review, class 2): the source's m-of-n threshold over a parameter-held signatory set is inexpressible on this surface — no datum-held signer-set form (PAS-04), no non-const `CountUnique … in` operand and no non-literal `>=` RHS (FC03:6; PAS-15(11)); the original draft's dotted `Datum.signatories` operand and datum-field `>=` RHS were unsanctioned compositions and are removed. Phase 8 LD-P2 assigns bounded key-hash collections to count+array records rather than Pascal sets.
- Remaining sanctioned shapes were rejected on soundness, not silence: the FC03 const-set form needs fabricated signatory key hashes plus an invented threshold (A7/PAS-21(3) DON'T), and a single-key datum rendering (`SignedBy(Datum.signatory)` with minNumSignatures ignored) is fail-open for every m > 1 config (PAS-19) — the highest reachable rung is PAS-19(b) fail-closed with the disclosed placeholder.
- Source counts the parameter list with duplicates (`length (filter …) signatories`, MultiSig.hs:64): duplicate-entry configs (e.g. signatories [A,A], minNumSignatures 2) are source-legal but unrepresentable in any datum form — recorded per W1 r1 finding F-5; subsumed by the fail-closed posture.
- Source signatory list is unbounded (MultiSig.hs:48); the original draft's `max 8` set bound and `bounded 8` window no longer appear (the set forms are gone) — any sizing question is subsumed by the fail-closed posture.
- Net acceptance relation (PAS-19): strictly stronger than the source — the artifact accepts no transaction (the placeholder key cannot sign) while the source accepts iff at least minNumSignatures listed signatories signed.
- traceIfFalse "not enough signatures" message string dropped — no reject-with-message form on this surface (PAS-07).
- Off-chain endpoints lock/unlock (mkTxConstraints, utxosAt, spendUtxosFromTheScript, mustBeSignedBy, adjust/submit) not translated — wallet/PAB host effects; no procedures-as-effects or I/O.
- Parse gate NOT run by the lane (ask forbids parsers/compilers; controller owns verification). Post-correction expectation (W1 r1 REVIEW §6(4)): exit 0 / parsed-clean on the current route — the artifact is the accepted CU-019 shell-2 shape; controller re-runs the gate and records the round-2 mechanical state as parsed-clean, not pending-route (W1 r1 F-6).

Lane uncertainties for the reviewer: none open. Both W1 round-1 judgment calls were adjudicated: the set-typed datum field / dotted `CountUnique … in` operand / datum-field `>=` RHS compositions were ruled unsanctioned (class 2, blocking; a6_confirmed false) and the artifact was corrected to the fail-closed placeholder posture (CU-019 pattern); the PAS-17 shell-2 choice was confirmed. Round-2 review queued.

- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(signatory zero-key const). Verdict battery pairs-2.json CU-144-plutus-apps-use-case-multisig agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=9 accepts=2/2 rejects=5/7 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-144-plutus-apps-use-case-multisig_battery.py.
- Disclosure: deployed instance S={s1,s2,s3} enrolled facts + threshold 2 sidecar; datum/redeemer looseness disclosed (rows 7-8)

## r34-r35 (lane 94 r34 strict-shape rewrite, clarified r35 for review-r34 N1)
- Class: FAITHFUL tag-level, rows=9 accepts=2/2 rejects=7/7 dflt_o1_agree=True (r34: non-unit datum/redeemer reject via the tag-0 head pinning).
- Battery: test/cardalog/corpus_batteries/CU-144-plutus-apps-use-case-multisig_battery.py (rows 7-8 match at tag-level).
- Clarification (N1): the artifact pins the constr tag only (datum_constr_tag(D, 0), tx_redeemer_constr(0)), not arity — same-tag non-unit shapes (Constr 0 [I 1] as datum or redeemer, review-r34 Q1/Q2) accept here while the source () wrap rejects: CU-148 tag-level precedent, disclosed tag-level gap. The "fails to decode" wording is fixed: it holds for tag-level mismatches, not same-tag shapes.
