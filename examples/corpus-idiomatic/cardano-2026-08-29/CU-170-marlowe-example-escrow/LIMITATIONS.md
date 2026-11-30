# LIMITATIONS — CU-170-marlowe-example-escrow

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Locked-value legs are one-directional (>=): the source's chain-level conservation comparison is unreadable in this pin, so over-locking continuations may pass (potentially weaker on that leg).
- Redeemer carries one Marlowe input per tx: batched multi-input transactions reject where the source accepts them (choreography never batches; disclosed).
- State UTxO min-ADA overhead (the 2 ADA creation deposit) is not asserted - not an account balance.
- Choice identities are numbered 1..6 by the disclosed table; no textual choice names in the redeemer.
- WS-OWN-HASH/WS-ROLE-POLICY/WS-PAYOUT-ADDR are VALUE SPACES placeholders (CBL-30(3)): as shipped every probe reads 0 and every arm rejects (fail-closed shipping posture). — R4-P2 (2026-10-13): WS-ROLE-POLICY/WS-PAYOUT-ADDR are external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH — this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- No parse/build was run - lanes do not build (L-4); the parse gate is controller-owned and locked forms are expected to be pre-lock rejects (A6).
- Checks run this session: sha256 of source (exact match); column/layout checker vs LOCK+CU-146 scheme (0 violations after correcting my checker's own conventions); block balance 41/41 IF/END-IF, 5/5 EVALUATE/END-EVALUATE, WHEN OTHER on all 5 EVALUATEs; 40/40 REJECT BECAUSE with intact single-line literals; forbidden-construct sweep clean (== hits are banner prose); counts re-verified by grep after the W6 round-1 revise (review F-1), which added the CHECK-STEP state-UTxO input census to the stage-1 timeout arm - the leg that makes the as-shipped fail-closed posture above true on every arm (pre-revise lane counts: 40/40 IF/END-IF, 39/39 REJECT BECAUSE).

Lane uncertainties for the reviewer: 1) The chain-level role-coverage and locked-value comparisons live in compiled aiken blobs in this pin (marlowe/scripts/*.plutus, Scripts.hs:13-16) and are NOT readable; legs are grounded in the readable V1 semantics module plus the yaml's own role-token circulation and balance trail (140-160, 205-231). 2) Payout attribution uses the shared role-payout address: the ADA leg sums all payouts there and the payee is pinned by the role-token-at-address leg - exact for this contract, which pays exactly one role per close. 3) Datum stage and choice-id encodings are disclosed translations (the source has no Plutus datum/redeemer type); if the controller prefers other encodings the rename must stay consistent across the unit. 4) LIMITATIONS.md/SOURCE.md were NOT written: this lane's scope is exactly one artifact file; the banner carries the full disclosures for the controller to mirror.

## pascard
- Lane l88 r27 (batch E3, verified centrally):
- RECORDED GAP: Fail-open (funded-state payments fire with no prior deposit; amounts and timeout fences dropped); located refusal, no artifact ships
- Deposit honest guard BuyerDepositLocksFiftyMillionToScript (exact 50M buyer deposit into the seller account case, escrow.yaml:39-55); state threading, amount legs and the four timeout fences are inexpressible. [CAP:VALUE-SUM]
- Battery refs: r27 battery CU-170.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: seller payment with no deposit + unfunded mediator payment) and CU-170.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Four per-state timeout fences (1929587625000/:135, 1961123625000/:133, 1992659625000/:131, 2024195625000/:129) dropped: upper-bound requirements with a shipped spelling (EndsBefore, CU-136); the arms stay dropped on state threading and amount legs, so the fences are not instantiated and every arm is fail-open in time; not carried as dead datum fields (CU-142 precedent).
- No state threading: no state discriminator or continuation-datum check (PAS-15(3), PAS-12) — arms fireable out of order and without a prior deposit (CU-142 precedent).
- Deposit arm fail-open on amount: the 50000000 into-Seller-account legs (:45, :49-50) have no value-received-by-script accessor (PAS-12 bars output scans). [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Close payout via the marlowe payout validator and Seller Withdraw (:221-223) untranslated: single-program law (PAS-01) with script-address payment outside the locked views; paying arms instead demand the at-least payment in the input tx (disclosed timing deviation).
- Role tokens relocate to datum-named signers (PAS-21(3)): trust-model change from role-token possession to tx signature; no key literals invented (the source fixes none, wallets created at test time :5-21).
- ADA token identity (empty currency_symbol/token_name, :46-48) implicit: no token-identity form on the surface. [CAP:MINT]
- Driver operations and their balance expectations (:140-231) untranslated: test-harness effects (PAS-15(14)); the role-token mint (:23-32) carries policy content never in the pinned contract.
- Constr binding of Marlowe's dynamic input list is an artifact-side ABI (flat source-appearance order), disclosed per PAS-18.
- Parse gate (dune exec pascard -- parse) NOT run by this lane (ask forbids parsers/builds); artifact is route-register shell 2, accepted-pending-route pending controller verification (A5/A6).

Lane uncertainties for the reviewer: Payout-timing judgment call for the reviewer: the source pays role accounts via the marlowe payout validator at a separate Withdraw tx (:221-223); I rendered each paying arm's entitlement as ValuePaidToAtLeast in the input-applying tx because the surface has no second program (PAS-01) and no script-address accessor — a reviewer could prefer SignedBy-only arms (fully fail-open). Provenance: shasum -a 256 on the local source matched 5efa6431…cfdcfc exactly; header values copied from the ask. Per L-4 I ran no parse/build — the parse gate is controller-owned; shell 2 is route-register (expected to parse per the style-guide parse-gate note), accepted-pending-route. The Constr positions are an artifact-side ABI (Marlowe's redeemer is a dynamic input list); flat source-appearance order is my least-invention choice — no source order exists to violate, but mismatched-binding behavior (PAS-18) is reviewer territory.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(buyer), SignedBy(seller), SignedBy(mediator); 7-arm constr dispatch. Verdict battery pairs-6.json CU-170 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 39 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 111 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM EscrowInputs AS Integer = Ctx.Inputs); the gap is stage/state + 50000000-ada flows (Marlowe-state datum + value legs) per the line-1 header guard.
- Source acceptance (record, not a claim): the source conditionally accepts the scenario's input events at their stages (deposit; buyer 0/1; seller confirm/dispute; mediator dismiss/confirm) plus notify-driven timeout progressions. This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Stage discrimination unobservable: the Marlowe state datum (accounts/choices/bounds) has no resolving schema module at this base; no USES, and the file's only DIM (line 111) is the refused Ctx.Inputs projection (ABA-20 in-file types pre-lock; CU-141/142/145/146 precedent).
- Redeemer payload binding (choice name, pinned number, deposit token/amount, account ids) unattested beyond LD-A4 bare-REDEEMER selection (ABA-20).
- Role-token authorization unmappable: parties are Role TokenName (Types.hs:122-127), no PaymentKeyHash anywhere in the row; no Ctx.Signers gate added (would swap the authorization model and invent an identity: FAM-2/ABA-16; CU-146 rule).
- Four timeout fences (POSIX-ms constants vs interval end/start, Semantics.hs:620-629) unspellable: full validity interval unspelled (ABA-20); no constant-literal spelling (ABA-16/FAM-2 open decision; no corpus artifact compares ValidityStart against a literal) — recorded gaps, not partial guards.
- Value movement (50000000-ada deposit credit escrow.yaml:45-47; pays :71-79 and :110-118) needs value predicates — ABA-20 gap.
- Redeemer list-and-merkleization wrapper (MarloweInput = [MarloweTxInput], MerkleizedTxInput) has no surface spelling beyond the scalar key view (ABA-08-redeemer-key-view.abas); arms use the InputContent algebra instead.
- Off-chain scenario plumbing (wallets, mint, balance checks, AutoRun/Withdraw) untranslated — no on-chain counterpart; purpose: spending grounded in the contract-UTxO apply boundary (YAML :140/:181/:221-223).
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 111; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Arm granularity: the source redeemer is MarloweInput = [MarloweTxInput] (a list; Input=0/MerkleizedTxInput=1, Scripts/Types.hs:112); I discriminate the InputContent algebra (IDeposit/IChoice/INotify) — the level the contract's own case arms match — with the list/merkleization wrapper a recorded gap; a reviewer may prefer MarloweTxInput-level arms. Lane id follows the newest precedent w6-cu-0170-adabasic (ABA-24(2)'s literal template reads wave-<unit-slug>-adabasic). Header line 6 is 81 columns — sha256 comment-only, CU-041/CU-017 header precedent. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 111; no artifact ships. Reviewer left queued, never self-filled.

## karda

- No redeemer/input-list dispatch on the locked surface (KRD-15(4)): all seven inputs share one redeemer-blind body.
- No signatures exist in the source (role-token parties); role->signature datum relocation rejected as a policy change (KRD-19(3) bar), so no authorization leg is expressible.
- Role authorization = tx value/mint traversal, unsanctioned (KRD-15(5),(6)).
- Contradicting time fences: choosability upper-bound fences vs timeout-close inclusive lower bounds; only the effective lower bound tx[`validity;`from] is documented; KRD-16 >= reading recorded for the closes.
- Deposit exact-match, account updates, role-payout payments, re-lock, and state threading across four whens are interpreter machinery - unsanctioned.
- Role-token mint untranslated: a minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08); the CU-084/CU-201 no-export posture recorded in comments stands — re-derivation against the landed boundary is open, not pursued in this lane.
- Withdraw/payout validator and balance assertions are host machinery; no second program on this surface.
- MarloweData field types (CurrencySymbol, State, Contract AST) have no attested locked spellings - implementation-contract gap recorded.
- Posture fail-closed (KRD-17(b)): net relation strictly stronger - the artifact rejects every transaction.
- Route check (dune exec karda -- check) NOT run - forbidden by the ask; per karda.md verification note + HARNESS.md Surface-baseline caveat the base-commit route rejects locked forms, so verification is A6 accepted-pending-route at the integration gate. Source sha256 verified this session via shasum -a 256.

Lane uncertainties for the reviewer: Posture judgment call: a CU-212-style partial body was considered and rejected - no arm here is fully expressible and the source has no signature to state, so no expressible guard is sound redeemer-blind; the same-wave, same-repo, same-commit CU-169 karda sibling (verified this session) establishes fail-closed as the wave's Marlowe disposition. The unit's pascard sibling used role->PKH relocation with per-arm expressible guards; that is its surface's sanctioned datum law, while karda's KRD-19(3) bar (relocation changing the policy) led me to not mirror it - the controller reconciles per unit (KRD-18). base-commit value taken from the sibling/precedent artifacts (git commands forbidden in this lane). Where my line counts differ from the sibling's (e.g. Semantics.hs:624 vs its 620-623), I cite my own verified counts.

## cardalog

- No builds, parsers, or compilers run (work order law); the controller verifies - artifact is accepted-pending-route per A6.
- All seven legs fail-closed (CLG-17b): net acceptance stronger than the source - rejects every context including every context the source accepts.
- Gaps recorded in the header per CLG-15, never silenced: role-token custody authorization, deposit/output value reads, redeemer payload channel, own-output relock, close-payout distribution via the separate Marlowe payout script.
- Flat tag ABI cannot express multi-input applies; redeemer payload (choice name/owner/number, deposit amount) unverified - disclosed ABI deviation.
- No close tag invented for the four timeout closes (the yaml pins no redeemer form for them).
- Datum module escrow_state_v1 is lane-declared pending resolvable schema products (CLG-15/A6).

Lane uncertainties for the reviewer: CU-169's cardalog landed mid-ask from a concurrent sibling lane; I matched its Marlowe-row conventions (stage datum, declined tx_signer, dropped traversal_bound). The unit's pascard sibling instead relocated roles to datum PKH fields; my header discloses that divergence and why (CLG-18's subject choice - the embedded contract - is consistent across all three siblings; role encoding is per-language). Fence direction grounded by reading Semantics.hs:620-630/733/737-738 in the pinned repo myself; the residual interval-edge class is disclosed, not resolved. CU-145/CU-017/CU-139 read as escrow/state-machine precedents. The abas sibling also landed mid-ask and independently takes the same reject-all posture.
