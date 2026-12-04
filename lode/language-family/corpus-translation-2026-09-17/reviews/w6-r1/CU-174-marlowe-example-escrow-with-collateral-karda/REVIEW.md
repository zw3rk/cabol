# REVIEW — CU-174-marlowe-example-escrow-with-collateral x karda (W6 r1)

- **VERDICT: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
  base-commit route rejects the artifact exactly as it rejects the locked fixture itself —
  REVIEW-RUBRIC.md §5 / plan A6). Zero blocking findings across the six rubric classes.
  One non-blocking companion-wording note is recorded under class 5 for the controller;
  it is not an artifact defect and breaches no rubric hook (reasoning there).
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30. W6 review
  round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  Reviewer is not the author lane.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.karda
  (237 lines, 9 code lines; sha256 d7e6e85af0ded71a1e36dda080f31b50d3b372d0c51566a0a4d26f1b676d70b3
  — verified this session with `shasum -a 256`, matches the ask's pin).
- **Source of record:** marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml (328 lines, read in
  FULL this session; sha256 4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe
  — verified this session, matches the ask's pin, the corpus row, and the artifact header
  line 6). A W6 model-translation row (waves/W6-selection.md:12-14,37: "Marlowe contracts
  are labelled model-translation tracks — the source is the Marlowe contract definition,
  not raw Plutus"): the source is a Marlowe CLI scenario driver whose single on-chain
  subject is the escrow-with-collateral contract AST embedded in the Initialize block
  (yaml:34-149), applied by the generic pinned Marlowe V1 semantics — judged per the ask
  against that semantics (marlowe/src/Language/Marlowe/Core/V1/Semantics.hs,
  Core/V1/Semantics/Types.hs, Language/Marlowe/Analysis/Safety/Transaction.hs — every
  cited range read at the row pin this session) and the unit's declared KRD-18 subject
  selection, not against a direct-Plutus-port expectation.

## Per-class findings

Classes 1–6 PASS with evidence; one non-blocking note under class 5.

### 1. Fidelity — PASS

- **Subject selection (KRD-18) disclosed and consistent.** The artifact translates the
  embedded five-When contract as the on-chain subject and records every driver operation
  as untranslated with a per-class reason (artifact lines 187-200): wallets and the nine
  CheckBalance ops = CLI host steps (yaml:7-21, 155-173, 196-200, 223-227, 250-254,
  274-278, 298-302, 310-314, 322-326 — each range checked against the yaml, all correct);
  the role-token Mint = a minting purpose with no minting combinator (KRD-15(2),
  CU-084/CU-201 posture); Prepare/AutoRun = off-chain transaction builders (yaml:151,
  177-190, 192, 204-217, 219, 231-244, 246, 258-268, 270, 282-292, 294 — all ranges
  verified); Withdraw redeems Marlowe's separate role-payout validator (yaml:306, 318).
  SOURCE.md shows all five unit languages rendering the same Initialize-contract subject
  as a spending validator — one policy story (KRD-18).
- **Every policy-bearing literal traceable, with verified line cites.** Checked one by
  one against the full source read: seller collateral IDeposit 10000000 ada by Role
  "SellerRoleToken" into the SellerRoleToken account (yaml:40-48; artifact 68-71,
  209-211); buyer collateral IDeposit 10000000 into the BuyerRoleToken account
  (yaml:51-59; artifact 72-75, 211-212); price IDeposit 50000000 by the buyer into the
  SELLER account (yaml:62-70; artifact 75-79, 212-214); the four choices — "Everything
  is alright" [0,0] → close (yaml:73-81), "Report problem" [1,1] → internal Pay 50000000
  seller-account → buyer-account then arbitration When (yaml:82-99, 101; artifact
  82-85), "Confirm problem" [1,1] → close (yaml:102-110; artifact 86-88), "Dispute
  problem" [0,0] → Pay 10000000 seller-account then 10000000 buyer-account, both to
  Party (Role "MediatorRoleToken"), then close (yaml:111-139; artifact 88-93); all four
  bounds singleton so the choice number is pinned (artifact 94 — true: [0,0]/[1,1]
  only); ada = empty currency symbol + empty token name with all six in-contract
  of_token blocks cited (yaml:44-46, 55-57, 68-70, 92-94, 121-123, 131-133 — verified);
  every party, account and payee is a role token, no payment-key party anywhere in the
  yaml (verified over the whole file). The five timeouts are attributed to the correct
  Whens: 1929587625000 outer/seller-collateral (yaml:148), 1961123625000 stage-2
  (yaml:146), 1992659625000 stage-3/price (yaml:144), 2024195625000 resolution
  (yaml:142), 2055731625000 arbitration (yaml:140) — artifact 71, 74, 78, 95-98 matches.
  Derived-balance narration verified by arithmetic: at the alright-close the seller
  account holds 60 ada (10 collateral + 50 price) and the buyer account 10 (artifact
  81-82 — correct); after report+confirm the price sits in the buyer's account (artifact
  87-88 — correct); after dispute the buyer account retains exactly the 50 ada price to
  refund at Close (artifact 92-93 — correct: 60 − 10 paid out).
  One trivial citation-range nit, not a finding: the party-role_token list at artifact
  lines 33-34 cites yaml:127-128 and 137-138, which land on the `to:`/`party:` lines of
  the two mediator payees; the `role_token:` value is the following line (129, 139). The
  narrated policy content is correct; only the range is one line short.
- **Upstream semantics citations verified at the row pin** (I read every cited range in
  the pinned repo copy): Semantics.hs:420-425 — the doc comment "This data type is a
  content of a contract's /Datum/" at :420 and `data MarloweData = MarloweData` with
  fields marloweParams/marloweState/marloweContract at :422-424 (artifact 38-41, 158-160
  exact, field order exact); :430 `newtype MarloweParams = MarloweParams {rolesCurrency
  :: CurrencySymbol}` (artifact 177-179); :526-539 refundOne; :594-598 the Close →
  refundOne reduction (artifact 64-66); :618-630 — `endTime < timeout` → NotReduced
  (:623), `timeout <= startTime` → timeout continuation (:627), straddle →
  AmbiguousTimeIntervalReductionError (:629-630) — exactly the artifact's three-fence
  reading at lines 50-56 and 118-128; :683-694 applyAction matching IDeposit only on
  account ∧ party ∧ token ∧ amount equality (artifact 45-46, 136-138); :695-696 IChoice
  on choice-id + bounds; :719-733 applyCases first-match-wins with `[] →
  ApplyNoMatchError` (artifact 48); :736-738 applyInput accepting only a When
  (artifact 49); :1039 `makeIsDataIndexed ''MarloweData [('MarloweData, 0)]` — the
  claimed ToData tag 0 at the exact line (artifact 41, 158-159). Types.hs: Party =
  Address | Role TokenName (:122-126, artifact 34-35), Token = Token CurrencySymbol
  TokenName (:170, artifact 29-30), Contract AST Close/Pay/If/When/Let/Assert
  (:298-304, artifact 168-169), State accounts/choices/boundValues/minTime (:311-316,
  artifact 166-167), InputContent = IDeposit|IChoice|INotify (:337-341, artifact 111),
  ToData tags IDeposit 0 / IChoice 1 / INotify 2 (:1118, artifact 111-112 — exact
  line). Analysis/Safety/Transaction.hs: the OutputDatumHash script output (:140-143,
  artifact 105-107), role-payout outputs for Party (Role r) at payoutAddress
  (:147-155, artifact 61-63), role collection from inputs and one-token-each
  roles-currency minting on both sides of the transaction (:167-176, artifact 57-61),
  inputsRequiredRoles (:241-247, artifact 58-59). All accurate; none overstated. (Note:
  the artifact's short path "Analysis/Safety/Transaction.hs" resolves to
  marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs — correct file.)
- **Fail-closed posture (KRD-17(b)) is sound, not silent simplification.** Verified
  independently: no redeemer reaches the locked policy (KRD-15(4) — no in-policy
  constructor dispatch exists on the locked surface), so one body serves deposit,
  choice and notify inputs; the deposit/choice fences are upper-bound (interval
  certainly ends before timeout, Semantics.hs:623) while the timeout closes are
  inclusive lower bounds (timeout <= startTime, :627) — contradicting across arms over
  the same datum, and only the effective lower bound `tx[`validity;`from]` is a
  documented checked view (KRD-15(5),(6)); role-token authorization reads tx value/mint
  (unsanctioned traversal); and the source states no signature anywhere (all five
  parties are role tokens — verified over the whole yaml), so no expressible guard set
  exists and a redeemer-blind body is sound only because it admits nothing (the CU-138
  soundness rule, artifact 113-115). The refusal to relocate role names into
  signature-bearing datum fields is the correct KRD-19(3) call (that would replace the
  role-token possession test itself — a policy change, artifact 145-148). This is the
  W4-accepted same-family disposition (CU-141/CU-142/CU-145/CU-146 `.karda` bodies read
  this session: identical `0b` bodies and anchor comments).
- **Net acceptance relation correctly stated.** Artifact 151-153: "strictly stronger —
  this artifact rejects every transaction; it accepts nothing the source accepts and
  nothing it rejects." True: the body is the literal `0b` (artifact 225), which rejects
  per the Phase 8 authority ("0b rejects"), and the source accepts real transactions
  (its own AutoRun steps), so the empty acceptance set is a strict subset. The same
  sentence is carried in LIMITATIONS.md §karda (line 54) — the KRD-17 recording law that
  the CU-169 sibling review found missing there is satisfied here.

### 2. Surface legality — PASS

- All 9 non-comment lines (202, 208, 225, 226, 230-233, 237 — inventory by
  `grep -nvE "^\s*(/|$)"`) are exactly the locked fixture's forms:
  ``imports:`PlutusV3`MarloweDataV1;`` (fixture test/family/locked_fc01/family_vesting_claim.karda:2,
  sha256 ad279f33… verified against the style-guide pin this session); named policy
  lambda `escrowWithCollateralLogic:{[tx;datum] … 0b };` (fixture:3-7, KRD-03/KRD-07);
  qualified datum type `MarloweDataV1.MarloweData` (fixture:11, KRD-14);
  `compiledValidator:PlutusV3.spendingValidator[…;escrowWithCollateralLogic];`
  (fixture:10-13); `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (fixture:16, KRD-05).
- **The constant-`0b` body is sanctioned — KRD-15(8)'s "confirm with review" resolved
  in the affirmative.** KRD-15(8) notes an unconditional policy degenerates to the
  constant Boolean result, "a combination not attested in any locked source — confirm
  with review". Confirmed: KRD-17 explicitly permits reject-all "as a policy lambda
  that never admits" when the whole policy is inexpressible, the Phase 8 authority
  states "0b rejects", and the W4-accepted CU-141/CU-142/CU-145/CU-146 plus the
  same-wave accepted CU-170/CU-172 karda artifacts all ship exactly this body. The
  KRD-15(8) concern (an always-ACCEPT degeneration teaching a no-condition policy) does
  not arise: this is the reject direction, with the net relation recorded.
- **The MarloweDataV1 import is the fixture-and-precedent convention, not a
  pseudo-import.** The module is imported, never declared inline (KRD-14); its content
  is disclosed in the header (artifact 155-173: tag 0, field names and order — verified
  against Semantics.hs:421-424, :1039) and its field-type gaps are recorded
  (LIMITATIONS §karda line 53). The locked fixture's own VestingDatumV1 has the same
  shape of provenance (a product module, PHASE8-DESIGN-ACTIONS.html "Vesting datum
  module" section), and the accepted CU-145's MSStateV1 is the identical convention;
  ~90 corpus karda artifacts each name a bespoke datum module. No A7 violation: no
  invented syntax, no embedded UPLC, no cross-language leakage in code.
- Phase 8 authority (lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html,
  sha256 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4 — verified
  this session, matches the style-guide pin) freezes module / imports: / constrType /
  cast / spendingValidator / exportValidator and documents the datum-module form.
- Hygiene greps run this session, all clean (exit 1): no `%` comment lines; no pre-lock
  or retired vocabulary (`plutus:` preamble, `on Tag`, `ctx:`, `constrTag`, `` cast` ``,
  `unwrapJust`, `require_always`, `SIGNER-COUNT`, `select `, `lookup[`, `0v`,
  `Payout[`, `join`, `align`, `covers`); no dot paths (`datum.x`) and no nested-lookup
  misreads (``tx`a`b``); no non-ASCII bytes.
