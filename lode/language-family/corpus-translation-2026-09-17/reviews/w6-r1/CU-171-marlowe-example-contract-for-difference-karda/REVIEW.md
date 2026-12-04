# REVIEW — CU-171-marlowe-example-contract-for-difference x karda (W6 r1)

- **Verdict: REVISE** (one class-3 finding: the LIMITATIONS.md karda section omits the
  KRD-17-mandatory net-acceptance-relation sentence and the off-chain-driver-ops bullet
  that both in-wave siblings carry — exact corrections below. Zero blocking findings
  in classes 1, 2, 4, 5, 6; **a6_confirmed = true**, so once the two-bullet correction
  is applied to LIMITATIONS.md (no change to the .karda file) the artifact is recordable
  as accepted-pending-route per plan A6 / REVIEW-RUBRIC.md §5.)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30. W6 review
  round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.karda
  (234 lines, 9 code lines — inventory by `grep -cvE "^\s*(/|$)"`; sha256
  3c70b3ba426e99c1ebfb3ba6f7dedf445d68f0ef52923724e473685711489a82, verified this
  session, matches the ask's pin and coverage.jsonl).
- **Source of record:** marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml (336 lines, read
  in full; sha256 d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b,
  verified this session, matches the ask's pin and the artifact header line 6). A W6
  model-translation row: the source is a Marlowe CLI scenario driver whose single
  on-chain subject is the contract-for-difference contract AST embedded in the
  Initialize block (yaml:41-182), applied by the generic Marlowe V1 validator — judged
  per the ask against the pinned Marlowe V1 semantics (marlowe/src/Language/Marlowe/
  Core/V1/Semantics.hs, Semantics/Types.hs, Analysis/Safety/Transaction.hs, read at the
  row pin this session) and the unit's declared KRD-18 subject selection, not against a
  direct-Plutus-port expectation.

## Per-class findings

One class-3 finding (§3 below). Classes 1, 2, 4, 5, 6 PASS with evidence.

### 1. Fidelity — PASS

- **Subject selection (KRD-18) disclosed and consistent.** The artifact translates the
  embedded CFD contract as the on-chain subject and records every driver operation as
  untranslated with per-class reasons (artifact lines 189-199): wallet creation and
  balance assertions = CLI host steps (yaml:7-21, 188-334); the role-token mint = a
  minting purpose with no minting combinator (KRD-15(2), CU-084/CU-201 posture — both
  verified ACCEPT in coverage.jsonl this session); Prepare/AutoRun = off-chain
  transaction builders; Withdraw = Marlowe's separate role-payout validator. SOURCE.md's
  karda row declares the same subject. The cabol/adabasic/cardalog/pascard siblings
  render the same contract as a spending program — one policy story per unit.
- **Every policy-bearing element of the embedded contract is traced with verified yaml
  cites.** Party margin IDeposit 20000000 ada by/into Role PartyRoleToken before
  timeout 1929587625000 (artifact:84-87, 208-210; yaml:42-50, :181); counterparty
  margin 30000000 ada by/into Role CounterpartyRoleToken before 1961123625000
  (artifact:87-91, 210-211; yaml:53-61, :179); two caseless Whens timing through
  1645590825000 and 1645590885000 into the choice Whens (artifact:104-106; yaml:63-65,
  76-78); IChoice "Price in first window"/"Price in second window", owner Role
  OracleRoleToken, bounds 0..1000000000, before 2024195625000 / 2087267625000
  (artifact:91-96; yaml:66-74, 79-87, :175, :177); settlement If — decrease pays
  min(p1−p2, 30000000) from the counterparty account to the party account (artifact:
  97-100; yaml:100-130), increase pays min(p2−p1, 20000000) from the party account to
  the counterparty account (artifact:100-103; yaml:143-173), equal prices close
  (yaml:174); every timeout continuation close/refund (artifact:106-107; yaml:176, 178,
  180, 182). All yaml line numbers re-checked against the source read this session; the
  scenario-trace arithmetic (82→62 party, 62→32 counterparty, prices 10000000/25000000,
  increase 15000000 capped by the 20000000 margin, redemptions 5000000 and 45000000,
  artifact:43-53) matches the yaml's own balance comments (yaml:194-200, 227-233,
  254-260, 310-334). Ada-as-empty-symbol/token spelled per source (yaml:46-48, 122-124,
  165-167; Types.hs:170 `data Token = Token CurrencySymbol TokenName`, verified).
- **The pinned-semantics reading is accurate — every load-bearing Haskell citation
  verified exact at the row pin** (files located under
  .../99f432d8ef9d/marlowe/src/Language/Marlowe/): Semantics.hs:420-425 MarloweData
  "content of a contract's /Datum/" with fields marloweParams/marloweState/
  marloweContract in that order; :430 `newtype MarloweParams = MarloweParams
  {rolesCurrency :: CurrencySymbol}`; :1039 `makeIsDataIndexed ''MarloweData
  [('MarloweData, 0)]` (ToData tag 0 — the datum-mirror claim); :623 `if endTime <
  timeout` upper-bound case fence; :627 `if timeout <= startTime` inclusive close
  fence; :629-630 AmbiguousTimeIntervalReductionError; :684-694 applyAction IDeposit
  exact four-field equality; :695-705 IChoice ChoiceId equality + inBounds;
  :720-733 applyCases first-match-wins; :736-738 applyInput only on When else
  ApplyNoMatchError; :594-597 Close→refundOne; :599-601 Pay reduction; :631-634 Let;
  :657-660 reduceContractUntilQuiescent. Types.hs:121-127 `Party = Address … | Role
  TokenName` (the no-signature finding's ground); :162 ChoiceId; :207-208 UseValue/Cond;
  :225-226 ValueGT/ValueLT; :237 Bound; :298-305 Contract AST; :311-316 State record;
  :337-341 IDeposit/IChoice/INotify; :494 inBounds inclusive; :1118 input ToData tags
  0/1/2. Safety/Transaction.hs:147-155 Role payments become role-payout outputs;
  :167-171 role tokens collected from inputs; :241-247 inputsRequiredRoles. Zero
  mismatches.
- **Posture is the sanctioned rung and honestly netted.** The body is `0b` (artifact:
  223) — KRD-17(b) fail-closed, redeemer-blind under KRD-15(4), matching the accepted
  CU-145/CU-138/CU-135 family (CU-145 .karda:195-219 read side-by-side: same
  comment-only body ending `0b`, same combinator, same export registration). The
  header states the net relation (artifact:154-157: "strictly stronger — this artifact
  rejects every transaction") — the correct direction for reject-all, and the wording
  convention of accepted CU-145 (.karda:137). No silent simplification: every
  inexpressible leg (dispatch, both fence kinds, datum-carried timeouts, choice
  bounds/equality, role-token presence, let/Cond/observation/payout/re-lock machinery)
  is enumerated at artifact:124-153 with rule ids.

### 2. Surface legality — PASS

- All 9 non-comment lines (201, 207, 223, 224, 228-231, 234) are exactly the locked
  fixture's forms: `imports:`PlutusV3`MarloweDataV1;` (fixture
  test/family/locked_fc01/family_vesting_claim.karda:2 — fixture sha256
  ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153 verified against
  the style-guide pin); named policy lambda `contractForDifferenceLogic:{[tx;datum] …
  0b };` (fixture:3-7 shape; the comment-only `0b` body is the KRD-17 reject-all
  posture, identical to accepted CU-145); qualified datum type
  `MarloweDataV1.MarloweData` (fixture:11, KRD-14); `PlutusV3.spendingValidator[…;
  contractForDifferenceLogic];` (fixture:10-13); `PlutusV3.exportValidator[
  `compiledValidator;compiledValidator];` (fixture:16, KRD-05).
- Phase 8 authority (lode/critical-review/controller-full-code-review-2026-09-12/
  PHASE8-DESIGN-ACTIONS.html, sha256 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f
  287bc6e60cc370f9bf4 — matches the style-guide pin, verified this session) sanctions
  the frozen extension list ("Freeze module, top-level imports:, namespace resolution,
  constrType, cast, spendingValidator, and exportValidator contracts") and states
  "Thus 0b rejects and 1b becomes the required V3 Unit success"; the datum-module form
  (`VestingDatumV1.q` with `constrType[0; …]`, tag 0 + ordered fields) is the
  authority's own shape, and the artifact's described MarloweData mirror (tag 0,
  marloweParams/marloweState/marloweContract in source order) matches it.
- Hygiene greps run this session, all clean (count 0): no `%` comments, no tabs, no
  pre-lock/retired vocabulary (`plutus:` preamble, `on Tag`, `ctx:`, `constrTag`,
  `` cast` ``, `unwrapJust`, `require_always`, `SIGNER-COUNT`, `select `, `lookup[`,
  `0v`, `Payout[`, `join`, `align`, `covers`), no dot paths (`datum.`), no
  cross-language leakage. No A7 violation: no invented syntax, no embedded UPLC.
