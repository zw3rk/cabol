# LIMITATIONS — CU-175-marlowe-example-guaranteed-coupon-bond

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Advancing arms (guarantor, disbursement, coupon-1, coupon-2) reject keyed after the expressible prefix: no probe returns an output's whole inline datum, so the continuation state tag among the [minTime]-shaped states is unverifiable (CBL-28(b); CU-142/CU-169/CU-174 gap)
- Payout datum (rolesCurrency, role) at the role-payout address uncheckable: the CALL table has no by-address datum read (Run.hs:1058 shape unverifiable)
- Delivery legs are one-directional (>=): over-delivery passes, and the maturity step's guarantor/lender 54000000/62000000 split is unreadable - only address sums are readable
- Probes read the lovelace component only (CU-040 ADA-only gap class); contract moves Token "" "" only
- Marlowe input list collapsed to one redeemer per transaction: batched multi-input transactions reject where the source accepts (stronger, disclosed)
- Deployment placeholders (WS-ROLE-CURRENCY, WS-OWN-HASH, WS-PAYOUT-ADDR): as shipped every arm rejects except the T1 close, which is decision-exact; net acceptance relation stated per CBL-28 in the banner
- boundValues not carried in the datum: the head Lets (yaml 30-35) bind constant values before the first input, so quantities are pinned to folded constants (decision-equivalent, disclosed)
- Parse gate not run by this lane (L-4/A6); controller verifies