- Route behavior is not the legality test (per the ask): the rejection reproduced in
  class 6 is the pre-lock route rejecting the locked surface — proven by the locked
  fixture itself rejecting identically under the same binary.

### 3. Idiomaticity — PASS

- Five-part fixture shape (comment header / imports / policy lambda / combinator /
  export), lowerCamelCase `escrowWithCollateralLogic` (KRD-11), `compiledValidator`
  matching the fixture's own binding, anchor comments at artifact 228-229 and 235-236
  mirroring the fixture's combinator/export comments (fixture:9, :15) verbatim in
  structure, per-leg narration inside the lambda as in the accepted family. Lane id
  `w6-cu-174-karda` (artifact 11) matches the operative campaign convention (verified
  across the W4/W5/W6 karda artifacts). No deviation from accepted precedent: the
  reject-all + export-registration + MarloweDataV1-mirror + header-narration package is
  exactly the W4-accepted CU-141/142/145/146 and same-wave accepted CU-170/172 shape.

### 4. Honesty — PASS (every testable claim audited; none overstated)

- Hashes: `shasum -a 256` on the artifact = d7e6e85af0ded71a1e36dda080f31b50d3b372d0c51566a0a4d26f1b676d70b3
  (matches the ask); on the yaml source = 4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe
  (matches the ask, the corpus row, the artifact header line 6 and SOURCE.md line 9).
