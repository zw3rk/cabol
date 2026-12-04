# LIMITATIONS — CU-171-marlowe-example-contract-for-difference

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- No parser/build/compiler run - the ask forbids it; acceptance-pending-route checks are the controller's (A6).
- The redeemer tag numbering is the model's, not the wire's: the real Marlowe Input adds the NormalInput wrapper (Types.hs:1120) and numbers IDeposit/IChoice/INotify 0/1/2 - flattened one level like CU-169, disclosed in the banner.
- Marlowe's multi-input transactions are collapsed to one redeemer input per transaction (disclosed; does not weaken the net relation since every advancing arm rejects on its keyed leg).
- The scenario layer (wallets, role-token Mint, Prepare/AutoRun/Withdraw/CheckBalance, min-ADA accounting) is off-chain machinery and not translated; the role-payout validator is a second script outside this one-file artifact.
- Value-delivery legs (settlement payment, funded-close refunds) and the continuation state tag are keyed fail-closed: with deployment constants substituted the artifact accepts nothing the source conditionally accepts; only the S0 close is decision-exact.

Lane uncertainties for the reviewer: The parser/compiler was NOT run (the ask forbids builds/parsers/compilers; the controller verifies) - grammar-level acceptance of COMPUTE with +, nested EVALUATE MATCHING on REDEEMER and USAGE-DATA bind targets, and the nominal PIC X(14)/X(15)/X(21)/X(22) unwrap widths is argued from precedent (CU-169/CU-027/FC05, verified in-session) and flagged for review in the banner. The CU-169 cabol sibling cell appeared mid-task and is itself reviewer-queued, so its conventions (model tag numbering, NormalInput wrapper flattening, role-token authorization mapping) are followed but not yet review-blessed. State-tag, payout-pin and refund-pin gaps are classified CBL-28(b) on CU-169's ruling; a reviewer could plausibly demand a different rung for the S2/S3 continuation-tag gap (its forgery leads to a stranded state rather than extraction).

## pascard

- Lane l88 r27 (batch E3, verified centrally):
- RECORDED GAP: Fail-open (oracle reports and settlement fire with no prior margin; price and timeout legs dropped); located refusal, no artifact ships
- Party-deposit honest guard PartyDepositLocksTwentyMillionToScript (exact 20M party margin case, contract-for-differences.yaml:39-50): the upper-bound fences spell as EndsBefore over per-instance literals (see the :24 fence note); the gap rests on state threading, choice values and settlement arithmetic [CAP:VALUE-SUM] [CAP:ARITH].
- Battery refs: r27 battery CU-171.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: unfunded oracle report + unordered settlement) and CU-171.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Deposit exact-amount legs (Semantics.hs:685) unexpressible: no value-received-by-script accessor (PAS-12 bars output scans) - both deposit arms fail-open on amount. [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- Four upper-bound timeout fences (1929587625000 :181-182, 1961123625000 :179-180, 2024195625000 :177-178, 2087267625000 :175-176) left unrendered: the upper-bound view ships as EndsBefore over per-instance literals (CU-136 precedent); the artifact renders only the two lower-bound StartsAtOrAfter checks, so every arm stays fail-open past its upper fence; the literals are not carried as dead datum fields.
- Choice values (bounds 0..1000000000) uncarried: constructor payloads have carriers on this surface, but the choice-value lookup stays unspelled - constructors fix the event, not the price.
- Settlement unexpressible end to end: price comparison spells through the if-expression while let-bound differences need arithmetic (PAS-15(11)) [CAP:ARITH]; min-capped loser-to-winner role-account pays have no payment form; margins (20000000 :45, 30000000 :56) left uncarried rather than dead consts.
- No state threading (PAS-15(3)): arms fireable in any order, without prior margins, price reports in either order.
- Marlowe payout-validator withdrawals (yaml:312-326) untranslated: no second program (PAS-01), no script-address payment form.
- Driver operations and balance assertions (yaml:3-32, :184-334) are harness effects (PAS-15(14)); scenario prices 10000000/25000000 (:270, :294) not instantiated.
- Authorization is a datum-named key signature here vs role-token presentation in the source - incommensurable trust-model change (PAS-21(3)); net acceptance relation: weaker, with that one incommensurable axis (PAS-19 statement in header).

Lane uncertainties for the reviewer: 1) Lane id spelled wave-cu-0171-pascard per PAS-21(2) and sibling CU-170; sibling CU-169 used w6-cu-169-pascard - controller may normalize. 2) The window-gate time legs are new vs CU-169/170 (whose fences were all upper bounds); I grounded the inclusive reading in Semantics.hs:627 by reading the sibling file myself (same-repo, outside the row-pinned hash; disclosed in header) - the senior reviewer should confirm that reading. 3) LIMITATIONS.md/SOURCE.md were not written: the ask bounds this lane to one artifact file; the full gap record lives in the artifact header per the W6 sibling convention. 4) Parse gate NOT run - controller-owned per ask/L-4; the artifact is shell-2 route-register (no era clause), expected to parse per the style-guide parse-gate note, but that is expectation, not a run result.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(party), SignedBy(counterparty), SignedBy(oracle), StartsAtOrAfter(1645590825000), StartsAtOrAfter(1645590885000); 4-arm constr dispatch. Verdict battery pairs-3.json CU-171 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 20 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 153 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM CfdInputs AS Integer = Ctx.Inputs); the gap is margins/prices/settlement (state/value/output legs) per the line-1 header guard.
- Source acceptance (record, not a claim): the source conditionally accepts the scenario's input events at their stages (net acceptance relation stated in the provenance notes). This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- No USES: the Marlowe state plus continuation contract is unrepresentable on the locked surface (ABA-20); the file's only DIM (line 153) is the refused Ctx.Inputs projection.
- Role-token authorization inexpressible (no role construct); no Ctx.Signers gate rendered (FAM-2/ABA-16; CU-146 rule).
- Six timeout fences unrenderable: full validity interval has no locked spelling (ABA-20) and no sanctioned constant-literal spelling exists (ABA-16/FAM-2 open decision).
- Settlement algebra (choice observations, price difference, min-caps, capped pays) needs state/value/output access the surface does not expose (ABA-08/ABA-20).
- Role-payout withdrawals run on a second script -- the separate role-payout spending validator (role token required in valueSpent; withdrawn by spending the payout UTxO, Run.hs withdrawFunds) -- whose legs are inexpressible (ABA-08/ABA-20), not a rewarding-purpose boundary; the role-token mint is the one minting-purpose gap. Both are recorded gaps. (Post-acceptance controller fix 2026-09-30, mirroring the r1 reviewer-prescribed wording in the four revised adabasic siblings; the r1 review of this cell missed the mislabel.)
- Redeemer payload binding beyond bare constructor selection is unattested (LD-A4), so the two margin deposits and two price reports are not discriminated.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 153; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 153; no artifact ships. The CASE INotify arm documents a class the source itself always rejects (the contract defines no Notify action), so verdicts coincide there — stated in the arm. Unit-level VERIFICATION.md/LIMITATIONS.md/SOURCE.md were not written: the work order restricts this lane to the one artifact file, and the in-flight W6 siblings (CU-169/CU-170) show the same single-file shell while W1-W4 units carry controller-owned unit files — integration should add them as in prior waves.