Lane uncertainties for the reviewer: Parse NOT run - the work order forbids lanes running parsers/builds (L-4); the controller runs the parse gate, and per A6 the locked forms are expected to be rejected by the pre-lock route. The deployed marlowe validator is a precompiled blob (Scripts.hs:9-10), so the policy was rendered from the pinned reference semantics module; every cited Semantics.hs/Types.hs/Run.hs line was read in this session at the row pin 99f432d8 (I re-derived sibling line numbers rather than copying them). Posture judgment: delivery legs follow CU-174's expressed rung (address fold) while CU-169 keyed the same legs fail-closed - CU-174's banner itself asks the unit to reconcile, so the reviewer may re-adjudicate. One redeemer tag (Constr 2) serves both coupon states because the source's two coupon cases are literally identical - disclosed in banner and LINKAGE comment.

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (guarantor arm accepts with no 62M escrow, every arm drops its fence); located refusal, no artifact ships
- Guarantor honest guard GuarantorPostsSixtyTwoAdaEscrowDeposit. The guarantor role deposit (coupon-bond-guaranteed.yaml:40-42); no escrow-amount spelling.
- Principal/interest honest guards LenderAdvancesFiftyAdaPrincipalExactly, BorrowerPaysFirstFourAdaInterestExactly, BorrowerPaysSecondFourAdaInterestExactly, BorrowerRepaysFiftyFourAdaPrincipalPlusInterest (yaml:152, :176): exact-amount legs inexpressible; timeout fences dropped on every arm. [CAP:VALUE-SUM]
- Battery refs: CU-175.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-175.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Five upper-bound time fences (1929587625000/1961123625000/1992659625000/2024195625000/2055731625000) uncarried as dead fields (CU-171/CU-172 convention): the upper-bound view spells via EndsBefore over the Integer deadline (CU-136 precedent), so the fence values are quotable but unenforced here; all arms fail-open in time.
- GuarantorDeposit arm fail-open on exact-amount and into-account legs: no value-received-by-script accessor (PAS-12); source matches exact deposits (Semantics.hs:683-694). [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- No state threading (PAS-15(3)/PAS-12): arms fireable in any order; nested-when preconditions and balance-capped partial pays (Semantics.hs:599-616, ReducePartialPay) unenforceable.
- Payouts demanded to party keys in the input-applying tx at-least; source settles exact balance-capped role payouts at the payout validator via makePayment with later Withdraws (Safety/Transaction.hs:145-156) — disclosed payout-realization deviation and widening.
- Authorization trust model changed: datum key signatures replace role-token presentation (Safety/Transaction.hs:167-175) — incommensurable, disclosed (PAS-21(3)).
- Role-token Mint operation (yaml:17-24) and close/escrow-refund payout distributions untranslated: one program per file (PAS-01), no script-address payment form. [CAP:MINT] [CAP:OUTPUT-SCAN]
- Driver operations and balance assertions (yaml:3-342) untranslated as off-chain test-harness machinery (PAS-15(14)).
- Parse gate NOT run — the ask forbids running parsers/builds; controller verifies. Mechanical textual checks (shell-2 clause order, branch punctuation, 9 requires, forbidden-construct scan, header fields) all executed and passing this session; shell 2 is the CU-169/170/171/172/174 wave arrangement expected to parse.

Lane uncertainties for the reviewer: Sibling divergence on dead datum fields: CU-169 (closest contract sibling) carries deadlines in the datum; the wave majority CU-171/172/174 uncarrries them — I followed the majority (fence values quoted in header only); a reviewer preferring CU-169's fidelity choice would add five dead Integer fields with no policy change. Same for amounts (consts per CU-170/172/174 vs datum fields per CU-169). The wallet-math reading (deposits funded from party wallets; escrow remainder to lender at close) is grounded in the driver's own CheckBalance trajectory (72->22, 42->92, 22->84, 24->86), not in running Marlowe. coverage.jsonl has no W6 rows yet; lane id w6-cu-175-pascard mirrors the same-wave sibling header form.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(guarantor), SignedBy(lender), SignedBy(borrower); 5-arm constr dispatch. Verdict battery pairs-6.json CU-175 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 32 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 152 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM CouponDeposits AS Integer = Ctx.Inputs); the gap is guarantee/fund/coupon/repay stages (deposit scan) per the line-1 header guard.
- Source acceptance (record, not a claim): the source conditionally accepts the five deposit legs in their live windows plus timeout continuations (net relation stated in-artifact). This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Role-token authorization has no surface construct; no Ctx.Signers gate rendered (would swap role auth for signatures and require an invented identity, FAM-2/ABA-16/CU-146 rule).
- Stage/state discrimination unobservable: no USES - the Marlowe state plus merkleized continuation cannot be carried by a locked schema (ABA-20, CU-142 precedent); the file's only DIM (line 152) is the refused Ctx.Inputs projection.
- Five timeout fences not rendered: full validity interval unexposed (ABA-20) and no sanctioned constant-literal spelling (ABA-16/FAM-2); the pinned strict reading (Ctx.ValidityStart < fence, Semantics.hs:620-630) is documented, not guarded.
- All value movements (deposits, funding payout, three coupon/repayment pass-throughs, guarantee refund) need value/output predicates the surface does not expose (ABA-08/ABA-20).
- Redeemer payload binding beyond LD-A4's bare REDEEMER selection and the MarloweInput/MerkleizedTxInput wrapper (Scripts/Types.hs:85-90) have no locked spelling. (probe ABA-08-redeemer-key-view.abas)
- Recorded gaps: role-payout redemptions (withdrawals) run on a second script -- the separate role-payout spending validator (role token required in valueSpent; withdrawn by spending the payout UTxO, Run.hs withdrawFunds) whose legs are inexpressible (ABA-08/ABA-20) -- not a rewarding-purpose boundary; the role-token mint is the one minting-purpose gap. (Post-acceptance controller fix 2026-09-30, mirroring the r1 reviewer-prescribed wording in the four revised adabasic siblings; the r1 review of this cell missed the mislabel.)
- Checks run this ask: shasum -a 256 (match), statement-layout grep, tab/trailing-whitespace/comment-prefix awk checks, golden-reference and Semantics.hs/Types.hs anchor verification. Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 152; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: The Coupon CASE intentionally spans two source stages (coupon 1 and 2) whose input content is identical - the redeemer algebra cannot separate them, only the contract's stage can; this class coverage is disclosed in-artifact. The golden reference coupon-bond-guaranteed.contract is cited for the five-When skeleton only (it scales constants to 100000000/5000000/300000..1500000). Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 152; no artifact ships. Reviewer field left 'queued' per ABA-24(1).

