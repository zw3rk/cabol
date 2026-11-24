# LIMITATIONS — CU-183-marlowe-example-zero-coupon-bond-variant

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Principal/repayment payout delivery to the role-payout validator is not expressible (no probe reads outputs at non-own script addresses); keyed fail-closed legs reject after the expressible prefix (CBL-28(b)).
- Continuation state tag (Constr 0 vs 1) is unprobeable (no whole-inline-datum read); narrowed but not closed by the deadline-carry leg.
- Probes are instance-blind over outputs at this script (CU-142 first-output narrowing); single-output census assumed.
- Conservation reads the lovelace component only (CU-040 ADA-only gap class); the bond moves ADA only.
- WS-ROLE-CURRENCY and WS-OWN-HASH remain VALUE SPACES deployment placeholders (CBL-30(3)); as shipped deposit arms reject fail-closed, close arms stay exact. — R4-P2 (2026-10-13): WS-ROLE-CURRENCY is external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH — this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- No parse/build run: prohibited by the work order; controller verifies.

Lane uncertainties for the reviewer: The parser could not be run (ask forbids it; controller verifies) — the locked-surface forms are expected to be rejected by the current pre-lock route per style-guide A6; sibling CU-169's identical shapes establish the expectation but I did not reproduce the diagnostic. The datum-shape divergence from CU-169 ([minTime, deadline] vs [minTime]) is the source-driven relocation; the controller may need to reconcile the other CU-183 languages to the same datum shape (CBL-29 unit-consistency). The ambiguous-span close case is exact only on source-reachable states (standing When implies minTime < deadline); the banner states this. Reader-model line numbers were re-verified in this session and intentionally differ slightly from CU-169's banner (e.g. TimeInterval inclusive endpoints at Types.hs:154-155 here, 151-152 there).

## pascard

- Both relative:240 timeout fences unexpressed: upper-bound requirements with no evidenced upper-bound Validity predicate (CU-139 notLapsed precedent; StartsAtOrAfter/StartsAfter would invert the fence) - arms fail-open in time.
- Relative fence base unexpressable even as a value: marlowe-cli resolves relative:240 to creation wall-clock +240s (Types.hs:672-679); no clock or arithmetic on this surface (PAS-10, PAS-15(11)); no source-fixed deadline exists to carry.
- timeout_continuation close has no form - including the row's tested fail-closed close before the fence (yaml:162-170) and the lender's 2 ADA refund close after it (yaml:177-186); no Close arm declared (Marlowe no-input reduction, not an input constructor).
- Authorization is incommensurable: datum-party SignedBy replaces role-token presentation (disclosed trust-model substitution, PAS-21(3)).
- Settlement is incommensurable: at-least payment to the counterparty key replaces the exact, balance-capped role payout (PAS-12 widening kept).
- Deadline datum fields dropped (CU-142 no-dead-fields precedent), unlike sibling CU-169 which carried absolute deadlines; net datum is 5 fields.
- Driver operations, including the ShouldFail/Sleep delayed-timeout steps, are harness effects, untranslated (PAS-15(14)).
- ADA token pin (empty currency/token) implicit - no token-identity carrier; Marlowe state/merkleization machinery untranslated; stand-in datum ABI, not the Marlowe datum.
- Parse gate not run by this lane (ask bars parsers/compilers); controller verifies.

Lane uncertainties for the reviewer: No parser/build run (barred by the ask; controller verifies) - the artifact is shell 2 (route register), expected to parse per the style-guide parse-gate note, but that is unverified by this lane. base-commit 2c2700dcc4b9... taken from the eight same-wave Marlowe pascard cells (grep-verified identical); git not run per the ask. Datum-shape divergence from sibling CU-169 (deadline fields dropped) is forced by the variant's source having no deadline literals - relative fences resolve against the driver's wall clock (marlowe-cli Types.hs:672-679, read in-session) - and is disclosed in the header; controller reconciles per unit. Lane id wave-cu-0183-pascard follows the wave-dominant convention (six of eight siblings; CU-169/175 use w6-cu-NNN). Reviewer left 'queued' per PAS-21(1).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(lender), SignedBy(borrower); 2-arm constr dispatch. Verdict battery pairs-4.json CU-183 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 20 contexts.