- Every upstream line-cite in the artifact header was verified against the pinned repo
  (evidence under class 1) — all accurate, including Semantics.hs:1039 and Types.hs:1118
  at the exact lines. The LIMITATIONS §karda claim that "every line number cited in
  this artifact was re-verified against the pinned commit 99f432d this session
  (including Semantics.hs:736-738 applyInput and Types.hs:311-316 State)" checks out —
  I re-verified those two and every other cite myself.
- LIMITATIONS §karda audited item by item, all true: no redeemer carrier (KRD-15(4) ✓);
  contradicting fences with only the lower bound a checked view (KRD-15(5)/(6) ✓,
  Semantics.hs:623/:627/:629-630 ✓); role authorization reads value/mint
  (Transaction.hs:167-175, 241-247 ✓); no signature leg exists (Types.hs:122-126 ✓);
  interpreter machinery gaps (Semantics.hs:683-694 ✓); the Mint row gap (yaml:25-32 ✓,
  KRD-15(2) ✓); the MarloweParams roles-currency parameter gap (Semantics.hs:430 ✓) —
  and correctly characterized as ALREADY datum-carried in the source (marloweParams
  field, Semantics.hs:422 ✓), so nothing is relocated and no placeholder is invented
  (KRD-19(3) satisfied); datum-module field types unattested (only PubKeyHash/POSIXTime
  appear in the authority's datum-module example ✓); net acceptance strictly stronger
  ✓ (verified true); route not run by the lane + controller verifies ✓ (consistent with
  VERIFICATION.md, and I reproduced the gate — class 6).
- No overstated fidelity: the strongest artifact claims — datum mirror "faithful in
  shape" (single-constructor record, source field order, tag 0 — verified), "nothing is
  relocated" (verified), net relation (verified) — all hold. No fake verification data:
  the recorded diagnostic is verbatim what the binary prints.

### 5. License / provenance — PASS (one non-blocking companion note)

- Complete A1 header block (artifact lines 1-12): unit id, corpus row CC-0174, repo
  marlowe-lang/marlowe-cardano, pin 99f432d8ef9dbd1b52b7fa089254de15913b490f, path
  marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml, source sha256
  (verified), license Apache-2.0 (matches the corpus row and waves/W6-selection.md:37),
  base commit 2c2700dcc4… (matches the campaign base), date 2026-09-30, lane
  w6-cu-174-karda, purpose `spending` (consistent with the spendingValidator call site
  and the unit's subject story). Reviewer field reads `queued (a senior review is
  pending; you never self-accept)` — correct: this is the artifact's first review round
  (no prior CU-174 karda dossier existed; this dossier was created by this review), per
  KRD-19(1) and the ask's reviewer-field rule. License hygiene: Apache-2.0 source,
  permissive, no GPL/AGPL issue (A8).
- **Non-blocking note for the controller (not an artifact defect):** SOURCE.md §karda
  (line 38) says the artifact follows "the accepted CU-169/170/171/172 W6 sibling
  conventions". Status word inaccurate: SOURCE.md was assembled 2026-09-30 18:25, before
  any W6 review ran (the w6-r1 dossiers post 18:25); at review time CU-170-karda and
  CU-172-karda are ACCEPT but CU-169-karda and CU-171-karda are REVISE round 1 — and the
  unit's own LIMITATIONS.md §adabasic (line 42) characterizes the siblings as
  "untracked in-flight files, not accepted precedent". Every convention the phrase
  points at is independently sanctioned (locked fixture, Phase 8 authority, W4-accepted
  CU-141/142/145/146 — all read this session), the artifact's own header precedent
  cites (lines 110, 200) carry no status claim and rest on W4-accepted units, and the
  artifact header itself is complete and correct — so no rubric hook (A1/A8) is breached
  and nothing unsanctioned is propped up. Recommended controller fix when recording:
  reword to "the same-wave CU-169/170/171/172 sibling conventions (the accepted W4
  reject-all posture)". Recorded here so the campaign record does not propagate a
  wrong sibling status; it does not gate this artifact.

### 6. Parse evidence — PASS

- VERIFICATION.md §karda records: command `dune exec karda -- check <artifact>`
  (executed via _build/install/default/bin/karda, snapshot copy), exit 1, mechanical
  state parse-rejected-route-prelock, first diagnostic `karda syntax line 1, column
  1-line 1, column 1: unexpected character` — the rubric's expected pre-lock karda
  diagnostic shape.
- **Reproduced this session** from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.karda`
  → output `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
  EXIT=1. Verbatim match with the recorded diagnostic.
- Route-vs-artifact discrimination: the locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` under the same binary
  (`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`)
  prints the identical diagnostic and exits 1 — the rejection is the base-commit
  pre-lock route rejecting the locked surface, not artifact-specific syntax (A6 basis;
  style-guide verification note).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class 2: nine code lines, all fixture/Phase-8/KRD forms; the
constant-`0b` reject-all body sanctioned by KRD-17 and the accepted precedent; the
datum-module import per KRD-14 and the fixture convention). (b) The parse failure is
reproduced by me and logged in VERIFICATION.md (verbatim diagnostic, exit 1), and the
identical rejection of the locked fixture under the same binary proves the rejection
stems from the pre-lock route. The artifact is therefore recordable as
**accepted-pending-route**, to be re-verified at the wave integration gate.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact and the pinned yaml source (both match the ask's pins).
2. Full read of escrow-with-collateral.yaml (328 lines) and of the artifact (237 lines);
   every yaml line-range the artifact cites checked against it.
3. Every upstream cite read at the pin: Semantics.hs ranges 418-432, 524-540, 592-599,
   618-632, 683-697, 717-740, 1037-1041; Types.hs 120-127, 168-172, 296-317, 335-342,
   1115-1120; Analysis/Safety/Transaction.hs 138-176, 239-248; Scripts.hs 1-14
   (SOURCE.md's precompiled-validator claim).
4. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1,
   column 1-line 1, column 1: unexpected character`; same command on the locked fixture
   → identical output, exit 1.
5. Fixture sha256 `ad279f33…` verified against the style-guide pin; Phase 8 authority
   sha256 `454ed2ab…` verified; style guide karda.md sha256 matches the sibling
   reviews' pin (5a09e1ed…).
6. Code-line inventory `grep -nvE "^\s*(/|$)"` (9 code lines) and hygiene greps
   (percent comments, pre-lock/retired vocabulary, dot paths, nested lookups,
   non-ASCII) — all clean.
7. Companion audit: SOURCE.md / LIMITATIONS.md / VERIFICATION.md read in full; every
   karda-section claim tested (class 4); sibling review status checked read-only in
   reviews/w6-r1/ for the class-5 note; waves/W6-selection.md row confirmed.
8. Precedent reads: locked fixture, CU-141/142/145/146 karda (W4 accepted), CU-084/201
   karda posture, CU-170/172 SOURCE.md karda bullets, and the CU-169/CU-170/CU-171/CU-172
   W6-r1 REVIEW.md verdict lines (calibration; reviewer documents, not translator
   self-reports).

## What I did NOT check

- I did not run `dune build` / `make` or any build (forbidden by the ask); the karda
  check binary was used as found at _build/install/default/bin/karda (symlink to
  _build/default/src/karda/karda_main.exe, sha256 aab73cf1…). Its version provenance
  relative to the campaign base commit was not independently established.
- I did not execute any corpus code, and I did not verify the Marlowe semantics beyond
  reading the cited Haskell at the pin (no Isabelle/spec cross-check, no execution).
- I did not review the unit's other four language artifacts (cabol/pascard/adabasic/
  cardalog) beyond the claims in the shared SOURCE.md/LIMITATIONS.md that bear on the
  karda row's subject-selection consistency; their reviews are separate asks.
- I did not credit anything in SOURCE.md/LIMITATIONS.md as proof (bias control): every
  credited fact above was re-established from the source, the pin, the authorities, or
  a command I ran. The class-5 note is the one claim that failed that audit.
- I did not check whether the W6 siblings' datum-module mirrors agree field-for-field
  with this one beyond the MarloweData record itself (no cross-artifact datum diff).
- Ledger untouched: no writes outside this dossier (REVIEW.md, SHA256SUMS only).
