# LIMITATIONS — CU-172-marlowe-example-atomic-swap

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Swap-arm payout attribution: the per-payee datum (rolesCurrency, role) at the role-payout validator is unreadable (no probe reads a non-own script output's datum, the CU-142/CU-169 output-probe gap) — arm keys fail-closed after its expressible prefix (CBL-28(b))
- Stage-2 timeout refund attribution: same gap class — keyed fail-closed ("REFUND DELIVERY NOT EXPRESSIBLE")
- Locked-value and payout-sum probes are one-directional (>=): coin-selection/ensureMinUtxo top-ups (Run.hs:1059, 1100-1112); over-locking continuations are not caught (the restatement legs pin datum fields only) — the advancing arm's single weaker dimension vs the source
- One Marlowe input per transaction: batched multi-input executions reject at the arm censuses (disclosed, does not weaken the relation)
- Initial stage is output-datum configuration (CBL-30(3) relocation): a creation tx writing stage 2 skips the T1 fence; every later leg still applies
- Probes read the lovelace component (CU-040 ADA-only gap class); this contract moves Token "" "" only, so no fidelity loss here
- No per-language LIMITATIONS.md written: lane law confines me to one artifact file; gaps are disclosed in the artifact banner per the W6 sibling convention
- Not run: parser/compiler gates (forbidden for this lane) — reported as not run, controller verifies
- Net acceptance relation (CBL-28): stage-1 timeout close decision-exact — neither weaker nor stronger; advancing arm decision-exact on every expressed comparison, one-directional only on the >= locked value — weaker only against an over-locking continuation the source would reject; swap arm and stage-2 timeout strictly stronger (keyed fail-closed after their expressible prefixes); as shipped the placeholder-dependent arms reject fail-closed and the stage-1 close stays exact

Lane uncertainties for the reviewer: Sibling divergence resolved by fusion: CU-170 wrote payout-address value legs, CU-169/CU-171 keyed fail-closed; I grounded the value legs in Run.hs:1056-1059/Export.hs:676-680 and keyed on the unreadable per-payee datum. The datum encoding is a third disclosed variant (stage+minTime) that closes CU-169's continuation-tag gap but adds an initial-stage configuration trust note. == vs >= on locked value: chose >= after grounding Run.hs:1030-1044 (output = accounts total) and coin-selection balancing :1100-1112; CU-171 used == on margin arms — reviewer may reconcile. W6 sibling cells are themselves unreviewed (queued), so conventions may shift. Per the ask I ran no builds/parsers — the controller verifies; locked forms are expected to be rejected by the pre-lock route (style-guide A6).

## pascard
- Lane l88 r27 (batch E3, verified centrally):
- RECORDED GAP: Fail-open (swap fires with neither deposit locked; exact amounts and timeout fences dropped); located refusal, no artifact ships
- Deposit honest guard AdaDepositLocksThirtyMillionToScript (exact 30M ADA-provider deposit case, swap-of-ada-for-ada.yaml:35-47): the upper-bound fences spell as EndsBefore over per-instance literals (CU-136 precedent); the gap rests on state threading and the exact-30M deposit check (value sums missing [CAP:VALUE-SUM]).
- Battery refs: r27 battery CU-172.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: swap with no deposits + wrong-amount deposit) and CU-172.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Both upper-bound timeout fences (1929587625000 outer :88-89, 1961123625000 inner :86-87, timeout_continuation close) dropped: arms fail-open in time — the retired wording claimed only lower-bound Validity predicates were evidenced (retired form, superseded r32); the EndsBefore upper-bound endpoint is evidenced (CU-136 precedent); this artifact renders neither bound on these arms and the timeout_continuation close consequences stay unenforceable for lack of state threading (PAS-15(3)).
- AdaProviderDeposit is fail-open on the exact 30000000 amount and into-account leg (no value-received-by-script accessor; PAS-12 bars output scans). [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- No state threading: arms fireable in any order; OtherProviderDeposit without the outer deposit or held funds is accepted here and rejected by the source (PAS-15(3)/CU-142 precedent).
- Payout via the Marlowe payout validator and driver Withdraw ops (:165-185) untranslated - no second program (PAS-01), no script-address payment form; swap-arm payments demanded in the input-applying tx (disclosed payout-timing deviation). [CAP:OUTPUT-SCAN]
- Authorization incommensurable: datum key signature vs role-token presentation (PAS-21(3)); role-token Mint driver op (:21-27) untranslated (PAS-15(14)).
- Net relation vs source (PAS-19, in header): neither weaker nor stronger in general - weaker in time and state, stronger on the swap arm's tx shape, incommensurable on authorization.

Lane uncertainties for the reviewer: Parse gate NOT run: lane law forbids running parsers; the body is PAS-17 shell 2 (route-register shape, expected to parse) but the controller must verify. The three W6 Marlowe siblings (CU-169/170/171) are in-flight (reviewer: queued), so I anchored every choice to accepted precedent where siblings diverge: amounts as typed consts (CU-170/CU-205 accepted) not CU-169's datum fields; timeouts NOT carried as dead datum fields (CU-142, cited by CU-170/171) not CU-169's carried fields; citations use the correct repo-relative paths (marlowe/src/...) not the siblings' abbreviated src/. Lane id wave-cu-0172-pascard follows the CU-170/171 zero-padded pattern; no coverage.jsonl exists in the campaign dir to confirm. Marlowe semantics lines (Semantics.hs:607-612,623,627,684-685); role payouts and role inputs per Safety makePayment/findRole (Safety/Transaction.hs:147-153,167-171) — read and pinned in-session.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(adaProvider), SignedBy(otherProvider); 2-arm constr dispatch. Verdict battery pairs-6.json CU-172 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 128 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM SwapInputs AS Integer = Ctx.Inputs); the gap is 30/25 ADA deposits + both swap payouts (role/value legs) per the line-1 header guard.
- Leg record (ABA-22 rung b): the deposit/pay legs below are REJECT records; each is unverifiable on this surface (see provenance notes). This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Role-token authorization has no surface construct; no signer gate rendered (CU-146 rule; FAM-2/ABA-16 forbid inventing a key).
- Deposit exact-match, stage continuation advance, and both cross-payments unverifiable (no value/output access, ABA-08/ABA-20).
- Timeout fences documented, not rendered as dead REQUIREs (CU-169 rule; constant literals open, ABA-16/FAM-2).
- Redeemer payload binding (account/party/token/amount) beyond bare REDEEMER unattested (ABA-20/LD-A4).
- No USES: Marlowe state plus continuation contract not carriable by any schema (CU-142 precedent); the file's only DIM (line 128) is the refused Ctx.Inputs projection.
- Role-token mint is the one minting-purpose gap; the role-payout redemption is a spending boundary on a second script (the role-payout validator: role token required in valueSpent, (CurrencySymbol, TokenName) pair datum, payout UTxO spent per Run.hs withdrawFunds) whose legs are inexpressible here (ABA-08/ABA-20).
- VERIFICATION.md/LIMITATIONS.md not written: ask restricts this lane to the single artifact file; limitations live here and in the provenance block.

Lane uncertainties for the reviewer: CASE-label scheme: same-wave Marlowe siblings diverge (CU-170/CU-171 use constructor names IDeposit/IChoice/INotify; CU-169 uses deposit-class names for a deposit-only contract). I followed CU-169 as the closest shape; both schemes are precedented in-wave, controller reconciles. CU-169/170/171 are same-wave (reviewer queued), used as direct templates for the shared Marlowe shell after confirming their cited precedents (CU-142 no-USES/no-DIM, CU-146 no-invented-signer-gate) in the accepted W4 artifacts. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 128; no artifact ships. Artifact sha256 495d7b90b9e76a7721fa95b4a5d058d1e197bbbef02bd94d4fb15c7bd9cee6c2 (updated by the W6 r1 revise lane after the F-1 purpose-label corrections; round-1 dossier hash 7edc3a410be578d9e5940712aab55d1fe48eb1253639096cbc66cdce1ae56060).

## karda

- No redeemer carrier on the locked surface (KRD-15(4)): IDeposit/IChoice/INotify dispatch (Types.hs:337-340, tags 1118) untranslatable; one redeemer-blind body serves all arms.
- Contradicting time fences unstatable: deposit arms need upper-bound fences (endTime < timeout, Semantics.hs:623), close arms inclusive lower bounds (Semantics.hs:627); only the effective lower bound tx[`validity;`from] is a documented view (KRD-15(5),(6)).
- Role-token authorization reads tx value/mint (Safety/Transaction.hs:167-170, 241-246) — unsanctioned traversal.
- Deposit exact-match, account updates, cross-account pays, role payouts, re-lock, and state threading across the two whens are interpreter machinery — unsanctioned.
- Source has no signature (parties are role tokens, Types.hs:122-126): no signer leg stated; relocation into signature-bearing datum fields rejected as a policy change.
- Role-token mint is a minting purpose; a minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08) — recorded, not translated (CU-084/CU-201 posture stands).
- Roles-currency validator parameter (MarloweParams, Semantics.hs:430) has no locked identity-literal spelling (KRD-12, KRD-15(1)): recorded gap, not relocated, no placeholder invented. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Net acceptance relation: strictly stronger than source — rejects every transaction.
- Datum module file MarloweDataV1 itself is the product datum library's implementation contract, not part of this single artifact; non-attested field-type spellings recorded.
- Syntax-route check not run (prohibited by ask); controller verifies at the integration gate.