## adabasic

- Parse route NOT run: 'dune exec adabasic -- parse' is forbidden to this lane (ask: no parsers/compilers, controller verifies); artifact uses only fixture/authority/W6-sibling forms, so A5/A6 accepted-pending-route handling applies to the controller's run.
- Deposit legs fail closed (REJECT): role authorization, exact amount match, pay to role payout (Semantics.hs:599-616), and continuation advance are inexpressible (no role construct, no output/value access, no datum); net relation: artifact strictly stronger than source - it accepts nothing.
- Timeout gates not rendered: only Ctx.ValidityStart is exposed (LD-A3), no validity-interval spelling (ABA-20), no sanctioned fence literal (ABA-16/FAM-2); the strictly-before fence mapping is documented from Semantics.hs:620-630, not coded.
- Role-payout redemption (Withdraw yaml:144) is a spending boundary on a second script -- the separate role-payout spending validator (role token required in valueSpent; withdrawn by spending the payout UTxO, Run.hs withdrawFunds) -- whose legs are inexpressible (ABA-08/ABA-20), not a rewarding-purpose boundary; the role-token mint (:21-27) is the one true purpose gap (minting). Both are recorded gaps, disclosed in the header purpose key.
- No USES/DIM: Marlowe state plus merkleized continuation cannot be a locked-surface schema (CU-142 precedent); policy constants stay documented source literals (ABA-24(3) not triggered: no leg reads a datum).
- VERIFICATION.md and LIMITATIONS.md not written: lane law limits this lane to the one artifact file; gap record lives in the artifact's provenance comments and in this result.

Lane uncertainties for the reviewer: Relative-fence semantics are grounded in ParametrizedMarloweJSON.hs:152-158 ({"relative": N} -> now+N ms, one Now per decode) and CLI/Types.hs:660-679; I did not trace which live harness entrypoint supplies Now at Initialize, so 'creation time + 240 s' is the loader's documented semantics, not an executed observation. W6 Marlowe siblings (CU-169/175, my structural precedents) were reviewed in W6 round 1 (CU-169 REVISE, corrected by its revise lane and ACCEPTed at round 2; CU-175 ACCEPT); this cell's own r1 corrections are recorded above. (Controller reconciliation 2026-09-30: the sections' original closing line claimed the W6 Marlowe siblings CU-169/175 were 'untracked and unreviewed at HEAD'; they were reviewed in W6 round 1 (both ACCEPT) and this cell's own r1 corrections are recorded above.) Header 'reviewer: queued' per ABA-24(1); only the controller fills it after ACCEPT.

## karda

- No redeemer/action dispatch on the locked surface (KRD-15(4)): one body serves all Marlowe input arms; sound only redeemer-blind.
- Contradicting time fences unenforceable: deposit arms need an upper-bound fence (Semantics.hs:623), close arms an inclusive lower-bound fence (Semantics.hs:627, KRD-16 >= reading); only tx[`validity;`from] is a documented view (KRD-15(5)/(6)).
- Role-token presence authorization reads tx value/mint (Safety/Transaction.hs:167-171) - unsanctioned traversal on this surface.
- Role-token mint is a minting purpose; a minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08) - recorded, not translated (CU-084/CU-201 posture stands).
- MarloweParams rolesCurrency (CurrencySymbol identity) has no locked literal spelling (KRD-12/KRD-15(1)); the datum mirror carries it as marloweParams (as in the source datum) - validator-parameter application is a recorded gap, not relocated. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Net acceptance relation: strictly stronger than the source - the artifact rejects every transaction.
- Intentional deviation: single .karda artifact with the gap record in its slash-comment header (W6 sibling convention; no separate LIMITATIONS.md), and no syntax-route run per the ask's no-build/no-parser rule.