- **MarloweDataV1 module (observation, not a finding — integration-gate item O-1).**
  The module is not a file in this repo (`grep -rln MarloweDataV1` hits only W6
  artifacts, their companions and the two sibling w6-r1 reviews) and is not in the
  authority's frozen import list ("PlutusV3, VestingDatumV1, cardano_plutus_v3, and
  vesting_datum_v1") — but neither is accepted CU-145's MSStateV1 (W4 r1 ACCEPT,
  verified in coverage.jsonl; same grep class), and the locked fixture's own
  VestingDatumV1 is likewise not a repo file. The campaign convention (fixture-and-
  precedent module reference, field set described in the header and verified against
  Semantics.hs:420-425/:1039, LIMITATIONS.md:49 recording the field-type gap) is
  followed; the policy reads no datum field, so nothing policy-bearing rests on
  resolution. Membership of MarloweDataV1 in the installed module set belongs to the
  wave integration gate — same disposition as the CU-169/CU-170 sibling reviews.

### 3. Idiomaticity — ONE FINDING (class 3; the reason for REVISE)

- **F1 (class 3, KRD-17 recording law): the LIMITATIONS.md karda section omits the
  mandatory net-acceptance-relation sentence, and lacks the off-chain-driver-ops
  bullet both in-wave siblings carry.** KRD-17 (sections/karda.md) is explicit:
  "Every LIMITATIONS language section must state the net acceptance relation against
  the source — weaker / stronger / 'neither weaker nor stronger'", and its DON'T clause
  bars claiming fail-closed without that sentence. The karda section
  (LIMITATIONS.md:43-52) records dispatch/fences/mint/identity-literal/datum-field/
  route gaps but states no net relation and no posture (grep over the section for
  net/stronger/weaker/rejects/fail-closed: zero policy hits — only the lane-uncertainty
  paragraph's route-rejection sentence). The accepted in-wave sibling CU-170 §karda
  carries "Posture fail-closed (KRD-17(b)): net relation strictly stronger - the
  artifact rejects every transaction" (and got ACCEPT); the same-wave CU-169 review
  issued REVISE for exactly this omission; prior-wave accepted karda artifacts carry
  the sentence in LIMITATIONS (CU-145). The section also lacks the driver-ops bullet
  CU-169 §karda ("Off-chain CLI operations (wallets, mint, Prepare/AutoRun, Withdraw,
  CheckBalance) are host machinery…") and CU-170 §karda ("Withdraw/payout validator
  and balance assertions are host machinery; no second program on this surface")
  both carry — here that content lives only in the artifact header (lines 189-199);
  KRD-18 asks for the subject-choice disclosure in "the slash-comment header and
  LIMITATIONS together". No recorded justification for either omission exists, and
  the ask's precedent rule makes an unjustified deviation from accepted convention an
  idiomaticity finding. The artifact header itself states the relation correctly
  (lines 154-157), so this is a companion-recording gap, not an artifact-body or
  honesty defect — but rubric ACCEPT requires zero findings across all six classes.
  **Exact correction (for the revise lane / controller): append two bullets to
  LIMITATIONS.md §karda (after the route bullet, mirroring the accepted CU-170/CU-145
  wording):** (1) "Posture KRD-17(b) fail-closed: body is `0b`; net acceptance
  relation strictly stronger — the artifact rejects every transaction, accepting
  nothing the source accepts and nothing it rejects." (2) "Off-chain CLI operations
  (wallet creation, CheckBalance, Prepare/AutoRun, Withdraw) are host machinery with
  no on-chain representation here; the role-payout validator is a second script
  outside this artifact." **No change to the .karda file is required.**
- Artifact body itself is fully idiomatic: five-part fixture shape (comment header /
  imports / policy lambda / combinator / export), lowerCamelCase
  `contractForDifferenceLogic` (KRD-11), anchor comments mirroring the fixture's own
  combinator/export comments verbatim in intent, header structure identical to the
  accepted CU-145/CU-138/CU-135 family and the W6 siblings. Lane id
  `w6-cu-171-karda` (artifact:11) matches the operative campaign convention
  (coverage.jsonl records `w4-cu-0145-karda`, `w6-cu-169-karda`, `w6-cu-170-karda`,
  `w6-cu-171-karda` in the same shape) — the literal-text deviation from KRD-19(2)'s
  `wave-` prefix is the campaign-wide norm already dispositioned as not-a-finding by
  the prior reviews; not re-litigated.

### 4. Honesty — PASS (every testable claim audited; none overstated)

- **Citation audit: zero mismatches.** All Semantics.hs/Types.hs/Safety-Transaction.hs
  cites listed under class 1 were re-verified by me against the hash-verified pinned
  repo copy (shasum d0df1d14…f2e1b matches the ask and header line 6; Semantics.hs
  sha256 8c89b496…, Types.hs dbf7d251…, Transaction.hs 082e74dd… recorded in
  SHA256SUMS). The LIMITATIONS lane-uncertainty claim "All … line citations were
  re-verified in this session" holds on my full sample. All yaml line cites spot-
  checked against my own full read of the source (see class 1).
- **No overstated fidelity.** The header's "Net acceptance relation … strictly
  stronger — this artifact rejects every transaction" (artifact:154-157) is the
  correct direction for a `0b` body and is stated before any capability discussion;
  the datum mirror is claimed shape-faithful only ("faithful in shape", artifact:167)
  with field-type spellings recorded as gaps (artifact:172-176, LIMITATIONS.md:49).
  The redeemer-blind soundness argument (artifact:117-122) matches the accepted
  CU-138 rule and the pinned applyAction/applyCases reading.
- **No fake verification data.** VERIFICATION.md's karda row (command via
  _build/install/default/bin/karda snapshot, exit 1, parse-rejected-route-prelock,
  diagnostic) reproduces exactly under my own run (see class 6); the coverage row
  records the same exit/state/diagnostic. The controller-assembled SOURCE.md karda
  row accurately reflects the artifact header. Bias control observed: no translator
  self-report was requested or reconstructed; SOURCE.md/LIMITATIONS.md claims were
  audited against reality, not credited.

