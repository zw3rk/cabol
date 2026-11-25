# LIMITATIONS — CU-011-cardano-foundation-template-crowdfund-ai

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- All three arms fail closed; net acceptance relation vs source: strictly stronger - accepts nothing the source accepts (any redeemer arm on a datumed UTxO) and nothing it forbids.
- WITHDRAW: deadline leg (vodka valid_after, strict, crowdfund.ak:47 -> would be REQUIRE Ctx.ValidityStart > Deadline per ABA-21) and beneficiary-signature leg (key_signed, crowdfund.ak:49 -> IN Ctx.Signers) are expressible but only described in comments; the inexpressible lovelace_of(spent) >= goal gate (crowdfund.ak:48) fail-closes the arm (ABA-22(b)).
- No value/lovelace inspection on the locked surface (ABA-20 value-predicate row): >= goal, <= goal, < goal and both ledger-sum==balance equalities (crowdfund.ak:48,61-62,89,111-114) are inexpressible - every arm's decisive gate.
- No transaction input/output access or address lookup (find_input, get_output_by_address, spent_utxo.output.value/address) and no continuation inline-datum decode (ABA-08): DONATE/RECLAIM continuation checks inexpressible.
- No iteration on the locked surface (ABA-13): dict filter/values/has_key/from_pairs, list.reduce, list.any ledger summation, filtering and anti-replay deletion inexpressible.
- Validator parameters beneficiary/goal/deadline (crowdfund.ak:27-31) have no spelling (no parameter, const, or key-hash literal form; ABA-16/FAM-2 open decision); ABA-24(3) relocation default declined - the Donate arm lets the donor rebuild the continuation datum, so relocated pins would be donor-settable; recorded as outright gaps (unit-consistent with the pascard sibling).
- Source's unconditional datum-less unlock (None -> True dust recovery, crowdfund.ak:121) flips to reject: the typed DIM rejects a missing/malformed datum before policy (LD-A3/ABA-07); no datum-absence spelling exists on the surface.
- Redeemer constructors DONATE/WITHDRAW/RECLAIM case-normalized to Donate/Withdraw/Reclaim (PascalCase case labels per ABA-17/LD-A4; wire order 0/1/2 preserved).
- Parse gate not run by this lane (ask prohibits parsers/builds; controller verifies): artifact is locked-surface (TARGET PlutusV3), which the base-commit route rejects (expected [ABAS-E2101] at line 14, identical to the locked fixture's own rejection) - accepted-pending-route posture per A5/A6.
- Checks run this session: shasum -a 256 on the source (matched a2a83372428f... exactly); full read of the source (129 lines), style guide incl. v1.1, locked fixture, Phase 8 LD-A2/A3/A4 + FAM-1/FAM-2 texts, CU-005/CU-017/CU-041 artifacts + CU-005 REVIEW.md, W2-selection.md row 4, corpus catalogue row CC-0011 (Script purpose: Spending), aiken.lock (sidan-lab/vodka 0.1.23, lines 10-11/21-23), pascard sibling; artifact hygiene greps (12-key header order, ASCII-only, no tabs/trailing whitespace, final newline, max line 81 = sha256 header). Drift gate not re-run (not named by the ask).

Lane uncertainties for the reviewer: WITHDRAW posture was the one judgment call: two of its three legs are expressible (strict post-deadline per the ABA-21 vodka mapping; beneficiary membership in Ctx.Signers), and I chose ABA-22 rung (b) fail-closed because the inexpressible lovelace>=goal compare is the arm's ownership-transfer whether-gate - unlike CU-005 Settle, where the dropped legs were output-shape constraints and subset-accept was accepted. A reviewer could argue rung (a); the net relation would flip from strictly-stronger to weaker. Second: ABA-24(3)'s default is datum relocation of validator parameters; I took its change-of-policy exception (relocation puts the pins inside the donor-authored continuation datum), matching the unit's pascard sibling; a reviewer may prefer the default. Third: header date/lane values (2026-09-24, w2-cu-0011-adabasic) taken verbatim from the ask, though today is 2026-09-26 and ABA-24(2) names wave- prefixed ids.

## cabol

- Validator parameters beneficiary/goal/deadline relocated into the spending datum ahead of wallets (CBL-30(3) default; crowdfund.ak 27-31) — instance/trust-model change: campaign terms are configured by deposit-datum, not script hash.
- RECLAIM arm rejects all spends (CBL-28(b)): per-signer ledger fold, donated==lovelace branch selection, donor-removal anti-replay walk, and continuing-datum rebuild need list folds with no probe spelling (CBL-25) — strictly stronger than source on this arm (crowdfund.ak 51-94).
- DONATE's ledger-sum==new-balance leg and the continuing output's inline-datum decode are not restated (crowdfund.ak 104-105, 114): a donation may leave an arbitrary datum while the pot must still strictly grow (111-113).
- ==1 own-input/own-output censuses strengthen the source's find_input/get_output_by_address when several script UTxOs are spent in one tx (source resolves ownRef per input; the single-UTxO design makes it a corner).
- WS-OWN-HASH is the CBL-30(3)/CU-084/CU-040 disclosed placeholder (VALUE SPACES); if unresolved at deployment the censuses read 0 and DONATE/WITHDRAW reject (fail-closed direction). — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- WALLETS declared as group OCCURS DYNAMIC of pair Constr 0 [DONOR, AMOUNT] — attested by LD-C3's ledger-list law but not by prior artifacts (elementary OCCURS DYNAMIC only); pending route confirmation.
- get_output_by_address first-match-at-address spelled as ==1 outputs-at-script census (probe matches the script credential; the address staking part is not compared).
- Non-spending purposes reject at the TAG 1 boundary (LD-C3), realizing the source else(_) fail (crowdfund.ak 125-127); no SCRIPT-PURPOSE emitted (CBL-04).

Lane uncertainties for the reviewer: Group-level OCCURS DYNAMIC (element = pair Constr 0 [pkh, int]) follows LD-C3's 'self-delimiting ledger list' reading over a record element, but prior artifacts attest only elementary OCCURS DYNAMIC — route confirmation pending (A6 accepted-pending-route). Probe table verified at working-tree src/cps/transform.ml:3565-3614; I could not diff the base pin (git commands forbidden by the ask) — basis is CU-040's round-1-reviewed F-1 plus accepted CU-040/CU-025/CU-039 usage. RECLAIM posture (b) reject-all vs (a) partial legs is a CBL-28 judgment call: I chose (b) because deadline+goal alone would let any signer drain the pot; a reviewer may prefer (a) as CU-039 did for owner-only paths. CU-007 sibling forms are themselves reviewer-queued; placeholder/empty-literal idioms are anchored on accepted CU-040. No parse run (forbidden by the work order; controller verifies). Checks run: shasum -a 256 (exact match), token-order/column/width/balance greps, CALL registry cross-check.

## cardalog

- WITHDRAW goal gate assets.lovelace_of(spent_utxo.output.value) >= goal (crowdfund.ak:48) inexpressible — no spent-output lovelace relation (CU-019/CU-030 gap); leg accepts beneficiary-signed strictly-post-deadline spends regardless of goal (net weaker on this leg).
- RECLAIM leg fail-closed (CLG-17(b)): tag fact reclaim_tag/1 kept, no clause selects it — signer-filtered ledger sum (crowdfund.ak:56-60), drain/partial case split (:62), continuing output (:74), inline decode (:76-77), anti-replay signers-removed negation (:80-88), conservation (:89), goal-failure gates (:67,91) all inexpressible; leg rejects where the source conditionally accepts.
- DONATE leg fail-closed (CLG-17(b)): tag fact donate_tag/1 kept, no clause — continuing same-address output and inline decode (crowdfund.ak:101-105), new-ledger-sum == new-pot equality (:106-114), pot growth (:111-113) all inexpressible.
- Source None -> True datum-less dust leg (crowdfund.ak:121) inexpressible — the surface takes just(D) or _ at the Maybe position and 'cannot prove Nothing' (residual_sc_narrowing.ml:461-473); omitted, so datum-less spends reject where the source unconditionally accepts.
- find_input spent-input resolution (crowdfund.ak:42) has no attested relation (CU-019/CU-039 find_input gap); it gates all three source arms.
- Validator parameters have no locked construct; datum relocation declined because the DONATE arm would rewrite added datum fields (policy change); beneficiary/deadline are clauseless deployment relations (artifact accepts nothing until deployment instantiation); goal has no call site and is not declared (CU-025/CU-019 treatment). R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): the locked parameter home now exists — the deadline relation is declarable as `:- param(crowdfund_deadline/1).` with its integer value bound at compile from the deployment sidecar (the locked-module compile publication stays the recorded A6/CLG-25 boundary); crowdfund_beneficiary/1's value is a key hash, which SUB-PARAM-1 forbids in source AND sidecars, so it keeps the clauseless deployment-fact convention even under CLG-28. This accepted artifact stays byte-frozen (goal §0.7); re-expressing accepted artifacts is out of scope.
- CrowdfundDatum Pairs<VerificationKeyHash, Int> ledger has no datum field form; carried opaquely by crowdfund_datum/1 (CU-025 variable-length-list precedent) — the ledger is never decoded.
- Redeemer tag dispatch over tx_redeemer_constr/1 is the pre-lock FC05/FC06 idiom and datum schema module crowdfund_datum_v1 is a non-resolvable product (CLG-15); whole artifact accepted-pending-route per A6.