Lane uncertainties for the reviewer: The karda syntax route was NOT run: the ask forbids running parsers/builds, and the style guide's verification note records that at the campaign base the route still rejects the locked surface (accepted-pending-route per checklist A6) - the controller verifies at the wave integration gate. Reviewer field is 'queued' per KRD-19(1), to be filled only by the controller after ACCEPT. The relative-timeout resolution (240 s added to one getPOSIXTime Now) is grounded in the pinned driver's rewriteTimeouts (marlowe-cli/cli-test/Language/Marlowe/CLI/Test/Contract/ParametrizedMarloweJSON.hs:152-168, 315-325); the concrete resolved instant is deployment-dependent by design, which the artifact states rather than invents. All sibling line citations (Semantics.hs, Types.hs, Safety/Transaction.hs) were re-verified directly in the pinned repo copy during this ask.

## cardalog

- Role-token-custody authorization (input_from_party) has no locked-surface relation; tx_signer/2 has no faithful target — carried on no-clause carriers, never silenced (CLG-15/17b)
- Deposit custody, onward role payouts, stage relock, and custody release need input/own-output/value relations none of which are attested — carried on no-clause carriers
- Absolute timeout values are runtime-resolved (relative: 240 at creation); the artifact expresses the fence only relative to the datum-carried resolved value — no tip/clock relation exists on the locked surface
- tx_redeemer_constr/1 dispatch and the datum module are pre-lock/pending-route forms (CLG-15): artifact is accepted-pending-route (A6); no route check could be run — none was permitted
- The post-fence close the source accepts (lender's 2 ADA refund) is rejected by this artifact: net relation is stronger than the source, disclosed per CLG-17
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:262-294, eleven declarations) for the tag/selector/carrier relations: authority-sanctioned supplemental forms that no canonical `.clog` (FC00–FC07) uses yet (CLG-12; already noted in the artifact header :239-241 — this bullet lands it in LIMITATIONS.md per the rule and the CU-207-r2/CU-145/CU-182 convention); the `integer` type atom is pre-lock FC05 vocabulary (dispatch.clog:7) and `tx_info` is the style guide's own CLG-12 example type — pending-route with the whole artifact (A6).
- Records correction (W6 r1 review, non-blocking nit): the artifact header's source citation "add literals 60-62" is off by one — the deposit add/and pair sits at yaml :61-63 (`deposits:` :61, `add: 50000000` :62, `and: 3000000` :63; :60 is the role_token line); the values and both 53000000 folds are correct. The header text is hash-pinned, so the corrected citation is recorded here rather than edited into the artifact.

Lane uncertainties for the reviewer: Two judgment calls the senior review should scrutinize. (1) Datum-carried timeout fields vs the pascard sibling of this same unit, which declared none (its surface has no time predicate, so it dropped the fences as unenforceable); cardalog's locked fixture shape expresses datum-carried deadline fences, so I spelled them and disclosed the cross-language divergence for controller reconciliation (CLG-18). (2) The close tag Constr 2 is a lane-chosen encoding of the driver's pinned empty input list — the CU-169/CU-170 'no close tag is invented' premise ('no op exercises it') is false for this row; dropping the shape would drop the row's namesake behavior. Tags 0-2 are equally lane-chosen encodings of pinned input-list shapes. Fence-edge disclosure carried: deposit fences are spelled over the interval start, so a window strictly containing the timeout passes the spelled fence where the protocol raises the ambiguity error (CU-182/CU-169 one-tick class).



## r31 battery appendix (lane 90 r31, recorded gap)

- Value battery r31-batteries/CU-183-marlowe-example-zero-coupon-bond-variant.prefail.json run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the timeout close the scenario drives to success).
- Converted form refuses: r31 battery r31-batteries/CU-183-marlowe-example-zero-coupon-bond-variant.json (expect_compiles false, refusal KARD-E2905 unknown function `MarloweTimeoutClose`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: the Marlowe input/timeout interpreter (When reduction, Close refunds).