### 5. License/provenance — PASS

- Artifact header (lines 1-12) carries every A1 field: unit id, corpus row CC-0171,
  repo marlowe-lang/marlowe-cardano, pin 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  path, source sha256 (verified), license Apache-2.0 (matches the corpus row),
  purpose spending, base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches the
  ask), date 2026-09-30, lane w6-cu-171-karda. Reviewer field reads `queued (a senior
  review is pending; you never self-accept)` — the `queued` value is correct for an
  artifact not yet through a review round, in the identical spelling accepted for
  CU-145/CU-169/CU-170 (KRD-19(1): never self-fill). Apache-2.0 is permissive — no
  A8 hygiene issue. SOURCE.md repeats the block consistently.

### 6. Parse evidence — PASS (reproduced)

- VERIFICATION.md:30-35 records command `dune exec karda -- check <artifact>`
  (executed via the _build/install/default/bin/karda snapshot), exit 1, mechanical
  state parse-rejected-route-prelock, first diagnostic "karda syntax line 1, column
  1-line 1, column 1: unexpected character".
- **Reproduced this session** from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/
  examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-
  difference/CU-171-marlowe-example-contract-for-difference.karda` → output exactly
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`, exit 1.
  Matches VERIFICATION.md, the style guide's baseline-route note (fixture rejected
  with the same diagnostic, 2026-09-22), and the coverage row. Per A6 and the ask,
  this is evidence, not a defect: the route speaks the pre-lock register and rejects
  at line 1 column 1 (the `/` comment opener).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned:
