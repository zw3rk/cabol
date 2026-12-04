# LIMITATIONS — CU-176-marlowe-example-cfd-with-oracle

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Continuation state tag unreadable (no whole-datum probe): every advancing arm rejects fail-closed after its expressible prefix (CBL-28(b)).
- Refund/settlement delivery to role-payout validator unreadable: second-price arm and S1/S2/S3 closes reject fail-closed; the S0 close is decision-exact (accounts empty).
- Deployment placeholders WS-ROLE-CURRENCY and WS-OWN-HASH (CBL-30(3), VALUE SPACES): as shipped the advancing arms and funded closes reject fail-closed; substituting deployment values recovers the strictly-stronger-than-source relation stated in the banner. — R4-P2 (2026-10-13): WS-ROLE-CURRENCY is external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH — this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Model datum omits boundValues (three outer Lets are contract constants, folded to WS- constants) and pins accounts via script-value probes - disclosed model encodings.
- Multi-input Marlowe transactions collapsed to one redeemer per transaction - disclosed; does not weaken the acceptance relation.
- Conservation probes read lovelace only (ADA-only gap class); the source moves Token "" "" only.
- Net acceptance relation: S0 close neither weaker nor stronger (decision-exact); all other arms strictly stronger (expressible prefix exact, then keyed reject); as shipped, fail-closed.

Lane uncertainties for the reviewer: Reviewer should confirm: (1) line-width - 22 code lines exceed col 72 (max 76), byte-matching CU-171's shipped convention (its same-category lines are 73-76); flag if strict 72 is wanted. (2) The settlement arithmetic (scaled product/min) is described in banner/paragraph comments but not COMPUTEd - same posture as accepted sibling CU-171 (its CHECK-SECOND-PRICE also never computes the difference); the whole settlement suffix is covered by the SETTLEMENT REFUND DELIVERY keyed leg. (3) The convention anchor CU-171 is a same-wave untracked sibling (possibly not yet senior-reviewed); cross-references to CU-142/CU-169 carried. (4) No unit LIMITATIONS.md written - the W6 sibling units record gaps in the artifact banner (keyed fail-closed legs + net acceptance relation sections); the controller may reconcile if it assembles per-unit LIMITATIONS files. Parser/compiler NOT run per the ask (controller verifies; locked forms are expected rejected by today's pre-lock route, A6).

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (margin arms accept with no deposit, price values uncarried); located refusal, no artifact ships
- Margin honest guards PartyPostsTwentyAdaMarginDeposit and CounterpartyPostsThirtyAdaMarginDeposit: exact-match deposit legs (Semantics.hs:684-697); no deposit-amount spelling; past-fence deposits close via timeout continuations (yaml:74, :87).
- Oracle honest guards OracleReportsAdaUsdPriceWithinBounds / OracleReportsUsdAdaPriceWithinBounds: choice values stay uncarried — the oracle-choice legs stay outside the surface spelling register.
- Battery refs: CU-176.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-176.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Four upper-bound arm fences (1929587625000 :190-191, 1961123625000 :188-189, 2024195625000 :186-187, 2087267625000 :184-185) unexpressible: only effective-lower-bound validity views are evidenced (StartsAfter/StartsAtOrAfter); every arm is fail-open in the upper direction (Semantics.hs:623).
- Settlement unexpressible end to end: revaluation let (:100-116) needs value-of-choice + arithmetic (PAS-15(11)); three-way direction branch (:118-122/:151-155/:183) needs if/then/else (PAS-15(5)); min caps and loser-to-winner role-account pays (:131-149, :164-182) have no carrying form; the let-bound notional/margins (:41-48) stay uncarried, not dead consts. [CAP:ARITH] [CAP:OUTPUT-SCAN]
- Deposit arms fail-open on amount: EQUAL-deposit match (Semantics.hs:685) into the depositor's own role account has no surface form (no value-received accessor; PAS-12 bars output scans). [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- No state threading (PAS-15(3)): arms fireable in any order, without a prior margin, price reports in either order.
- Close-payout distribution via the Marlowe payout validator and the driver's Withdraw ops (:323-335) untranslated: no second program (PAS-01), no script-address payment form.
- Driver operations and balance expectations (:3-32, :193-343), incl. scenario quotes 1200000/:281 and 700000/:305, are harness effects (PAS-15(14)) and not instantiated.
- Trust-model change disclosed: role-token possession replaced by datum-named key signatures — incommensurable, neither subsumes the other (PAS-19/PAS-21(3)).