Lane uncertainties for the reviewer: Senior review is queued (reviewer token `queued`, never self-accept). Posture judgment: RECLAIM and DONATE take CLG-17(b) fail-closed (tag fact kept, no clause) because a tag+clock RECLAIM clause would let any party drain the pot post-deadline — the CU-007 JOIN / CU-030 Deposit rule; a reviewer could instead prefer rung (a) with the deadline-guarded clause. The None->True dust leg is omitted because the surface 'cannot prove Nothing' (src/cardalog/residual_sc_narrowing.ml:461-473); if the reviewer reads `nothing` as legal schema vocabulary, an exact fact clause is available instead. The pascard sibling of this unit took surface-forced fail-open Donate/Reclaim postures while cardalog takes fail-closed — per-language ladder outcomes for the controller to reconcile per unit (CLG-18). crowdfund_datum/1's field typing for the pair-list ledger is a pending schema-module product decision. Compilation not run (prohibited by the ask); all checks were static.

## karda

- Lane 90 r39 (review r38 N9, ADDENDUM 16): the translation is the review-r38 dust-probe route. It states exactly the one arm the locked surface can state -- the datum-less dust rescue (None -> True, crowdfund.ak:119-121) -- and fail-closes every datum-bearing spend and every non-spend purpose. The prior gap form (honest-guard PotMeetsGoal refusal, KARD-E2905, no artifact) is superseded: this form compiles and decides.
- Datum-bearing DONATE/WITHDRAW/RECLAIM legs (crowdfund.ak:41-117) are inexpressible and fail closed: per-donor ledger sums (wallets map folds), pot conservation equalities, anti-replay signer-deletion walks, and the WITHDRAW goal gate (assets.lovelace_of(spent_utxo.output.value) >= goal, crowdfund.ak:48) need value/output traversal the locked surface lacks.
- Script params (beneficiary/goal/deadline, crowdfund.ak:27-31) are unavailable on the locked surface: the one params-dependent source accept (SRC/withdraw-goal-met-ben-signs) fail-closes here -- the single disclosed DIFF.
- Net acceptance relation: the dust leg matches the original 3/3; every other source accept needs params or traversal and fail-closes. 10 original-shaped rows: 4 original accepts, 6 original rejects, 9 MATCH + 1 disclosed DIFF, 0 wrong-accepts. Claim: PARTIAL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