Lane uncertainties for the reviewer: Reviewer field left 'queued' per KRD-19(1); acceptance is the senior review's, not mine. The three Marlowe siblings CU-169/170/171 are same-wave W6 artifacts still untracked in git — I followed their established (review-pending) conventions, and the authority chain they cite back to accepted W1-W4 cells (CU-135/138/142/145); the controller reconciles per unit. No builds, parsers, or compilers were run per the ask — the artifact is accepted-pending-route per A6 (the campaign-base karda route rejects the locked surface per STYLE-GUIDE.md:39); all line citations were verified by direct reads of the pinned source files, not by a route.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. input dispatch, contradicting time fences and role-token authorization are inexpressible on the locked surface, so the pre-gap form rejected every source-shaped input including the exact opening deposit the source accepts (value-proven: r34 battery CU-172-marlowe-example-atomic-swap.prefail, CLAIM-NOT-VERIFIED, default and -O1). The legs cannot be restored on the locked surface (no input dispatch, no upper-bound view); converted to the located KARD-E2905 refusal (SwapDepositMatchesExactly[tx;datum]), no artifact ships. Battery CU-172-marlowe-example-atomic-swap.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-172-marlowe-example-atomic-swap.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

## cardalog

- Role-token-custody authorization of Marlowe inputs is inexpressible (no token-custody relation; tx_signer/2 has no faithful target) — carried by no-clause carriers, not silenced.
- Deposit custody (EQUAL account/party/token/amount match, Semantics.hs:684-685) is inexpressible (no input/own-output value reads) — carried by carriers.
- The two cross-pays to role parties and both close paths are inexpressible (tx_output/2 is pkh-keyed; roles have no pkh; partial-match declined) — carried by carriers.
- A multi-input Marlowe apply has no tag in the flat two-tag alphabet — ABI deviation disclosed in the header.
- Net acceptance relation: stronger than the source (rejects every context, including all the source accepts) — stated in the header per CLG-17.
- Datum module swap_state_v1 is lane-declared, pending resolvable schema products; artifact is locked-form accepted-pending-route per A6.

Lane uncertainties for the reviewer: 1) The 27-ADA redemption decomposition (25 proceeds + 2 ADA creation deposit returned at close) is my inference from the driver's narrated balances (16+27=43, :130-134/:169-173); the yaml pins the numbers but not the decomposition — labeled as such in the header. 2) Fence-edge class: the yaml pins timeout constants but not the protocol's interval edge; the spelled fences test the tx start against the stage timeout, disclosed in the header per the sibling convention. 3) CU-172's sibling-language artifacts (pascard/adabasic/etc.) did not exist at write time, so no sibling-posture cross-references could be made — cross-corpus conventions are cited as applied at the CU-169/CU-170/CU-171 cardalog artifacts, which I read directly. 4) `dune exec cardalog -- check` NOT run (work order forbids builds/parsers/compilers; controller verifies) — the artifact is accepted-pending-route per A6, disclosed in the header.