## karda

- Reject-all policy: no Marlowe ladder leg is enforceable redeemer-blind (dispatch, role-token presence, contradicting fences all unsanctioned) — KRD-17(b); artifact accepts nothing the source accepts (strictly stronger)
- A minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08) — role-token mint recorded, no artifact for it (recorded gap stands; KRD-15(2) minting half retired); re-derivation against the landed boundary is open, not pursued in this lane.
- No redeemer carrier — one body serves all five deposit arms and five timeout continuations (KRD-15(4))
- MarloweParams/State/Contract field types have no attested locked spellings (only PubKeyHash and POSIXTime attested) — product datum library implementation contract, gaps recorded
- Roles-currency identity literal has no frozen spelling (KRD-12/KRD-15(1)); validator parameter neither relocated nor left unresolved (KRD-19(3) gap). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Syntax route not run per the ask (controller verifies) — locked surface is accepted-pending-route per A6/HARNESS.md §Baseline route evidence

Lane uncertainties for the reviewer: The happy-path note that Close's refundOne returns the untouched 62000000 guarantee to the lender is narrative (verified machinery Semantics.hs:594 + scenario balances yaml:328-334), not a policy leg — no acceptance impact. base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f and date 2026-09-30 taken from same-wave W6 siblings CU-169/CU-170/CU-172 (git commands forbidden by the ask). CU-174 has no karda artifact yet, so no cross-unit Marlowe-collateral reconciliation was possible from this lane.

## cardalog

- Role-token custody authorization, deposit custody (input/own-output value reads), role payouts (pkh-keyed tx_output/2 gap), and relock/close outputs have no locked-surface relations: carried by declared-no-clause carriers; artifact is CLG-17(b) fail-closed, net acceptance relation stronger than the source (accepts nothing, rejects every context).
- Redeemer model is a flat five-tag alphabet: no payload channel (amounts/account/party ride the carriers) and no multi-input-apply encoding - disclosed ABI deviations per the CU-145/CU-170/CU-174 record.
- No close/timeout redeemer tag invented: all five timeout continuations (incl. the stage-2 explicit refund and the default close that releases collateral to the lender role) are covered by the fences plus the fail-closed posture.
- gcb_state_v1 datum module is lane-declared pending resolvable schema products (A6, CLG-15); locked-form artifact is accepted-pending-route - today's check route rejects the locked fixture surface.
- No traversal_bound/2 declared: the source defines no signature requirement (authorization rides role tokens), and an unused bound is a located error (LD-D2).
- Per the work order this lane ran no builds, parsers, or compilers; all verification was text-level (shasum, grep, find, in-shell string comparison) - the controller verifies the artifact through the product route.

Lane uncertainties for the reviewer: Display corruption hit several of this session's Bash/Read renderings, so every load-bearing fact was re-established via byte-exact in-shell comparisons or occurrence counts: source sha256 (session-start shasum, exact), source-path vs source basename (SOURCE-PATH-OK), paren balance 125/125, 5 heads/fences/tags/stages, 20x3 directives, stage constructors x3, zero role-token typo hits. Header line-number citations derive from the source Read at session start; constants re-verified (timeouts 152/154/156/158/176, deposits 203/226/257/280/303, lets 32/35); prepare-offset spans corrected once (263-266, 286-289, 309-312). The custody-ledger reading (collateral survives to close; lender keeps it on default) is my reasoning over Semantics.hs:594-598/606-616/691 plus the driver's exact wallet checkpoints, not yaml prose. base-commit 2c2700dc... taken from the accepted sibling artifacts (git commands forbidden this lane).
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the Marlowe deposit/timeout interpreter legs (When reduction, Close refunds, role-token value/mint) need the interpreter the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-175-marlowe-example-guaranteed-coupon-bond.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-175-marlowe-example-guaranteed-coupon-bond.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 CouponTimeoutClosesBond).