Lane uncertainties for the reviewer: 1) goal and wallets are declared in the CrowdfundDatumV1 module record for datum-shape fidelity although no in-policy leg can read them; a reviewer may prefer a minimal record (beneficiary, deadline only) — I followed the adjudicated CU-019/CU-144 record-owns-unattested-spellings convention (CU-144:44-53, CU-039:69-74). 2) Guard order mirrors the source WITHDRAW conjunct order (time, [goal dropped in comment], signer); sibling artifacts (CU-041, CU-007) wrote the signer leg first — cosmetic. 3) `dune exec karda -- check` was NOT run (plan L-4: lanes do not run builds; the controller verifies); the style-guide verification note records that the base-commit route rejects locked forms anyway, so this artifact stands accepted-pending-route per A6 for the wave integration gate re-verification.

## pascard

- Per-donor ledger datum CrowdfundDatum.wallets: Pairs<VerificationKeyHash, Int> (crowdfund.ak:23-25) has no surface type (no map/list-of-pairs; PAS-15(9), PAS-04 field types) — no datum record declared and no artifact arm reads the datum.
- WITHDRAW's assets.lovelace_of(spent) >= goal gate (crowdfund.ak:48) inexpressible — no lovelace accessor or Value operation (PAS-15(11)/(12)); goal parameter dropped outright (CU-039 waitTime precedent).
- RECLAIM's ledger arithmetic (dict.filter over signers, dict.values, list.reduce sum, crowdfund.ak:56-60) inexpressible (no loops/arithmetic; PAS-15(6)/(11)) — the donated_amount == lovelace_in branch split collapses to the common valid_after leg.
- RECLAIM's signer-must-be-a-donor filter and the anti-replay donors_removed check (crowdfund.ak:79-86) inexpressible — artifact requires no donor evidence.
- Continuing-output requirements (get_output_by_address at the script's own address, InlineDatum datum rebuild, crowdfund.ak:73-76,101-104) inexpressible — no output scan or own-address accessor (PAS-12; PAS-15(8)).
- All lovelace conservation legs (lovelace_in <= goal :67, lovelace_in < goal :91, conservation :89, sum == balance :114, lovelace_in < lovelace_out :111) inexpressible — dropped.
- Every arm carries an unsatisfiable SignedBy(nobody) require (56-zero placeholder const, PAS-21(3); CU-063 precedent) and fails closed (PAS-19(b)): DONATE's continuing-output/balance legs, WITHDRAW's goal gate, and RECLAIM's ledger/donor/conservation legs are all inexpressible in case arms, and the expressed subsets would admit source-rejected spends (pot drain via Donate, below-goal Withdraw, evidence-free Reclaim).
- Source None -> True datum-less unconditional accept (crowdfund.ak:121) is subsumed by the fail-closed arms: datum-less and datumed spends alike reject (fail-closed direction, not the source's two-policy split).
- Validator parameters relocated to typed placeholder consts (beneficiary 56-zero, deadline Integer 0), not datum relocation — disclosed instantiation/trust-model note (PAS-21(3)); nobody is a further placeholder const (not a source value) whose unsatisfiability closes every arm as written and as instantiated; net relation strictly stronger on every arm (header states per-arm).
- const deadline: Integer = 0 extends the typed-scalar-const form to Integer with no direct precedent in the accepted set — flagged for senior review.
- Source else(_) { fail } for non-spend purposes is implicit in the purpose pin; validator-declaration form is a PAS-15(2) gap.

Lane uncertainties for the reviewer: 1) const deadline: Integer = 0 generalizes the evidenced typed-scalar-const form (PAS-08/PAS-14 precedents are PaymentKeyHash only) to an Integer; no Integer const exists in the accepted set — senior review should confirm or overrule. 2) Placeholder 0 makes the Reclaim deadline guard vacuous until instantiation; the source has no literal to use. 3) PAS-21(3)'s default is datum relocation; I rejected it on CU-039's policy-change reasoning (donors author the continuing output's datum in Donate, so campaign params would become donor-settable against the source's script-hash-time pinning at crowdfund.ak:15). A reviewer preferring the default would restructure. 4) Parse not run (lane law): shell 2 is a route-register form expected to parse per the style-guide parse-gate note; the controller owns the gate.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), StartsAfter(0), SignedBy(beneficiary); 3-arm constr dispatch. Verdict battery pairs-3.json CU-011 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The WITHDRAW
  goal-met leg (assets.lovelace_of(spent_utxo.output.value) >= goal,
  crowdfund.ak:48) is guard-free: a signed, after-deadline spend is admitted
  regardless of pot size, so the pre-gap form ACCEPTED a source-shaped
  below-goal drain the source REJECTS (value-proven by r31 battery
  CU-011.prefail: artifact ACCEPTS, source REJECTS, default and -O1, pinned
  pluc). The guard cannot be restored on the locked surface (no value
  traversal), so the artifact now refuses: the honest guard
  PotMeetsGoal[tx;datum] spells the source check with an inexpressible
  operand and `karda check` / `karda compile` refuse with the located
  KARD-E2905 diagnostic (no artifact ships). Battery CU-011-cardano-foundation-template-crowdfund-ai.json re-verifies
  the refusal (CLAIM-VERIFIED).