Lane uncertainties for the reviewer: Parse gate NOT run — the ask forbids builds/parsers/compiles (controller verifies; `dune exec pascard -- parse` not executed). Shell 2 carries no era clause, same as the CU-019/CU-029/CU-041/CU-112 DOs in PAS-17(2). The direct sibling CU-171 (same repo/commit, translated 2026-09-30) is same-wave with reviewer queued — I follow its conventions as the row family's established shapes, backed by the PAS-17(2) accepted DOs, not by an acceptance verdict of CU-171 itself. No program name was pinned by the ask; `MarloweExampleCfdWithOracle` is derived from the unit slug per PAS-14 on the CU-171 pattern. Fence-grouping wording is finer than CU-171's two-group header (each fence cited with the when-block it closes); the header as first shipped misattributed three of the four fences — corrected in W6 review round 1 to the indent-verified attributions (1929587625000/1961123625000 close the deposit whens :50/:62, 2024195625000/2087267625000 the choice whens :77/:90).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(party), SignedBy(counterparty), SignedBy(oracle), StartsAtOrAfter(1645590825000), StartsAtOrAfter(1645590885000); 4-arm constr dispatch. Verdict battery pairs-3.json CU-176 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 20 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 191 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM MarginDeposits AS Integer = Ctx.Inputs); the gap is margin deposits and oracle choices (input scan) per the line-1 header guard.
- All four redeemer arms below are REJECT records. The source conditionally accepts the scenario's input events at their stages (record, not a claim). This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Role-token authorization and stage discrimination: no role construct on the surface, stage state rides the unobservable Marlowe datum; signer-leg substitution refused (CU-146 rule, FAM-2/ABA-16).
- Redeemer payload binding (choice name/number, deposit account/amount/token) beyond LD-A4 bare-REDEEMER selection: recorded gap.
- Settlement algebra (Lets, scaled multiply/divide by 1e12, choice observations, gt/lt, min-capped pays): needs state/value/output access the surface does not expose (ABA-08/ABA-20).
- Six POSIX-ms timeout fences: only Ctx.ValidityStart exposed, the ValidityEnd<bound fence attests per ABA-21-validity-end-fence.abas but the literal-bound timeout combinations go beyond it, no sanctioned constant-literal spelling for the POSIX-ms bounds (FAM-2) — recorded gaps, not rendered dead guards (CU-169 rule).
- Role-payout redemptions (the test's Withdraw operations :323,:335) spend the role-payout PlutusV2 validator (marlowe/src/Language/Marlowe/Scripts.hs:12-14; typed as a spending validator in marlowe/test/response-to-audit-report.md:2071-2090) — a second spending boundary outside this single-validator stand-in: recorded gap (ABA-20 capability gap, not a purpose gap). The role-token mint (:25-32) is a minting-purpose gap. Both disclosed in the purpose header.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 191; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Posture and shape mirror the in-flight same-repo sibling CU-171 (deposits+choices contract => IDeposit/IChoice/INotify arms); the controller reconciles the unit's five languages. Reject-message texts reuse CU-171's leg-level texts — shared message texts across same-family units are CU-169/CU-175 precedent. W6 cells carry no per-cell VERIFICATION.md/LIMITATIONS.md (only the five language files, controller-owned records); gap disclosure lives in the provenance comments per sibling convention. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 191; no artifact ships. All forms fixture/authority-sanctioned and byte-matching CU-171's code block.

## karda

- Fail-closed posture (KRD-17(b)): the policy admits nothing; net acceptance relation is strictly stronger than the source — it rejects every transaction.
- No redeemer carrier (KRD-15(4)): one body serves all Marlowe IDeposit/IChoice/INotify input arms.
- Contradicting time fences (upper-bound choosability vs inclusive lower-bound timeouts) enforceable only as an unsound mix; unspelled.
- Choice bounds, ChoiceId equality, let/value_of_choice/division settlement, Pay and re-lock machinery are interpreter-internal, outside the locked surface.
- Role-token authorization reads tx value/mint — unsanctioned traversal (KRD-15(5),(6)); source has no signature leg.
- Role-token mint driver op has no artifact: a minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08) — recorded gap stands (CU-084/CU-201 posture); re-derivation against the landed boundary is open, not pursued in this lane.
- Driver operations (wallets, balance checks, Prepare/AutoRun, Withdraw via the role-payout validator) are off-chain and untranslated by design.
- MarloweData field types and the roles-currency validator parameter have no locked spelling — recorded gaps (KRD-12, KRD-19(3)), datum module itself supplied by the installed MarloweDataV1 stand-in. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.

