# LIMITATIONS — CU-174-marlowe-example-escrow-with-collateral

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Continuation state tag unreadable (no probe returns an output's whole inline datum): all four advancing arms end REJECT BECAUSE "CONTINUATION STATE TAG NOT EXPRESSIBLE" (CBL-28(b)).
- Payout datum pin (rolesCurrency, role), Run.hs:775-781: no by-address datum read in the CALL table; wrong role datum at the payout passes the token-presence legs.
- Per-payee ADA split at the shared role-payout address unreadable (sums only): wrong split of the right total passes.
- Delivery legs are one-directional (>=): over-delivery passes where the source's exact refunds would reject.
- Marlowe multi-input transactions collapsed to one redeemer input per tx: batched inputs reject (stronger, disclosed).
- Probes read the lovelace component only (CU-040 ADA-only class); the state UTxO min-ADA overhead is not asserted.
- No mediator role-authorization paragraph: the mediator owns no input in this term (faithful omission, disclosed in-source).
- Off-chain scope: CreateWallet/Mint/Prepare/AutoRun/CheckBalance/Withdraw choreography dropped, disclosed (CBL-29); no minting policy rendered (role currency is MarloweParams.rolesCurrency).

Lane uncertainties for the reviewer: No parser/build/parse was run - the ask forbids it; the controller verifies, and locked-surface forms are expected to diagnose pending-route anyway (style guide A6). Deliberate, banner-flagged divergence: siblings CU-169/CU-171 left the payout delivery legs keyed fail-closed claiming no probe reads a non-own output; I verified sum-output-value-at-address exists in the CALL table (transform.ml:3623 dispatch, 1544-1562 guard) and took the CBL-28(a) expressed route (CU-170/CU-132 precedent), recording the datum-pin/split/>= residues as gaps. The unit's two delivery stories need review reconciliation. All Semantics.hs/Types.hs/Run.hs/transform.ml cites were read at the pin this session. As shipped (VALUE SPACES placeholders) every arm rejects except the stage-1 timeout close, which is decision-exact.

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (deposit arms accept with no deposit, every arm drops its timeout fence); located refusal, no artifact ships
- Deposit honest guard SellerPostsTenAdaCollateralDeposit. The seller role deposit (escrow-with-collateral.yaml:42-44); no deposit-amount spelling.
- Price/collateral honest guards BuyerPostsFiftyAdaPriceDeposit and BuyerPostsTenAdaCollateralDeposit; dispute/mediation honest guards DisputePaysTenAdaFromEachAccountToMediator, ConfirmClosesRefundingEachAccountBalance / AlrightClosesRefundingEachAccountBalance, ProblemReportTransfersFiftyAdaToBuyerAccount (yaml legs): exact-amount and into-account legs inexpressible. [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- Timeout fences dropped on every arm (past-timeout continuation close takes over, Semantics.hs:620-630; yaml:73-81, :111-118); no timeout-continuation spelling.
- Battery refs: CU-174.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-174.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Five per-state timeout fences (yaml:140-148) are upper-bound requirements with a shipped spelling (EndsBefore, CU-136); the arms stay dropped on state-threading and amount legs, so the fences are not instantiated and every arm is fail-open in time.
- No state threading or continuation-datum form: arms fire in any order, repeatedly, and without prior deposits; deposit amounts are fail-open (no value-received-by-script accessor).
- Payout-timing deviation: Marlowe close payouts via the payout validator and driver Withdraws (yaml:306, yaml:318) are untranslated (single program, PAS-01); at-least payments are demanded in the input-applying tx.
- Marlowe's redeemer is a dynamic input list; the seven-constructor enum is an artifact-side ABI (disclosed per PAS-18).
- Trust-model change: role-token possession replaced by tx signatures of datum-named key hashes (PAS-21(3) relocation; no key literals invented).
- collateralForfeit 20000000 is the spelled-out sum of the two 10000000 dispute party-pays (PAS-15(11): no arithmetic operators). [CAP:ARITH]
- Only headline payout floors are demanded; the collateral refunds at the EverythingIsAlright/ConfirmProblem closes are not demanded (disclosed).

Lane uncertainties for the reviewer: Source hash verified: shasum -a 256 on the pinned YAML equals 4d704e58...809fe exactly. W6 sibling CU-170's in-flight pascard was consulted for family consistency but is not accepted precedent; every form here is grounded in accepted artifacts (CU-112, CU-139, CU-142, CU-205) and the style guide. Reconciliation point for the controller: CU-169 carried never-read amount/deadline datum fields, while this artifact follows the CU-142 no-zero-consumption-fields rule (minimal 3-key datum). A reviewer could prefer demanding the collateral refunds at EverythingIsAlright/ConfirmProblem in addition to the price headline floor; only headline floors are demanded, disclosed in the header. Parse gate not run (lane law L-4): the file is route-register shell 2 and expected to parse, but mechanical verification belongs to the controller.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(seller), SignedBy(buyer); 7-arm constr dispatch. Verdict battery pairs-6.json CU-174 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 36 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 121 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM EscrowDeposits AS Integer = Ctx.Inputs); the gap is the five When stages (deposit/pay input scan) per the line-1 header guard.
- Reject-all record (ABA-22): every stage leg unexpressible (net relation stated in artifact). This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- No USES: no schema module resolves for the generic Marlowe state at this base (verified: no 'Marlowe' in test/family); in-file TYPEs cannot feed a DIM (probe ABA-03-nested-datum.abas) while in-file TYPEs spell for WITH DATUM AS and MATCH WHEN AS (probes ABA-20-infile-type.abas, ABA-20-sha2-ok.abas) — stage discrimination unobservable; the file's only DIM (line 121) is the refused Ctx.Inputs projection.
- Five POSIX-ms timeout fences (:148/:146/:144/:142/:140) are recorded gaps, not partial guards: lower-bound fences spell and evaluate (probe ABA-21-validity-start-fence.abas) and upper-bound fences spell (probe ABA-21-validity-end-fence.abas); what is missing is the POSIX-ms literal comparison against the fences (constant literals attest per probe ABA-16-const-bytes.abas only as values, FAM-2 open decision).
- Value movement unspellable (ABA-20): the two 10000000 collateral deposits, 50000000 price deposit/refund, and both 10000000 pays to the mediator need value predicates.
- No Ctx.Signers gate: every party/account is a role token; signer checks would swap the authorization model and require an invented identity (FAM-2/ABA-16, CU-146 rule).
- Redeemer list/merkleization wrapper (MarloweInput=[MarloweTxInput], MerkleizedTxInput, Scripts/Types.hs:85,:88-90) has no surface spelling beyond the scalar key view that spells per probe ABA-08-redeemer-key-view.abas; arms discriminate InputContent constructors only.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 121; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 121; no artifact ships. The locked-surface forms used are fixture/authority-sanctioned (LD-A4 SELECT CASE REDEEMER; ABA-12 totality). Sibling artifacts CU-169/170/171 are untracked in-flight files, not accepted precedent; I grounded each posture in the accepted W4 artifacts they cite (CU-141/146 read here) and in this session's own verification. VERIFICATION.md/LIMITATIONS.md are per-unit shared files outside this lane's one-artifact constraint — their required content is disclosed in this result for the controller to land.

## karda

- No redeemer carrier: Marlowe input dispatch IDeposit/IChoice/INotify (Types.hs:337-341, ToData tags :1118) has no locked spelling (KRD-15(4)) — one redeemer-blind body serves all arms, sound only because it admits nothing.
- Contradicting time fences (upper-bound choosability Semantics.hs:623 vs inclusive lower-bound timeout closes :627, ambiguity :629-630) cannot both be enforced; only the lower validity bound is a checked view (KRD-15(5)/(6)) — no fence spelled.
- Role-token authorization reads tx value/mint (Analysis/Safety/Transaction.hs:167-175, 241-247) — unsanctioned traversal, not spelled.
- No signature leg exists (role-token parties, Types.hs:122-126); relocating role names into signature-bearing datum fields rejected as a policy change, not a spelling.
- Deposit exact-match equality, account updates, payouts and re-lock, and the state threading across five whens (Semantics.hs:683-694) are interpreter machinery — unsanctioned.
- Role-token mint row (yaml:25-32): a minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08); CU-084/CU-201 no-export posture, disclosed (recorded gap stands) — re-derivation against the landed boundary is open, not pursued in this lane.
- MarloweParams roles-currency validator parameter has no locked spelling (KRD-12/KRD-15(1), KRD-19(3)); already datum-carried as marloweParams, gap recorded, no placeholder invented. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum-module field types (MarloweParams/State/Contract) have no attested locked spellings — recorded as the product datum library's implementation contract.
- Net acceptance strictly stronger than source: rejects every transaction; must not be deployed in the source's place.
- Syntax route not run (ask forbids execution); accepted-pending-route per A6 for the integration gate.

Lane uncertainties for the reviewer: Reviewer field stays 'queued' per KRD-19(1); the controller fills it only after ACCEPT. Syntax route NOT run: the ask forbids running parsers/builds, and per the style guide's verification note the base-commit route still speaks the pre-lock surface and rejects the locked fixture, so the artifact is accepted-pending-route (checklist A6) pending the controller's integration-gate re-verification. Sibling artifacts quote slightly divergent semantics line numbers; every line number cited in this artifact was re-verified against the pinned commit 99f432d this session (including Semantics.hs:736-738 applyInput and Types.hs:311-316 State), so my citations may differ from sibling prose where those were off by a line.

## cardalog

- No token-custody relation on this surface: role authorization of every input is gap-carried; tx_signer/2 has no faithful target for role parties
- No input/own-output value reads: deposit custody (EQUAL-match amounts per Semantics.hs:684-685), internal 50000000 ledger pay and stage relocks are gap-carried by no-clause predicates
- No redeemer-payload channel: choice name/owner/number and deposit amounts ride tags only; multi-input applies have no tag in this flat alphabet (disclosed ABI deviation)
- No role-keyed output relation: close payouts to both role accounts and the two 10000000 mediator pays are gap-carried; tx_output/2 is pkh-keyed only
- No close tag invented: the five timeout-continuation closes and the two unexercised inputs (everything-alright, seller-confirm) are covered by the fail-closed posture only
- Net acceptance: artifact is strictly stronger than the source (rejects every context, including all the source accepts); not deployable in the source's place
- Locked-form artifact is accepted-pending-route (A6): today's check route rejects the locked fixture surface; controller verifies
- Datum module escrow_collateral_state_v1 is lane-declared pending resolvable schema products (A6/CLG-15)

Lane uncertainties for the reviewer: Source sha256 verified by my own shasum -a 256 run (matches 4d704e58...c809fe). Campaign base commit 2c2700dcc4b9... taken from the sibling W6 artifacts CU-169..172 (git commands barred by the work order, so not independently checked). Semantics.hs citations verified by my own read of the pinned commit; the CU-212 gap-census / CU-169 role-payout records are cited through the CU-170/CU-172 headers I read, not those artifacts directly. Source narration slip disclosed: final driver comment :320 names the seller while its CheckBalance op :322-326 checks the Buyer at 82 (corroborates the buyer refund). Per the work order no builds/parsers/compilers ran; my checks were text-level greps and a Python structural scan, all reported as run.
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the Marlowe When-reduction, timeout-continuation, role-token value/mint and payout re-lock legs need the interpreter the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-174-marlowe-example-escrow-with-collateral.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-174-marlowe-example-escrow-with-collateral.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 EscrowTimeoutRefundsDepositor).
