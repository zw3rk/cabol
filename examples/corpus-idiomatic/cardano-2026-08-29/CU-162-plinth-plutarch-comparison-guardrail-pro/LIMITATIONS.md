# LIMITATIONS — CU-162-plinth-plutarch-comparison-guardrail-pro

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Guardrail rule join prunRules (197-232) unexpressible: pfix merge over two dynamic lists - no list-length intrinsic and no user-defined recursion on the locked surface (CBL-25); keyed fail-closed leg (CBL-28(b)).
- Changed-params read pasMap + punsafeCoerce (ConstitutionSorted.hs 258-260): no map read/lookup primitive on this surface (the CU-137/CU-143 map gap class).
- Config Data argument (273-275) has no carrier: one-argument USING boundary (LD-C3, LOCK 45); datum relocation unavailable - a ProposingScript carries no script datum; disclosed-placeholder rule inapplicable (no expressible consumer; CU-143/CU-145/CU-063 law). Config recorded, not silenced.
- Integer predicate loop (50-66), rational cross-multiplication loop (103-121), ParamList pairwise recursion (169-186) live inside the gapped join; no COMPUTE emitted - a dead arithmetic would misstate enforcement (CU-164 law).
- Net acceptance relation (CBL-28): strictly stronger than source - accepts exactly the tag-2 TreasuryWithdrawals proposals the source accepts; rejects every ParameterChange proposal including compliant ones the source conditionally accepts; other action tags and non-proposing purposes reject identically to the source's perror.
- pcheck unit wrapper (32-33) and punsafeCoerce decodes are host machinery, not policy - not translated (A7).
- Parse/compile checks not run (work order forbids parsers/builds in lanes); controller verifies at the integration gate.

Lane uncertainties for the reviewer: 1) Lane id uses the short form w5-cu-0162-cabol (same-wave CU-143 precedent) because the full CBL-30(2) slug is 58 chars and overflows Area B at 73 columns; controller should reconcile with coverage.jsonl. 2) ProposalProcedure/GovernanceAction/ConfigEntry wire shapes are pinned from the repo's own sibling modules and test builders (ConstitutionConfig.hs sha256 77615f26...; Test/ConstitutionSorted.hs 33-43, 108-110, 213) - same repo and commit, read this session, disclosed in the banner as outside the row-pinned hash. 3) GOV-ACTION is declared opaque (multi-tag EVALUATE dispatch); no locked precedent declares a LINKAGE item with two accepted tags, so the tag-0+tag-2 combination is a flagged composition. 4) No parser/build/compile was run (ask forbids); accepted-pending-route per A6, format audited only with awk/grep text checks (0 tabs, col-7 stars, USAGE@32 matching LOCK, code lines <=72). 5) Banner reviewer (76) and sha256 (87) lines exceed 72 exactly as accepted precedents CU-086/CU-143/CU-164/CU-214.

## pascard
- Lane l88 r27 (batch E3, verified centrally):
- RECORDED GAP: Vacuous (fail-closed placeholder-signer posture rejects every transaction, including every source-accepted governance action); located refusal, no artifact ships
- Honest guard ProposingScriptAuthorizesParameterChange (PProposingScript gate + ParameterChange rule run, ConstitutionSorted.hs:246-265); proposing-context narrowing stays below the expressive subset (PAS-05), and the gate renders without a purpose clause, the purpose traveling in the header only (gap 13).
- Battery refs: r27 battery CU-162.prefail.json (gap proof vs the compiling form, runner reports CLAIM-NOT-VERIFIED: vacuity (two source-accepted governance actions, both rejected)) and CU-162.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Proposing purpose: clauseless shell 1 carries the purpose in the header only (purpose casts ship; the body wires zero clauses to it), never swapped to spending (PAS-03, gap 13); the artifact is accepted-pending any future proposing route.
- Whole source policy inexpressible: proposing-context narrowing (only evidenced `as` downcast is SpendingScript, PAS-05), governance-action constr read left unmapped, merge-join and predicate-list walks (gaps 6/7), bounds spell through >=, = and not (x = y) combinations (gap 11); rational cross-multiplication stays unspelled (gap 11) [CAP:ARITH].
- Config redeemer-slot parameter unrelocated: no list/map record spelling (gaps 9/6); stays a documented deploy-time parameter; no rule or param-id literal invented (A7) — deviation from the PAS-21(3) datum-relocation default, disclosed in header.
- No redeemer enum declared: the source dispatches no redeemer constructor (its redeemer slot is the config, read only). The slot read (ConstitutionSorted.hs:275). So PAS-18 raises no wire position to protect.
- Posture fail-closed rung (b): bare accept barred (a fail-open guardrail authorizes unverified parameter changes); single path guarded by the PAS-21(3) 56-zero placeholder signer require — net relation strictly stronger (rejects every tx; disclosed liveness loss).
- Plinth twin ConstitutionSortedPlinth.hs cited only to corroborate action indices 0/2 (:164-165, :170); outside the row-pinned hash; recorded variant, not translated.
- Parse gate not run (ask forbids parsers/builds); route-register shell-1 forms expected to parse per the style-guide parse-gate note — controller verifies per A5/A6.

