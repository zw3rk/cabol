# LIMITATIONS — CU-182-marlowe-example-financial-swap

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Swap-arm settlement keyed fail-closed: per-payee payout datum (rolesCurrency, role) unreadable — no probe reads an output datum at a non-own address; rejects after the expressible prefix (CBL-28(b)).
- Stage-2 timeout refund keyed fail-closed: refund role attribution unreadable (same gap class).
- Locked-value and payout-sum legs are one-directional (>=): over-locking/over-paying transactions pass those legs (coin-selection balancing, ensureMinUtxo).
- Count/read-output probes are instance-blind; a == 1 output census scopes the advancing arm's continuation reads.
- One redeemer per transaction: batched multi-input Marlowe transactions reject at the census; disclosed weaker corner — an INotify-input transaction at a passed fence errors in the source (applyInput NoMatch on Close, Semantics.hs 736-741) but can pass the close arms.
- ADA-only probes: value legs read the lovelace component only (contract moves Token "" "" only).
- Stage encoding pins the account book by stage; initial stage is output-datum configuration (a creation tx writing stage 2 skips the T1 fence — disclosed; all later legs still apply).
- Both settlement arms accept strictly less than the source; the artifact never accepts a source-rejected transaction except the disclosed INotify corner.

Lane uncertainties for the reviewer: (1) Twin row: units.jsonl rows 111 (CC-0172) and 115 (CC-0182) both select this identical source path+sha; the catalogue knowingly joins them (row 115 notes the secondary open-swap variant). The pending sibling cell CU-172 renders the same contract; this artifact is an independent authoring under the same disclosed encodings, disclosed in the banner for controller reconciliation. (2) Lane contract restricted me to one artifact file, so SOURCE.md/LIMITATIONS.md were not written; the plan's A2/A10 content (gaps, net acceptance relation) is carried in full in the banner for controller integration. (3) Header uses the template's literal `reviewer: queued`; sibling cells carry an annotated variant. (4) Seven lines exceed col 72 (two pinned header keys, two banner comments, three long reason literals) — the same classes as the pending sibling. (5) Parse/compile gates NOT run (lane law L-4): controller verification pending.

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (first arm accepts with no 30M deposit, both arms drop fences); located refusal, no artifact ships
- Deposit honest guard AdaProviderDepositsThirtyAdaExactly: Ada-provider-owned 30 ADA deposit leg (Prepare that_deposits 30000000, swap-of-ada-for-ada.yaml:111-120); no deposit-amount spelling.
- Settlement honest guard SwapPaysThirtyAdaAndTwentyFiveAdaExactly (30M/25M payouts): exact-amount legs inexpressible; both arms drop their timeout fences (1929587625000 / 1961123625000 timeout_continuation close). [CAP:VALUE-SUM]
- Battery refs: CU-182.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-182.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Two upper-bound fences dropped (uncarried): the upper-bound view spells it before the cutoff (CU-136 precedent, Semantics.hs:623); arms fail-open in time, timeout close consequences unenforceable. The fences are 1929587625000 (:88-89) and 1961123625000 (:86-87).
- State threading inexpressible (PAS-15(3)): arms fireable in any order; the swap arm fireable without the outer deposit or the 30 ADA held (source pays min(balance, 25000000), Semantics.hs:607-612) [CAP:OUTPUT-SCAN]
- Deposit arm's exact-amount and into-account legs fail-open: no value-received-by-script accessor (PAS-12 bars output scans); source applyAction matches EQUAL amounts (Semantics.hs:684-685) [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- Payout-timing deviation: both counterparty payments demanded in the input-applying tx; source realizes role payouts later at the payout validator via makePayment (Safety/Transaction.hs:147-153) and driver Withdraws (:165-185); AtLeast kept, a recorded widening
- Authorization trust-model change: role-token presentation is relocated to datum-named key signatures. Role-token inputs carry one (rolesCurrency, role) token each (Safety/Transaction.hs:167-171), incommensurable; no key literals invented
- Role-token mint and close-payout distribution untranslated: no second program on this surface (PAS-01); driver ops and balance checks are harness effects (PAS-15(14)) [CAP:MINT]
- ADA token identity (currency_symbol ''/token_name '') implicit: no token-identity form on this surface [CAP:MINT]
- Net acceptance relation (PAS-19): neither weaker nor stronger in general — weaker on time/state/amount legs, stronger on the swap-tx payment shape, incommensurable on authorization