the 9 code lines are the fixture's exact forms (class 2), `0b` is authority-sanctioned
("0b rejects"), the reject-all-with-export posture is the accepted CU-145 precedent,
and the MarloweDataV1 import follows the campaign's fixture-and-precedent module
convention (module-set membership flagged as integration-gate item O-1, not a
legality defect). (b) The parse failure is reproduced and logged (class 6).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + pinned source yaml — both match the ask's pins.
2. Full read of contract-for-differences.yaml (336 lines) and the artifact (234 lines).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic reproduced.
4. `shasum -a 256` on locked fixture + Phase 8 authority — both match style-guide pins.
5. Code-line inventory `grep -cvE "^\s*(/|$)"` → 9; hygiene greps (12 patterns) → 0.
6. 25+ pinned Haskell citation checks via sed at the row pin (Semantics.hs, Types.hs,
   Safety/Transaction.hs) — all exact.
7. Authority passage extraction (tag-stripped) for the freeze list, `0b` ruling,
   slash-comment ruling, datum-module form.
8. Module-existence searches (`grep -rln MarloweDataV1`, `VestingDatumV1` across
   src/, test/, lode/) — module not a repo file; convention check against CU-145.
9. Read-only coverage.jsonl checks: CU-084/135/138/142/145/201 karda all ACCEPT in
   prior waves; CU-171 karda row review=queued, gate_verdict=OK.