Lane uncertainties for the reviewer: 1) Posture call: fail-closed (b) over CU-084-style documented fail-open because a guardrail accepting everything authorizes unconstitutional parameter changes; PAS-19 says review sets the posture when the whole policy is inexpressible — a reviewer preferring bare accept gets a strictly weaker artifact, flagged. 2) Shell: 1 (clauseless) over same-repo sibling CU-164's shell 2 because proposing has no purpose clause (sibling was spending); const-in-shell-1 is route-register-evidenced (FC01-refund), not a hybrid. 3) PAS-21(3) datum-relocation default not taken for the config parameter — disclosed deviation, CU-143/CU-084 precedent. 4) Action names ParameterChange/TreasuryWithdrawals corroborated from the Plinth twin, outside the row-pinned hash. 5) Parse gate NOT run (ask forbids parsers/builds); shell-1 forms expected to parse; controller verifies per A5/A6.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(signatory zero-key const). Verdict battery pairs-2.json CU-162-plinth-plutarch-comparison-guardrail-pro agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-162-plinth-plutarch-comparison-guardrail-pro.abas` with [ABAS-E2279] at line 95 (the `DIM ProposalInputs AS Integer = Ctx.Inputs` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the proposing envelope plus sorted merge-join and ParamValue predicates per the line-1 header guard, which the DIM line itself names.
- PROPOSING purpose not rendered: PROPOSING CONTEXT validators spell and evaluate on this surface (probe ABA-20-proposing.abas); the file is a spending shell (intended record, unshipped).
- Script-info access unexposed (ABA-08): the ProposingScript envelope gate and the governance-action-index dispatch (:250-265) are unobservable on this surface.
- General iteration and recursion refuse (refusing probes ABA-13-foreach.abas, ABA-20-recursion.abas); bounded loops and named FUNCTIONs spell (probes ABA-13-foreach-ok.abas, ABA-20-function-ok.abas) but cannot carry the prunRules sorted merge-join, the int/rational predicate folds, or the recursive ParamValue tree (ParamList nesting); the expressible subset is empty, so nothing of the policy is translated.
- No USES/DIM: the source has no spending datum and its configuration rides in the script-argument position (repo harness applies [config, ctx] directly, test/Constitution/Test/ConstitutionSorted.hs:232-239); a stand-in datum module would fabricate a counterpart-less construct (ABA-03); relocation into a spender-supplied datum is disclosed and refused (ABA-24).
- Net acceptance relation (intended record, unshipped; exercised on a different purpose): the source's TreasuryWithdrawals arm is itself an unconditional fail-open leg (:263).
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 95; no artifact is produced. The earlier "parse gate not run" expectation is superseded.

Lane uncertainties for the reviewer: 1) Naming action indices 0/2 as ParameterChange/TreasuryWithdrawals is grounded in the repo's own sibling dispatch (ConstitutionSortedPlinth.hs:165-171, read this session), not a ledger-spec file; the indices themselves come from ConstitutionSorted.hs:255,263. A reviewer preferring bare indices can drop the Conway names without changing semantics. 2) The `purpose:` value wraps over three comment lines (CU-060 precedent); all 12 template keys remain present in order. 3) Reviewer key written plain `queued` per WORK-ORDER-TEMPLATE §7 (CU-143's longer queued note is not followed; CU-060 and the template are). 4) The parse gate (`dune exec adabasic -- parse`) was NOT run — the ask forbids parsers/builds (L-4); expect possible accepted-pending-route handling (A5/A6) by the controller. Statement inventory is identical to landed CU-060 (no USES/DIM/SELECT CASE).

## karda

- No proposing combinator on the locked surface (KRD-15(2); frozen extension list) — no entry registered, nothing exported, no imports (KRD-17 no-export; CU-201/CU-084/CU-060).
- ScriptInfo/proposal/governance-action extraction (:245-266) unspellable: no sanctioned ScriptInfo view (KRD-15(6)), no constructor dispatch (KRD-15(4)), no data-map traversal.
- Sorted merge-join prunRules (:197-232) unspellable: pfix recursion and three-way id-comparison branching have no surface form (KRD-15).
- Rational arms (:103-121) unspellable: cross-multiplication needs * (unattested anywhere in karda corpus code; CU-010 disposition); no equal-denominator surrogate written.
- ParamValue four-way dispatch and ParamList pairwise recursion (:156-187) unspellable (KRD-15(4) + recursion); PParamAny constant-True arm recorded, not spelled (KRD-15(8)).
- Integer-arm kernels take actual/expecteds by parameter (CU-084/CU-060 device): the traversal and dispatch that produce them are the recorded gaps; empty-vector &/ behavior unattested (source base case True, :65).
- MinValue/MaxValue spelled with the corpus-normalized >= (source operand order kept for MaxValue); <> is the attested inequality spelling.
- Guardrail config parameter: no locked destination (KRD-19(3); no datum module on a non-spending path) — named contract parameter only, wire shape pinned from ConstitutionConfig.hs.
- No time fence in source (verified by search this session) — KRD-16 helper pins do not arise.
- Net acceptance relation stated in-artifact: neither weaker nor stronger as a policy — no entry deployed; accepts nothing and rejects nothing on-chain.
- Syntax route check not run (ask forbids parsers/builds); accepted-pending-route per A6, re-verify at wave integration gate.
- Plinth twin ConstitutionSortedPlinth.hs (sha256 cc221c36) recorded as the row's unselected variant (W1-selection convention), not translated; it grounds the action indices cited.

