# REVIEW — CU-169-marlowe-example-zero-coupon-bond x karda (W6 r1)

- **Verdict: REVISE** (one class-3 finding: the LIMITATIONS.md karda section omits the
  KRD-17-required net-acceptance-relation sentence — exact correction below. Zero blocking
  findings; a6_confirmed = true, so once the one-line correction is applied the artifact is
  recordable as accepted-pending-route per plan A6 / REVIEW-RUBRIC.md §5.)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30. W6 review
  round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.karda
  (189 lines, 9 code lines; sha256 f92f5c9738418acc68cf8c546ff987e1cffa90689461731e6f1423832c23d79a —
  verified this session, matches the ask's pin)
- **Source of record:** marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml (216 lines, read in full;
  sha256 f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a — verified this
  session, matches the ask's pin and the artifact header line 6). A W6 model-translation
  row: the source is a Marlowe CLI scenario driver whose single on-chain subject is the
  zero-coupon-bond contract AST embedded in the Initialize block (yaml:34-83), applied by
  the generic Marlowe V1 validator — judged per the ask against the pinned Marlowe V1
  semantics (marlowe/src/Language/Marlowe/Core/V1/Semantics.hs and
  Semantics/Types.hs, read at the row pin this session) and the unit's declared KRD-18
  subject selection, not against a direct-Plutus-port expectation.

## Per-class findings

One class-3 finding (§3 below). Classes 1, 2, 4, 5, 6 PASS with evidence.

### 1. Fidelity — PASS

- **Subject selection (KRD-18) disclosed and consistent.** The artifact translates the
  embedded two-When contract (lender role deposits 50 ADA principal, paid onward to the
  borrower role; borrower role deposits 53 ADA principal+interest before a second timeout,
  paid back to the lender role; both Whens fall to `close` on timeout) as the on-chain
  subject, and records the driver operations as untranslated with per-class reasons
  (artifact lines 148-158): wallets/balance checks = CLI host steps; the role-token mint =
  a minting purpose with no minting combinator (KRD-15(2), CU-084/CU-201 posture);
  Prepare/AutoRun = off-chain tx builders; Withdraw = Marlowe's separate role-payout
  validator. All five sibling languages in SOURCE.md render the same subject as a spending
  validator — the unit tells one policy story.
- **Every policy-bearing literal traceable, with verified line cites.** Loan 50000000
  lovelace (yaml:38), repayment add 50000000 and 3000000 = 53000000 lovelace (yaml:59-61,
  folded 53000000 at yaml:164; interest 3 ADA per yaml:27 comment), ada = empty currency
  symbol + empty token name (yaml:40-41, 63-64), outer When timeout 1929587625000
  (yaml:82) with `timeout_continuation: close` (yaml:83), inner When timeout 1961123625000
  (yaml:80) with close (yaml:81), both timeout attributions correctly assigned to the
  right When (inner timeout indented under the inner `when:` at yaml:55), all parties are
  role tokens — LenderRoleToken / BorrowerRoleToken at yaml:36-37, 42-43, 51-53, 57-58,
  65-66, 76-78 — no payment-key party anywhere. Every one of these yaml line cites was
  checked against the source read in full this session; all correct.
- **Upstream semantics citations verified at the row pin.** I read every cited range in
  the pinned repo copy: Semantics.hs:420-425 (MarloweData record marloweParams /
  marloweState / marloweContract), :430 (MarloweParams{rolesCurrency}), :586-597 (Close →
  refundOne loop), :620-630 (endTime < timeout → NotReduced; timeout <= startTime →
  timeout continuation; straddle → ambiguity error — exactly the artifact's three-fence
  reading at lines 46-51), :657-674 (reduceContractUntilQuiescent), :683-694 (IDeposit
  applies only on exact account ∧ party ∧ token ∧ amount equality), :720-733 (applyCases
  first match wins; [] → ApplyNoMatchError), :737-738 (only When accepts inputs), :758+
  (applyAllInputs), :1039 (`makeIsDataIndexed ''MarloweData [('MarloweData, 0)]` — the
  claimed ToData tag 0, exact line). Types.hs (Semantics/Types.hs): Party = Address |
  Role TokenName (:121-127), Token = Token CurrencySymbol TokenName (:170), Contract AST
  (:298-305), State record accounts/choices/boundValues/minTime (:311-316), InputContent
  = IDeposit|IChoice|INotify (:337-341), ToData tags IDeposit 0 / IChoice 1 / INotify 2
  (:1118). Safety/Transaction.hs: role-payout outputs for Party (Role r) (:147-155), role
  collection from inputs (:167-171, :241-247). All accurate; none overstated.
- **Fail-closed posture (KRD-17(b)) is sound, not silent simplification.** Verified
  independently: no redeemer reaches the locked policy (KRD-15(4) — no in-policy dispatch
  on the locked surface), so one body serves deposit-lend, deposit-repay and timeout-close
  inputs; the deposit fences are upper-bound (interval certainly ends before timeout,
  Semantics.hs:623) while the close fences are inclusive lower bounds (timeout <=
  startTime, Semantics.hs:627) — contradicting across arms over the same datum, and only
  the lower-bound view `tx[`validity;`from]` is a documented checked view (KRD-15(5),(6));
  the source authorizes by role-token presence reading tx value/mint
  (Safety/Transaction.hs:167-171), unsanctioned traversal; and the source states no
  signature anywhere (all parties are role tokens — verified over the whole yaml), so no
  CU-212-style partial body exists (no arm has a fully expressible guard set). This is the
  accepted CU-145/CU-138/CU-135 same-family disposition (CU-135 `.karda:68` contradicting
  fences and `:88` no-signature finding, CU-138 `.karda:66` the redeemer-blind soundness
  rule — both spot-verified this session).
- **Net acceptance relation correctly stated in the artifact.** "Strictly stronger — this
  artifact rejects every transaction; it accepts nothing the source accepts and nothing it
  rejects" (artifact lines 115-117). True: the body is the literal `0b` (artifact line
  177), which rejects per the Phase 8 authority ("0b rejects"), and the source accepts
  real transactions (the scenario's own AutoRun steps), so the empty acceptance set is a
  strict subset. Honest.

### 2. Surface legality — PASS

- All 9 non-comment lines (160, 166, 177, 178, 182-185, 188 — inventory taken by
  `grep -cvE "^\s*(/|$)"`) are exactly the locked fixture's forms:
  `imports:`PlutusV3`MarloweDataV1;` (fixture test/family/locked_fc01/family_vesting_claim.karda:2,
  sha256 ad279f33… verified against the style-guide pin); named policy lambda
  `zeroCouponBondLogic:{[tx;datum] … 0b };` (fixture:3-7, KRD-03/KRD-07 — a comment-only
  body ending in the `0b` reject atom is the KRD-17 reject-all posture, identical to the
  accepted CU-145/CU-138/CU-135 bodies); qualified datum type
  `MarloweDataV1.MarloweData` (fixture:11, KRD-14);
  `PlutusV3.spendingValidator[…;zeroCouponBondLogic];` (fixture:10-13);
  `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (fixture:16, KRD-05).
- Phase 8 authority (lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html,
  sha256 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4 — matches the
  style-guide pin, verified this session) sanctions the frozen extension list ("Freeze
  module, top-level imports:, namespace resolution, constrType, cast, spendingValidator,
  and exportValidator") and states "0b rejects and 1b becomes the required V3 Unit
  success"; the datum-module form (`VestingDatumV1.q` with `constrType[0; …]`) is the
  authority's own shape. The referenced MarloweDataV1 module is described in the header
  (fields marloweParams/marloweState/marloweContract in source order, tag 0 — verified
  against Semantics.hs:421-425, :1039) and not declared inline — the same
  fixture-and-precedent convention as the locked fixture's VestingDatumV1 and the accepted
  CU-145's MSStateV1 (KRD-14). No A7 violation: no invented syntax, no pseudo-import
  beyond the fixture form, no embedded UPLC.
- Hygiene greps run this session, all clean (exit 1): no `%` comment lines; no pre-lock
  or retired vocabulary (`plutus:` preamble, `on Tag`, `ctx:`, `constrTag`, `` cast` ``,
  `unwrapJust`, `require_always`, `SIGNER-COUNT`, `select `, `lookup[`, `0v`, `Payout[`,
  `join`, `align`, `covers`); no dot paths (`datum.x`) and no nested-lookup misreads
  (``tx`a`b``); no cross-language leakage in code (no CABOL/PasCard/CardaLog/AdaBasic
  forms — the only source-idiom words appear inside slash comments, as in the accepted
  CU-145).

### 3. Idiomaticity — ONE FINDING (class 3; the reason for REVISE)

- **F1 (class 3, campaign convention / KRD-17 recording law): the LIMITATIONS.md karda
  section claims the fail-closed posture but omits the mandatory net-acceptance-relation
  sentence.** KRD-17 (sections/karda.md) is explicit: "Every LIMITATIONS language section
  must state the net acceptance relation against the source — weaker / stronger /
  'neither weaker nor stronger'", and its DON'T clause bars claiming fail-closed without
  that sentence. The karda section (LIMITATIONS.md:49-60) says "Fail-closed follows the
  CU-135/CU-138/CU-145 precedent" but nowhere states the relation (grep for
  net/stronger/weaker/rejects over the section: only the route-rejection and
  precedent-sense hits). Every accepted karda precedent carries it — CU-145 ("net
  acceptance relation strictly stronger — the artifact rejects every transaction…"),
  CU-157, CU-159, CU-203, CU-212 (all verified this session) — as does the same-wave
  sibling CU-170 §karda ("Posture fail-closed (KRD-17(b)): net relation strictly
  stronger"). No recorded justification for the omission exists, and the ask's precedent
  rule makes an unjustified deviation from accepted convention an idiomaticity finding.
  The artifact header itself states the relation correctly (lines 115-117), so this is a
  companion-recording gap, not an artifact-body or honesty defect — but the rubric's
  ACCEPT requires zero findings across all six classes, and the W5 reviews count this
  exact sentence as a checked item.
  **Exact correction (for the revise lane / controller):** append to LIMITATIONS.md §karda
  (after the "Off-chain CLI operations…" bullet, mirroring CU-145's accepted wording):
  "Posture KRD-17(b) fail-closed: body is `0b`; net acceptance relation strictly stronger
  — the artifact rejects every transaction, accepting nothing the source accepts and
  nothing it rejects." No change to the .karda file is required.
- Artifact body itself is fully idiomatic: five-part fixture shape (comment header /
  imports / policy lambda / combinator / export), lowerCamelCase `zeroCouponBondLogic`
  (KRD-11), anchor comments mirroring the fixture's own combinator/export comments,
  header structure identical to the accepted CU-145/CU-138/CU-135 family. Lane id
  `w6-cu-169-karda` matches the operative W4/W5 convention (verified across all karda
  artifacts: `w4-cu-XXXX-karda`, `w5-cu-XXXX-karda`, `w6-cu-NNN-karda`) — the literal-text
  deviation from KRD-19(2) is the campaign-wide norm, disclosed in LIMITATIONS, not a
  finding (same disposition as the W5 CU-027 review).

### 4. Honesty — PASS (every testable claim audited; none overstated)

- Hashes: `shasum -a 256` on the artifact = f92f5c9738418acc68cf8c546ff987e1cffa90689461731e6f1423832c23d79a
  (matches the ask); on the yaml source = f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a
  (matches the ask, the artifact header line 6, and SOURCE.md line 9).
- Every upstream line-cite in the artifact header was verified against the pinned repo
  (evidence under class 1) — all accurate, including the ToData tag at Semantics.hs:1039
  (exact line) and the three-way timeout reading at Semantics.hs:620-630.
- LIMITATIONS karda claims audited: no-redeemer-dispatch (KRD-15(4) ✓ per style guide),
  upper-bound-fence unspellability (KRD-15(5),(6) ✓; Semantics.hs:623 ✓), role-token
  authorization reading value/mint (Safety/Transaction.hs:167-171, 241-247 ✓), no minting
  combinator (KRD-15(2) ✓), field-type gaps (only PubKeyHash/POSIXTime attested — matches
  the authority's datum-module example and the CU-145 precedent), rolesCurrency parameter
  gap (Semantics.hs:430 ✓; already datum-carried in the source — Semantics.hs:422 ✓;
  neither relocated nor left unresolved, per KRD-19(3) ✓), off-chain ops (✓ per yaml),
  route-check-not-run-by-lane + controller-verifies (consistent with VERIFICATION.md,
  which records the controller-run gate — and I reproduced it, class 6). The lane-id
  convention claim ("W2/W4 prefix convention") verified ✓.
- No overstated fidelity: the artifact's strongest claims — datum mirror faithful in
  shape, nothing relocated, strictly-stronger net relation — were each independently
  confirmed (class 1). No fabricated verification data (class 6 reproduction is
  verbatim-exact). The "No sibling CU-169 language artifacts exist yet" note is a
  temporal lane-session claim, not credited as proof; all four siblings now exist and
  agree on subject and posture.

### 5. License / provenance — PASS

- Complete A1 header block (artifact lines 1-12): unit id, corpus row CC-0169, repo
  marlowe-lang/marlowe-cardano, pin 99f432d8ef9dbd1b52b7fa089254de15913b490f, path
  marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml, source sha256 (verified),
  license Apache-2.0 (matches the corpus row per the ask), base commit 2c2700dc… (matches
  the campaign base), date 2026-09-30, lane w6-cu-169-karda, purpose `spending`
  (SOURCE.md karda row quotes the same). Reviewer field reads `queued (a senior review is
  pending; you never self-accept)` — correct for this artifact's first review round
  (reviews/w6-r1 holds no prior CU-169 karda dossier; only the cardalog and pascard
  siblings exist). License hygiene: Apache-2.0 source, permissive, no GPL/AGPL issue (A8).

### 6. Parse evidence — PASS

- VERIFICATION.md karda section records: command `dune exec karda -- check <artifact>`
  (via _build/install/default/bin/karda, snapshot copy), exit 1, mechanical state
  parse-rejected-route-prelock, first diagnostic `karda syntax line 1, column 1-line 1,
  column 1: unexpected character` — matching the rubric's expected pre-lock diagnostic
  shape for karda.
- Reproduced this session from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.karda`
  → output `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
  EXIT=1. Verbatim match with the recorded diagnostic.
- Route-register control: the same command on the locked fixture
  test/family/locked_fc01/family_vesting_claim.karda (sha256 ad279f33… matches the
  style-guide pin) exits 1 with the identical diagnostic — the rejection is the
  pre-lock route rejecting every locked-surface file, not an artifact-specific defect
  (karda.md verification note, HARNESS.md §Baseline route evidence).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses (imports line,
named lambda with `0b` body, qualified datum-type reference, spendingValidator,
exportValidator, slash comments) is sanctioned by the locked fixture, the Phase 8
authority (hash-verified) and sections/karda.md (class 2 evidence); (b) the parse failure
is reproduced and logged (class 6 evidence — my own run matches VERIFICATION.md
verbatim). The artifact records as accepted-pending-route once the single class-3
correction is applied.

## Checks run

1. `shasum -a 256` on the artifact and the pinned yaml source — both match the ask's pins.
2. Read in full: the artifact, zero-coupon-bond.yaml, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, the locked fixture; read the
   cited ranges of pinned Semantics.hs (420-425, 430, 586-630, 655-769, 1030-1045),
   Semantics/Types.hs (115-130, 165-175, 295-345, 1110-1125), Safety/Transaction.hs
   (140-175, 235-250).
3. `_build/install/default/bin/karda check <artifact>` — exit 1, diagnostic exactly as
   recorded; same command on the locked fixture — exit 1, identical diagnostic.
4. Hygiene greps: percent comments (none), pre-lock/retired vocabulary (none), dot
   paths / nested lookups (none), code-line inventory (exactly 9, all fixture-form).
5. Convention surveys: lane-id fields across all karda artifacts (`grep -h "^/ lane:"`);
   net-acceptance-relation presence in the karda sections of CU-145/CU-157/CU-159/CU-203/
   CU-212 (all present) and the W6 siblings CU-170/171/172/182/183/233 (present except
   CU-169); precedent spot-reads CU-145 (full), CU-135/CU-138 (fence, no-signature and
   soundness-rule cites).
6. Phase 8 authority: sha256 verified against the style-guide pin; constrType /
   extension-freeze / "0b rejects" passages extracted from the HTML.

## What I did NOT check

- Did not run dune/make builds or any compiler other than the existing
  `_build/install/default/bin/karda` binary (per ask); the binary was present and
  reproduced the recorded diagnostic.
- Did not verify the MarloweDataV1 datum-module file itself — no `.q` module files exist
  in-repo; the module reference is the campaign's fixture-and-precedent convention
  (identical to the locked fixture's VestingDatumV1 and the accepted CU-145's MSStateV1)
  and its described field set was verified against Semantics.hs:421-425/:1039. Not
  counted as a finding for the same reason the W5 CU-027 review did not count
  PriceBetDatumV1.
- Did not verify the four sibling languages' artifacts beyond SOURCE.md's karda row and
  the subject/posture consistency noted under class 1 (out of scope; each has its own
  review).
- Did not verify the controller-process claims ("each lane re-verified independently
  (5/5 provenance_ok)") beyond my own independent hash verification — lane in-session
  actions are not reconstructible; not credited as proof.
- Did not execute any corpus code (forbidden); the yaml/Semantics reads were text-only.
- Did not touch any campaign ledger, the artifact, or any file under
  examples/corpus-idiomatic/ (read-only review; sole writes are REVIEW.md and SHA256SUMS
  in this dossier).