10. Comparison reads: CU-145 .karda body, CU-169/CU-170 .karda headers, CU-169/CU-170
    LIMITATIONS §karda, sibling w6-r1 REVIEW.md verdicts (context only; verdict here
    formed independently from the artifact, source, authorities and rubric).

## What I did NOT check

- Did not run dune/make builds or any compiler other than the existing
  `_build/install/default/bin/karda` binary (per ask); the binary was present and
  reproduced the recorded diagnostic.
- Did not verify that MarloweDataV1 actually resolves in the installed module set —
  no `.q` module files exist in-repo; per the fixture-and-precedent convention
  (CU-145's MSStateV1) this is integration-gate item O-1, not counted as a finding.
- Did not verify the four sibling languages' artifacts beyond SOURCE.md's rows and
  the subject/posture consistency noted under class 1 (each has its own review).
- Did not check the campaign ledgers beyond read-only greps of coverage.jsonl
  (precedent acceptance states); no ledger was modified.
- Did not re-derive Marlowe semantics beyond the cited passages; citations outside
  my sample (e.g. Semantics.hs:617-618, 640-648, Types.hs:1120) were not separately
  opened, and none of the audited ones mismatched.

## Integration-gate items (non-blocking, for the controller)

- **O-1:** membership of `MarloweDataV1` in the installed module set (same item as
  CU-169/CU-170 siblings' reviews) — confirm resolution or add the module at the gate.
- **O-2:** apply F1's two-bullet LIMITATIONS.md correction (revise lane or controller)
  before recording the final verdict; no .karda change is needed.