Lane uncertainties for the reviewer: 1) Route check NOT run (ask forbids parsers/compilers): locked-form artifact, accepted-pending-route per A6 (style-guide verification note); controller verifies at the integration gate. 2) Disposition call: following CU-060/CU-084, spellable arm kernels are rendered under no-export; a reviewer preferring CU-201's zero-code shape would delete the three kernels, net relation unchanged. 3) Empty-expecteds base case (source True, :65) rides &/, whose empty-vector behavior is unattested on this surface — recorded, not claimed. 4) The cabol sibling registers a tag-dispatch proposing validator (its surface has the boundary forms); karda has no proposing combinator, so the unit's languages currently state different net relations — flagged for controller reconciliation (the CU-164 precedent). 5) Base commit 2c2700dc taken from the unit's sibling artifacts; the ask did not state one. 6) Test/twin/config-type citations are same-repo files outside the row-pinned hash (twin sha256 cc221c36, config types 77615f26), read and hashed this session.

## cardalog

- Proposing purpose head: no locked constructor (would-be proposing_script/2 unattested in every canonical .clog); purpose preserved via header record, never swapped to spending_script (would invert the gate).
- Proposal-procedure governance-action decode — constructor index and fields (ConstitutionSorted.hs:250-252): no attested relation on the locked surface.
- ChangedParameters wire map (256-261): no tx-map or data-carried-map relation (CU-084/CU-143 records).
- Sorted merge-join over config and changed params (197-232): pfix two-list recursion excluded (CLG-15); no join construct; count/sum pre-lock single-list only (CLG-11).
- Integer/rational/list predicate walks (42-146, 156-187): no Data decode relation, no elementwise list recursion; cross-multiplication `*` unattested (arithmetic sweep: only infix `+`).
- Vacuous/outright-accept arms (65, 87, 121, 145, 184, 187, 228, 263) unreachable without the purpose and decode vocabulary — no expressible conjunct.
- Guardrail config parameter: recorded, not relocated or instantiated (CLG-19.3); no literal fabricated.
- Net acceptance relation: strictly STRONGER than the source — every context rejects (reject-all, CLG-17 b); artifact must not be deployed in the source's place.
- Whole artifact accepted-pending-route per A6; this lane ran no check-route verification (forbidden by work order) — only hash verification and read-only text sweeps were run.

Lane uncertainties for the reviewer: Accepted-pending-route (A6): the locked fixture itself fails today's check route (HARNESS.md baseline 2026-09-22) and per the work order this lane ran no builds, parsers, or compilers — the controller verifies. The Conway governance-action index facts (ParameterChange = 0 with ChangedParameters as field 1; TreasuryWithdrawals = 2) are grounded in the pinned snapshot's Scalus on-chain enum (scalus-core .../plutus/v3/Contexts.scala:516-526), cited off-surface rather than from plutus-ledger-api; they only record what the source dispatches on and do not affect the clauseless body. Reviewer field left `queued` per CLG-19.1.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: the PROPOSING purpose (the source's sole endpoint): no proposing combinator exists (the KRD-15(2) amendment keeps proposing recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03).
- Unblocks at: R3 purposes (a proposing combinator).
- Net acceptance relation: no entry is registered — the artifact deploys nothing on-chain; it accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): the PROPOSING purpose (the source's sole endpoint): no proposing combinator exists (the KRD-15(2) amendment keeps proposing recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03). Unblocks at R3 purposes (a proposing combinator). R4-P2 parameterization finding: the guardrail config parameter has no consuming entry on this row — the artifact is a lambda library whose kernels take their operands as lambda binders, and a `params:` declaration without a stated entry would still refuse (KARD-E2832) and would be documentation-only surface (the KRD-19(3) gap class); when the proposing combinator lands, the config re-expresses through KRD-29 + deployment sidecar to the extent its values are integer Data (identity members stay KRD-12/SUB-PARAM-1-forbidden).
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The ChangedParameters read ("no map read/lookup primitive on this
  surface") is LANDED (R4-MO ship): `map-value-of-key` reads the wire map
  as a raw Data operand; values unwrap via `data-as-integer` /
  `data-as-bytestring`; equality rides `data-equals`
  (`test_mo_mint_shape_accepts_single_token_policy` value-tests the
  raw-Data map path).
- The config x changed merge-join (pfix two-list recursion) stays the
  CLG-15-class residual (not a keyed-read form); the cardalog cell's
  missing data-carried-map relation is cardalog-side posture, unchanged.
- No artifact byte change — correct posture.