Lane uncertainties for the reviewer: Reviewer field is `queued` per KRD-19(1) — only the controller fills it after ACCEPT; this artifact is not self-accepted. Syntax route NOT run: the ask forbids parsers/compilers, and per the style guide's verification note the base-commit route rejects locked forms anyway; the artifact follows accepted-pending-route (A6) like all prior-wave karda artifacts, awaiting the wave integration gate. Sibling artifacts cited slightly divergent Semantics.hs spans (CU-170 vs CU-171); I re-verified every citation directly against the pinned copy this ask (fences 623/627-628/630, applyAction 684-705, refundOne 527-539/594-598, Types.hs Party 122-125, Value 202-204/207-208, Obs 225-226, inBounds 494-495, ToData 1118; Safety/Transaction.hs 147-156/167-171/241-247) and used my own verified numbers.

## cardalog

- No token-custody relation: Marlowe role-token input authorization unverifiable; tx_signer relocation to datum declined as a trust-model change (CU-169/170/171 reasoning)
- No redeemer payload channel, no value-of-choice accessor, no arithmetic: reported prices and the 'Value in second window' derivation uncarried; settlement unexpressible end to end, min-cap and partial-pay semantics uncheckable
- No input-value read: EQUAL-matched deposit amounts (20000000/30000000) not verified; multi-input applies have no tag in the flat alphabet
- No own-output relation: stage relocks and timeout-close releases uncarried; no close tag invented
- Datum module cfd_oracle_state_v1 is lane-declared; schema modules are not resolvable products at the base commit (A6 accepted-pending-route)
- Single artifact file only per lane law: no SOURCE.md/LIMITATIONS.md written; all disclosures carried in the % header per W6 sibling convention

Lane uncertainties for the reviewer: This appears to be the unit's first artifact: no CU-176 sibling-language files existed to cross-check per-unit consistency (git status and examples/ listing show only CU-169..175); the controller reconciles the unit across its five lanes. Route status is accepted-pending-route per A6 (locked surface rejected by today's dune check route, HARNESS 2026-09-22 baseline); per the work order I ran no builds/parsers/compilers - only the ask-named shasum -a 256 check (passed, matches b9d709dd...ce956) plus static text checks. The source yaml pins no validity-interval edge semantics; the residual start-vs-end fence-edge class is disclosed in the header, not silently resolved. Sibling CU-171 cites Semantics.hs:601-603 for the non-positive-pay arm; my own grep at the pinned commit pins the guard at :601 and ReduceNonPositivePay at :603 - same reading, my citations are grep-verified.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Applied-contract step legs over opaque Marlowe records: value battery CU-176-marlowe-example-cfd-with-oracle.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `MarloweStepAdvancesContract` at
check/compile (default and -O1) with no artifact shipped (battery
CU-176-marlowe-example-cfd-with-oracle.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