## karda-r39 battery (CU-011-cardano-foundation-template-crowdfund-ai)

- Supersedes the gap record (PotMeetsGoal refusal, no artifact): the r39 translation takes the ADDENDUM-16 dust route and decides. 10 rows, 4 original accepts, 6 original rejects, 9 MATCH + 1 disclosed DIFF (SRC/withdraw-goal-met-ben-signs: source accepts with params ben/6000000/1000000, probe fail-closes), 0 wrong-accepts at default and -O1 (regenerated r39 battery log).
- Proven: datum-less dust rescues (donate/withdraw/reclaim, crowdfund.ak:119-121) accept; non-Action redeemers, below-goal and non-beneficiary withdraws, and minting purpose reject.

## karda-r36 battery (CU-011-cardano-foundation-template-crowdfund-ai)

- Lane 90 r36 keeps RECORDED-GAP (refusal already located: KARD-E2905 `PotMeetsGoal`, line 126; re-verified this session at check/compile default/-O1).
- Prefail triple adopts the reviewer group-C authentic-Aiken-context rows: r36-batteries/CU-011-cardano-foundation-template-crowdfund-ai.prefail.{karda,json} — 3 original-shaped rows (source rejects per crowdfund.ak:48,56-68,72-92; pre-gap form admits), re-verified this session with the pinned karda exe and pluc. Expect CLAIM-NOT-VERIFIED.