## karda

- No redeemer/action dispatch on the locked surface (KRD-15(4)) - one body serves all arms, redeemer-blind soundness rule applied
- No upper-bound validity view; only the effective lower bound is documented (KRD-15(5)/(6)) - all six timeout fences inexpressible and datum-carried
- A minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08) - role-token mint disclosed, no entry registered for it (recorded gap stands, CU-084/CU-201 posture); re-derivation against the landed boundary is open, not pursued in this lane.
- No identity-literal spelling (KRD-12/KRD-15(1)) - roles-currency MarloweParams parameter recorded as gap, not relocated, not fabricated (KRD-19(3)). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum field types beyond PubKeyHash/POSIXTime have no attested locked spelling; MarloweDataV1 field types are the product datum library's implementation contract
- Route verification not executed per ask; artifact is accepted-pending-route and re-verifies at the integration gate (HARNESS.md A6)
- Posture KRD-17(b) fail-closed: body is `0b`; net acceptance relation strictly stronger — the artifact rejects every transaction, accepting nothing the source accepts and nothing it rejects.
- Off-chain CLI operations (wallet creation, CheckBalance, Prepare/AutoRun, Withdraw) are host machinery with no on-chain representation here; the role-payout validator is a second script outside this artifact.

Lane uncertainties for the reviewer: All Semantics.hs/Types.hs/Safety-Transaction.hs/yaml line citations were re-verified in this session against the pinned repo copy (hash-verified d0df1d14...f2e1b); four initially drafted cites were corrected off-by-one. The karda route check was NOT run: the ask forbids parsers/compilers, and HARNESS.md documents the base-commit route rejects locked-surface forms anyway, so the artifact ships accepted-pending-route (A6) for re-verification at the wave integration gate. CU-169's karda sibling (same wave, review queued) imports the same MarloweDataV1 module; module resolution follows the fixture convention and is asserted, not compiled here.

## cardalog

- Settlement, deposit custody, role-token authorization, chosen price numbers, and multi-input applies are inexpressible on the locked surface; recorded as gaps in the % header, never silenced (CLG-15).
- No LIMITATIONS.md file was written — the ask confines this lane to one artifact file; the gap census, net acceptance relation, and A6 notes live in the header per the CU-169/CU-170 cardalog convention.
- Datum module cfd_state_v1 is lane-declared pending resolvable schema products (A6, CLG-15).
- No traversal_bound/2 declared: the source defines no signature requirement, and an unused bound is a located error (LD-D2).
- Checks run this ask: shasum -a 256 source verification (matches d0df1d14...), forbidden-construct grep (none), percent-comment sweep (clean), textual paren balance 101/101 and 4 entry clauses. NOT run: the cardalog check/parse route, builds, or any compiler — prohibited by the work order; artifact is accepted-pending-route per A6, controller verifies.

Lane uncertainties for the reviewer: Same-wave cardalog siblings CU-169/CU-170 are themselves unreviewed (reviewer queued); their header conventions were followed and cross-checked against accepted prior-wave artifacts for the contested spellings — `<` via CU-204 (W1 ACCEPT), `>=` via the locked fixture, `>` via CLG-16/CU-166 — with acceptance states verified in coverage.jsonl. The spelled fences test the validity lower bound where the source tests interval end (cases) and interval start (waits); the residual edge/ambiguity class (AmbiguousTimeIntervalReductionError, :630) is disclosed in the header, not silently resolved. The .abas/.pascard siblings pre-existed; cross-language claims were read from them this session (one initial misstatement about the adabasic posture was corrected after reading it).

## karda r34 battery (CU-171)

- RECORDED GAP (lane 90 r31): REJECTED valid margin deposits the source ACCEPTS (contract-for-differences.yaml); converted to a located
  KARD-E2905 refusal (`CfdPaysPriceDifference`), no artifact ships. Gap proof:
  r34-batteries/CU-171-marlowe-example-contract-for-difference.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-171-marlowe-example-contract-for-difference.log (CLAIM-VERIFIED).