Lane uncertainties for the reviewer: Parse gate not run — the ask forbids parsers/builds; controller verifies. Artifact follows PAS-17 shell 2 whose route-register parse posture is evidenced by accepted shell-2 precedents (CU-019/CU-029/CU-041/CU-112). Twin-row fact: row CC-0182 pins the identical file as CC-0172 (verified via my ask's provenance and the CU-172 artifact header, which pins the same path+sha256); disclosed in the header — controller reconciles per unit. Wave-sibling headers cited as precedent (CU-170/CU-172) are themselves reviewer-queued; a senior review may still amend W6 Marlowe conventions. Marlowe semantics citations re-verified in-session at the pinned repo's real paths (marlowe/src/...), which differ from the sibling headers' 'src/...' shorthand.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(adaProvider), SignedBy(otherProvider); 2-arm constr dispatch. Verdict battery pairs-6.json CU-182 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 136 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM SwapDeposits AS Integer = Ctx.Inputs); the gap is two-stage deposit/swap (deposit scan) per the line-1 header guard.
- Role-payout redemption runs on a second script -- the separate role-payout spending validator (role token required in valueSpent; withdrawn by spending the payout UTxO, Run.hs withdrawFunds) -- whose legs are inexpressible (ABA-08/ABA-20), not a rewarding-purpose boundary; recorded gap (ABA-20); artifact is a spending stand-in. (Post-acceptance controller fix 2026-09-30, mirroring the r1 reviewer-prescribed wording in the revised adabasic siblings; the r1 review of this cell missed the mislabel.)
- Role-token mint boundary (minting) inexpressible — recorded gap (ABA-20).
- Role-token party authorization has no surface construct; signer-membership leg deliberately not rendered — a Ctx.Signers gate would swap role auth for signatures and require an invented identity (FAM-2, ABA-16, CU-146 rule).
- Exact deposit amounts, token identity, both Pay legs, close refunds, and the continuation advance are unverifiable — no output/value/datum access on the locked surface (ABA-08, ABA-13, ABA-20).
- Timeout fences have an expressible strictly-before reading (Semantics.hs:620-630) but are documented, not rendered — dead REQUIREs ahead of unconditional reject verify nothing (CU-169 rule).
- Source acceptance (record, not a claim): the source accepts the two deposit classes and the timeout-close refunds. This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 136; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: CC-0172 (CU-172, atomic swap) pins the identical fixture — both units.jsonl rows join the same path+sha256 (verified in corpus-idiomatic/cardano-2026-08-29/units.jsonl); disclosed in the artifact's shared-fixture note, posture kept identical across the two units. Differences from the CU-172 twin: unit identity, banner names (FinancialSwap vs AtomicSwap), and the ApplyAllNoMatchError citation corrected to Semantics.hs:793 (CU-169/172 cite :791; I verified :793). All Semantics.hs/Types.hs line citations were re-verified against the pinned snapshot this session, as were all yaml line refs. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 136; no artifact ships.

## karda

- No redeemer carrier on the locked surface (KRD-15(4)): the IDeposit/IChoice/INotify dispatch is unexpressible; one redeemer-blind body serves all arms.
- Contradicting time fences (strict upper-bound deposit fences Semantics.hs:623 vs inclusive lower-bound close fences Semantics.hs:627, ambiguity 629-630) cannot both be enforced; the upper bound has no documented checked view (KRD-15(5)/(6)).
- Role-token authorization (value/mint traversal; deployed presence rule compiled-only, Language/Marlowe/Scripts.hs:9-10) unexpressible (KRD-15(5)/(6)).
- Timeouts are datum-carried (yaml:86, 88) with no policy carrier on this surface.
- No signer leg: parties are role tokens (Semantics/Types.hs:122-127); the source states no signature.
- Intentional deviation: KRD-17(b) fail-closed reject-all body (0b); net acceptance relation strictly stronger than source, stated in the artifact header.
- Mint purpose dropped (a minting combinator is sanctioned since KRD-27, R3-MK lane merged 2026-10-08; recorded gap stands, CU-084/CU-201 posture); wallet/Prepare/AutoRun/CheckBalance/Withdraw driver steps have no on-chain carrier — re-derivation against the landed boundary is open, not pursued in this lane.
- Datum-mirror field types (CurrencySymbol/TokenName/accounts/contract AST) have no attested locked spelling — product datum library implementation contract; gaps recorded in the artifact header.
- Validator parameter (rolesCurrency, Semantics.hs:429-430) application has no locked spelling; recorded gap, nothing relocated, no unresolved symbol (KRD-19(3)). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Syntax route not run per the ask's no-parser/no-compiler prohibition; artifact targets the locked surface per A6 accepted-pending-route.

Lane uncertainties for the reviewer: Not run: any parser/compiler check — the ask forbids running parsers/compilers; locked-form artifacts verify per A6 accepted-pending-route at the wave integration gate. base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f is carried from the W6 wave convention (identical in the CU-169/CU-172 karda headers, read this session); not independently verified — git commands were out of scope for this lane. Provenance note for the controller: the sibling CU-172 unit's karda artifact pins the identical source path+sha256 (read this session), so CC-0172 and CC-0182 currently translate the same pinned file; reconciliation is controller-level and this artifact follows its own ask's provenance. All yaml/Haskell line citations in the artifact were re-verified mechanically against the pinned repo this session (sed prints of every cited line).

## cardalog

- No token-custody relation on this surface: Marlowe's role-token input authorization (Transaction.hs:168) untranslatable; carried by no-clause *_honoured/1 carriers (fail-closed).
- No input/own-output value reads: exact-amount deposit custody into role accounts (EQUAL match, Semantics.hs:685) untranslatable.
- No own-output relation: stage-2 relock at the script's own address untranslatable (other_deposit_stage_relocked/1 carrier).
- tx_output/2 keyed by pkh while parties are roles: both cross-pays (role payouts settle at the payout address, Transaction.hs:147-156) untranslatable (swap_pays_paid_and_closed/1 carrier); payout-script Withdraw ops likewise out of scope.
- No redeemer form pinned for a timeout close: no close tag invented; timeout-close paths covered by the fail-closed posture.
- Multi-input applies have no tag in the flat two-tag alphabet - disclosed ABI deviation.
- Datum module financial_swap_state_v1 is lane-declared pending resolvable schema products; LD-D3 directives are authority-sanctioned supplemental, not fixture-attested.
- Locked-form artifact is accepted-pending-route (A6): today's check route rejects the locked surface; per the work order this lane ran no builds, parsers, or compilers - the controller verifies.

Lane uncertainties for the reviewer: Shared-fixture twin row: units.jsonl rows 172 and 182 pin the SAME source file (both this lane's shasum and the registry confirm). The same-wave CU-172 cardalog sibling renders an identical policy reading under its own names; this artifact discloses the twin in its header and keeps its own module/entry/datum identities, consistent with the unit's pascard/abas siblings which make the same disclosure - controller reconciles per unit. Fence-edge residual: applicability is tested against the interval END in Semantics.hs:623 while the artifact spells the lower-bound view; the yaml pins no interval edges, so the one-tick/edge class is disclosed, not resolved. Reviewer field left 'queued' per CLG-19.1.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The deposit/settlement legs of the financial-swap contract (swap-of-ada-for-ada.yaml). Value-proven by r31
  battery CU-182-marlowe-example-financial-swap.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-ada-deposit
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Output datum/value traversal and upper-bound fences cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard SwapDepositApplies[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.karda line 217); no artifact
  ships. Battery CU-182-marlowe-example-financial-swap.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.
