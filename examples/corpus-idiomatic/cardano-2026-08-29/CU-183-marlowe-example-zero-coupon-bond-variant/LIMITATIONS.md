# LIMITATIONS — CU-183-marlowe-example-zero-coupon-bond-variant

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Principal/repayment payout delivery to the role-payout validator is not expressed (no probe reads outputs at non-own script addresses was the Wave 3d finding; not re-derived in Wave 3e); keyed fail-closed legs reject after the expressible prefix (CBL-28(b)).
- Continuation state tag (Constr 0 vs 1): the whole output datum read CALL "read-output-datum" now ships (Wave 3e-1), so the former unprobeable claim and its probe CAP-03 are retired; the leg is expressible but this unit was not re-derived in Wave 3e and stays a recorded gap on the payout-delivery bullet above.
- Probes are instance-blind over outputs at this script (CU-142 first-output narrowing); single-output census assumed.
- Conservation reads the lovelace component only (CU-040 ADA-only gap class); the bond moves ADA only.
- WS-ROLE-CURRENCY and WS-OWN-HASH remain VALUE SPACES deployment placeholders (CBL-30(3)); as shipped deposit arms reject fail-closed, close arms stay exact. — R4-P2 (2026-10-13): WS-ROLE-CURRENCY is external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH — this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- No parse/build run: prohibited by the work order; controller verifies.

Lane uncertainties for the reviewer: The parser could not be run (ask forbids it; controller verifies) — the locked-surface forms are expected to be rejected by the current pre-lock route per style-guide A6; sibling CU-169's identical shapes establish the expectation but I did not reproduce the diagnostic. The datum-shape divergence from CU-169 ([minTime, deadline] vs [minTime]) is the source-driven relocation; the controller may need to reconcile the other CU-183 languages to the same datum shape (CBL-29 unit-consistency). The ambiguous-span close case is exact only on source-reachable states (standing When implies minTime < deadline); the banner states this. Reader-model line numbers were re-verified in this session and intentionally differ slightly from CU-169's banner (e.g. TimeInterval inclusive endpoints at Types.hs:154-155 here, 151-152 there).

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (amounts pinned only by spent datum, relative-240 fence unenforceable); located refusal, no artifact ships
- Loan honest guard LenderDepositsFiftyAdaLoanExactly: lender-owned loan leg (zcb.yaml:38-40); no loan-amount spelling.
- Repayment honest guard BorrowerRepaysFiftyThreeAdaExactly: source demands exactly add(50000000,3000000); amounts pinned only via the spent datum here.
- The creation-resolved relative-240 deadline fence is unenforceable (timeout_continuation close); no relative-timeout spelling.
- Battery refs: CU-183.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-183.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Both relative:240 timeout fences unexpressed: the fence base is driver-resolved wall-clock +240s via RelativeTimeout getCurrentTime (marlowe-cli Types.hs:672-679) with no source-fixed deadline to carry (bullet below); the deadline-side view itself spells via EndsBefore over the Integer fence (CU-136 precedent) - arms fail-open in time.
- Relative fence base unexpressable even as a value: marlowe-cli resolves relative:240 to creation wall-clock +240s via someTimeoutToMilliseconds addUTCTime (Types.hs:672-679); no clock or arithmetic on this surface (PAS-10, PAS-15(11)); no source-fixed deadline exists to carry. [CAP:ARITH]
- timeout_continuation close stays undeclared - including the row’s tested fail-closed close before the fence (yaml:162-170) and the lender’s 2 ADA refund close after it (yaml:177-186); Close stays outside the artifact’s arm register (Marlowe input-free reduction, not an input constructor).
- Authorization is incommensurable: datum-party SignedBy replaces role-token presentation (disclosed trust-model substitution, PAS-21(3)).
- Settlement is incommensurable: at-least payment to the counterparty key replaces the exact, balance-capped role payout (PAS-12 widening kept).
- Deadline datum fields dropped (CU-142 precedent on dead fields), unlike sibling CU-169 which carried absolute deadlines; net datum is 5 fields.
- Driver operations, including the ShouldFail/Sleep delayed-timeout steps, are harness effects, untranslated (PAS-15(14)).
- ADA token pin (empty currency/token) implicit - no token-identity carrier; Marlowe state/merkleization machinery untranslated; stand-in datum ABI, not the Marlowe datum. [CAP:MINT]
- Parse gate not run by this lane (ask bars parsers/compilers); controller verifies.

Lane uncertainties for the reviewer: No parser/build run (barred by the ask; controller verifies) - the artifact is shell 2 (route register), expected to parse per the style-guide parse-gate note, but that is unverified by this lane. base-commit 2c2700dcc4b9... taken from the eight same-wave Marlowe pascard cells (grep-verified identical); git not run per the ask. Datum-shape divergence from sibling CU-169 (deadline fields dropped) is forced by the variant's source having no deadline literals - relative fences resolve against the driver's getCurrentTime wall clock via RelativeTimeout (marlowe-cli Types.hs:672-679, read in-session) - and is disclosed in the header; controller reconciles per unit. Lane id wave-cu-0183-pascard follows the wave-dominant convention (six of eight siblings; CU-169/175 use w6-cu-NNN). Reviewer left 'queued' per PAS-21(1).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(lender), SignedBy(borrower); 2-arm constr dispatch. Verdict battery pairs-4.json CU-183 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 20 contexts.
## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-183-marlowe-example-zero-coupon-bond-variant.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2103] at CU-183-marlowe-example-zero-coupon-bond-variant.abas:20:11 (expected end of line, found 'AS').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-20-infile-type.abas (ABA-20), ABA-20-or-and.abas (ABA-20), ABA-20-value-predicate.abas (ABA-20).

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



## r34 battery appendix (lane 90 r31, recorded gap)

- Value battery r34-batteries/CU-183-marlowe-example-zero-coupon-bond-variant.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the timeout close the scenario drives to success).
- Converted form refuses: r34 battery r34-batteries/CU-183-marlowe-example-zero-coupon-bond-variant.log (expect_compiles false, refusal KARD-E2905 unknown function `MarloweTimeoutClose`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: the Marlowe input/timeout interpreter (When reduction, Close refunds).
