# REVIEW — CU-175-marlowe-example-guaranteed-coupon-bond × adabasic (W6 round 2)

**VERDICT: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true — every locked-surface
form used is authority-sanctioned and the pre-lock parse rejection is reproduced by me and
logged in VERIFICATION.md and the coverage ledger). FINAL at this round per the L-5 verdict law.

- **Unit:** CU-175-marlowe-example-guaranteed-coupon-bond (corpus row CC-0175, Marlowe example —
  Guaranteed coupon bond, category Coupon bond, Apache-2.0)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.abas`
  (sha256 `43f3eeb16fb71c2c5aa047bfc045dda84dc96a64fc67850312881f5de83db51b`, verified this
  session — matches the ask and the coverage-ledger row)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after
  the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 2 (campaign plan T-21/L-5).
- **Task:** post-acceptance controller-fix verification + full afresh six-class rescore. The
  round-1 ACCEPT does not carry; every class was re-scored from the final bytes on disk.
- **Bias control:** the translator's, reviser's and controller's notes are not proof. The unit's
  SOURCE.md and LIMITATIONS.md are controller-assembled; every claim in them I could test was
  audited against reality and none was credited as proof. The ask's own description of the fix
  was verified against the bytes, not trusted.

## Controller-fix verification (the three audit questions)

### (1) The fix is exactly as described, and it corrects a real mislabel against the pinned sources

`git diff 7f29d5d56 a7cf7f6bd -- examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/`
(authoring commit → controller-fix commit "campaign(w6): revise r1 applied (13/13 lanes) +
controller fix of 3 r1-accepted cells") shows exactly three hunks, all in prose:

1. `.abas:8` (purpose header token): "the role-payout redemption boundary is rewarding and the
   role-token mint is minting -- both recorded gaps" → "the role-payout redemption boundary is a
   second spending validator (the role-payout script) and the role-token mint is minting -- both
   recorded gaps" — exactly the correction the CU-169 r1 review prescribed
   (`reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-adabasic/REVIEW.md:65-67`, F-1
   correction 1).
2. `.abas:54-59` (banner paragraph): "run on the rewarding role-payout validator and are a
   recorded non-spending-purpose gap (ABA-20), as is the role-token mint (:17-24)" → "run on the
   separate role-payout spending validator (role token required in valueSpent; withdrawn by
   spending the payout UTxO -- per Run.hs withdrawFunds) and are a recorded second-script gap
   (ABA-20: no value access, no pair-datum schema), while the role-token mint (:17-24) is the one
   minting-purpose gap" — the CU-169 r1 prescribed correction 2 (ibid. :68-73) nearly verbatim
   (only "-- per Run.hs" vs "-- Run.hs" and "one minting-purpose gap" vs "one true
   minting-purpose gap" differ; the prescription was exemplary "e.g." wording, not mandatory
   verbatim), and byte-comparable to the revised sibling CU-169 banner
   (`CU-169-marlowe-example-zero-coupon-bond.abas:42-48`).
3. `LIMITATIONS.md:41` (adabasic bullet): the rewarding mislabel replaced by the corrected
   second-spending-validator wording (CU-169 r1 correction 3), plus an honest provenance note
   recording the post-acceptance controller fix and that this cell's r1 review missed the
   mislabel.

The corrected substance is accurate against the pinned repo `99f432d8ef9d`, verified by me
directly (not from the sibling review or the controller note):

- `marlowe/src/Language/Marlowe/Scripts.hs:12-13` — `payoutValidator :: PlutusScript
  PlutusScriptV2` (precompiled `scripts/marlowe-rolepayout.plutus`): a second validator script,
  distinct from `marloweValidator` (:9-10).
- `marlowe/test/response-to-audit-report.md:2074-2089` — the pinned audit record carries the
  validator's typing and body: `rolePayoutValidator = mkTypedValidator @TypedRolePayoutValidator
  … wrap = Scripts.mkUntypedValidator @_ @(CurrencySymbol, TokenName) @()` (a spending
  validator: datum `(CurrencySymbol, TokenName)`, redeemer `()`) and
  `mkRolePayoutValidator (currency, role) _ ctx = Val.singleton currency role 1 \`Val.leq\`
  valueSpent (scriptContextTxInfo ctx)` — i.e. role token required in `valueSpent`, exactly as
  the corrected banner states. (The pinned tree ships this validator only as the compiled blob;
  this audit-record excerpt is the on-pin textual source of the policy.)
- `marlowe-cli/src/Language/Marlowe/CLI/Run.hs:813-893` — `withdrawFunds` queries UTxOs at the
  role validator address (`mtRoleValidator` → `roleAddress`), filters them by the role-datum
  hash, and builds `spend = buildPayFromScript roleScript (Just roleDatum) roleRedeemer . fst <$>
  utxos` (:871) — the payout is withdrawn by **spending** the payout UTxO, not by a stake-reward
  withdrawal. `marlowe-cli/src/Language/Marlowe/CLI/Export.hs:601-602, 620-633, 676-680`
  corroborate: `buildRoleAddress` places `payoutValidator` at its own address and
  `buildRoleDatum (Token currencySymbol tokenName)` makes the datum the role-token pair.

Nothing in the pinned payout wiring touches a stake-rewards account, so the old "rewarding"
label was wrong and the new "second spending validator" label is right. `grep -n "rewarding"`
over the final `.abas` returns zero matches; the only occurrence in the companions is
LIMITATIONS.md:41's corrected negation ("not a rewarding-purpose boundary"). The coverage
ledger's controller_fix field (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, adabasic
row of CU-175) records the same fix, the post-fix artifact sha256 `43f3eeb1…` (matches disk),
and the post-fix diagnostic `…abas:140:1: [ABAS-E2101] T`.

### (2) Comment-only; policy preserved; no defect introduced or masked

The diff touches only apostrophe-comment lines in the `.abas` (both hunks are inside the `'`
provenance/banner block, lines 1-137) and prose in LIMITATIONS.md; the code block (`.abas:139-198`)
is byte-identical across the two commits. The lane's expressed policy — reject-all fail-closed
spending stand-in, one REJECT per deposit class plus CASE ELSE, no ACCEPT anywhere — is
unchanged, and the corrected comments now agree with it rather than contradicting it (the
mislabel was the contradiction). The corrected banner introduces no new claim I could not verify:
the three Withdraw line refs (:245, :328, :336), the valueSpent authorization, the
Run.hs withdrawFunds mechanism, and the "(ABA-20: no value access, no pair-datum schema)" gap
framing (the pair datum is the verified `(CurrencySymbol, TokenName)`) are all pinned-source
facts checked above. Nothing is masked: the role-payout legs remain recorded gaps, the mint
remains the one minting-purpose gap, and the net acceptance relation ("strictly stronger — it
accepts nothing") remains true of the final bytes.

### (3) Afresh six-class rescore — see below; all six PASS.

## Findings

None blocking, none quality, in all six classes. Non-blocking observations:

- **F-N1 (record-keeping, non-blocking).** VERIFICATION.md:30 records the adabasic diagnostic as
  `…abas:138:1: [ABAS-E2101] T` — the pre-fix line number (the controller fix added two banner
  lines, moving `TARGET` from :138 to :140). The coverage ledger's row records the post-fix
  `:140:1` form, and the ask itself quotes `:140:1` but attributes it to VERIFICATION.md. My own
  reproduction gives `:140:1: [ABAS-E2101] TARGET requires a dotted target name` — same
  path:code and gate state; the ask explicitly anticipates that a comment-only revision may
  shift a recorded diagnostic's line number ("record your own diagnostic and judge the state,
  not the stale line number"). Recorded here for honesty; no correction required.
- **F-N2 (citation slack, non-blocking; same as the r1 observation).** `.abas:21` cites the
  repayment Prepare as `:299-313`; the operation body ends at yaml :312 (:313 is blank). One
  blank line of citation slack; every fence/amount/party/timeout anchor I checked is exact.
- **F-N3 (provenance of a policy detail, non-blocking).** The "role token required in valueSpent"
  detail cannot be re-derived from Haskell source inside the pinned tree (the validator ships
  only as the compiled `marlowe-rolepayout.plutus` blob); I verified it from the pinned
  `marlowe/test/response-to-audit-report.md:2082-2089` excerpt and the CLI wiring
  (Run.hs:871, Export.hs:601-680) instead. The claim stands on the pin; noting the evidence
  path for the record.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. **Hashes.** `shasum -a 256`: artifact =
   `43f3eeb16fb71c2c5aa047bfc045dda84dc96a64fc67850312881f5de83db51b` (matches the ask and the
   coverage row); corpus source `coupon-bond-guaranteed.yaml` =
   `4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7` (matches the ask, the
   artifact header `:6`, SOURCE.md:9). Companions hashed for SHA256SUMS (SOURCE.md
   `95efc7ee…`, LIMITATIONS.md `349b64c7…`, VERIFICATION.md `bacc50a4…`).
2. **Controller-fix diff.** `git diff 7f29d5d56 a7cf7f6bd -- <unit dir>` (read-only) — the three
   prose hunks quoted above; no code-line changes. `git log --oneline -- <artifact>` shows the
   two commits; `git log -- VERIFICATION.md` shows it untouched since authoring (explains F-N1).
   Working tree clean for the unit dir at HEAD.
3. **Pinned payout-boundary sources read.** `Scripts.hs` (whole file, 17 lines);
   `Scripts/Types.hs` (whole file — also verifies `MarloweInput = [MarloweTxInput]` and
   `data MarloweTxInput = Input InputContent | MerkleizedTxInput InputContent BuiltinByteString`
   at :85-90 exactly as the artifact cites at `.abas:100-104`);
   `Run.hs:813-893` (withdrawFunds); `Export.hs` grep + targeted reads (:591-615, :620-680);
   `response-to-audit-report.md:2065-2089`; `file`+`od` on `marlowe-rolepayout.plutus`
   (PlutusScriptV2 JSON envelope — read only, never executed).
4. **Corpus source read in full** (344 lines). Every policy-bearing literal and every yaml line
   citation in the artifact audited: Principal 50000000 (:31-32), Interest 4000000 (:34-35),
   guarantee P+3·I=62000000 (:42-47), loan 50000000 (:55-64), coupons 4000000 (:78-87,
   :101-110), repayment P+I=54000000 (:124-136, :127-131); five fences with correct stage
   assignment (:176, :158, :156, :154, :152) and exact year spacing (verified numerically:
   each gap 31536000000 ms); stage-2 timeout refund P+3·I to guarantor (:159-175); the funding
   payout (:66-75), three pass-throughs (:89-98, :112-121, :138-150), close (:151); wallet
   creation :5-15, Mint :17-24, AutoRuns (:179, :214, :237, :268, :291, :314), Withdraws
   (:245, :328, :336), balance checks (:181-197, :216-343); empty-token Ada (:48-50); the two
   coupon stages' input content literally identical (:78-87 vs :101-110).
5. **V1-semantics anchors re-derived** (`marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`,
   grep -n + sed reads): `giveMoney ::` :576 (artifact cites :575-582 — doc line + function,
   accurate); `Close -> case refundOne` :594 with the Just branch :595-598 (cited :594-598);
   `Pay accId payee tok val cont ->` :599 through `Reduced warning payment newState cont` :616
   incl. `ReducePartialPay` :612 (cited :599-616); `When _ timeout cont ->` :620 with
   `endTime < timeout → NotReduced`, `timeout <= startTime → Reduced … cont` :627-628,
   `AmbiguousTimeIntervalReductionError` :630 (cited :620-630 — the artifact's strict-liveness
   reading "ValidityStart < fence" is exactly this necessary condition);
   `applyAction` IDeposit exact four-way match at :683-685 (cited :684-696, covering the match
   and the account credit); `applyCases ::` :720 through
   `applyCases _ _ _ [] = ApplyNoMatchError` :733 (cited :720-733);
   `ApplyNoMatchError -> ApplyAllNoMatchError` :793 (cited :793).
6. **InputContent algebra.** `Semantics/Types.hs:338-341` read:
   `data InputContent = IDeposit AccountId Party Token Integer | IChoice ChoiceId ChosenNum |
   INotify` — the artifact's `.abas:103-105` claim verified.
7. **Golden-reference claim.** `marlowe-test/reference/data/coupon-bond-guaranteed.contract`
   read: five nested `when` stages, principal `100000000`, coupon `5000000`, timeouts
   `300000/600000/900000/1200000/1500000`, stage-2 refund = principal + 3×coupon to the
   guarantor — the artifact's `.abas:28-31` claim verified.
8. **ValidityStart-literal claim.** `grep -rnE "REQUIRE Ctx.ValidityStart" examples/corpus-idiomatic/
   --include='*.abas' | grep -E "[<>=] [0-9]"` → zero hits (121 prose/identifier comparisons
   checked); no corpus artifact compares ValidityStart against an integer literal — the
   artifact's `.abas:96-99` ABA-16/FAM-2 open-decision grounding is true.
9. **Parse gate reproduced.**
   `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.abas`
   → exit `1`, first diagnostic
   `…CU-175-marlowe-example-guaranteed-coupon-bond.abas:140:1: [ABAS-E2101] TARGET requires a
   dotted target name`. Line 140 is `TARGET PlutusV3` — the normative locked spelling
   (`family_vesting_claim.abas:2`); the pre-lock route demanding a dotted name is the documented
   baseline rejection (style guide "Parse route"; ABA-03 DON'T names the dotted pre-lock
   spelling). Matches the ask's stated diagnostic exactly; see F-N1 for VERIFICATION.md's
   stale :138.
10. **Layout/mechanical.** awk over the final bytes: `tab-lines=0`, `trailing-ws-lines=0`;
    `file` = `ASCII text`; grep for non-apostrophe comment forms on code lines (`REM`, `*>`,
    `{`, `%`): none; line census 136 comment / 58 code lines, every code line one uppercase
    statement, four-space indent per level; no `USES`/`DIM`/`WITH`/`MATCH`/`TRANSACTION_*`/
    `FOR EACH`/`CONST`/`TYPE`/`_`-continuation anywhere in the code block.
11. **Fixture integrity.** `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` =
    `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style
    guide's recorded fixture hash; read in full as the normative spelling.
12. **Ledger read (read-only).** coverage.jsonl adabasic row for CU-175: review "ACCEPT (W6
    round 1)", state `accepted-pending-route`, reviewer `glm-5.3/w6-r1/…-adabasic`,
    artifact_sha256 matching disk, post-fix diagnostic `:140:1`, and the controller_fix note
    matching the ask's description.
13. **Sibling-precedent comparison.** Revised sibling CU-169 `.abas:8, :42-48` and its r1
    REVIEW F-1 corrections read — the corrected CU-175 wording matches the prescribed form
    (differences are the per-unit line refs and two function words).

## Class-by-class rescore (afresh)

**Class 1 — Fidelity (blocking): PASS.** Every policy-bearing literal, branch, operator, and
state transition of the embedded contract is traceable in the artifact's arms/rationale or
recorded in LIMITATIONS.md (check 4): constants, fences, stage assignment, party/account
structure, the merged coupon class (correct — the two stages' IDeposit content is identical,
disclosed in-artifact `.abas:110-115` and in LIMITATIONS), the value movements and timeout
continuations as recorded gaps with verified Semantics.hs anchors (check 5), the redeemer
wrapper gap (Scripts/Types.hs:85-90, check 3). No silent simplification: every inexpressible
leg has a LIMITATIONS entry; the net acceptance relation ("strictly stronger — it accepts
nothing") is stated in-artifact (`.abas:120-137`) and is true of the final bytes (no ACCEPT
statement exists). Purpose: the multi-boundary source (Marlowe input application — spending;
role-payout redemption — second spending validator; role-token mint — minting) is translated to
the expressible spending purpose with the other boundaries recorded as gaps, and after the
controller fix the recording is accurate (check (1) above). Judged per the W6 instruction
against the pinned Marlowe V1 semantics and the declared subject selection (ABA-23), not
against a direct-Plutus-port expectation.

**Class 2 — Surface legality (blocking): PASS.** Every form is sanctioned: `CONTRACT
Family…`/`TARGET PlutusV3`/`END CONTRACT` (fixture :1-2, :15 — undotted locked spelling);
`VALIDATOR <Name>` + indented `SPENDING CONTEXT Ctx` (fixture :5-6); `SELECT CASE REDEEMER` /
`CASE <PascalCase>` / `CASE ELSE` / `REJECT "…"` / `END SELECT` (LD-A4 supplemental form
quoted verbatim in style guide ABA-12; CU-017/CU-142 accepted precedent); explicit termination
on every path by REJECT (ABA-05, ABA-22 rung b); apostrophe comments only (ABA-02/ABA-18,
check 10). No USES/DIM — optional per ABA-01's `USES`*, CU-142 precedent, with the no-schema
justification documented (`.abas:59-69`). No invented syntax, no pre-lock forms, no
cross-language leakage (check 10). The route's rejection at :140:1 is the A6 baseline rejection
of the sanctioned locked `TARGET PlutusV3` spelling — evidence, not a defect.

**Class 3 — Idiomaticity (quality): PASS.** Naming per ABA-17 (`FamilyMarloweGuaranteedCouponBond`,
`GuaranteedCouponBond`, `Ctx`, PascalCase labels `Guarantee/Fund/Coupon/Repay`); layout per
ABA-18; per-leg quoted REJECT messages (ABA-06, CU-017 ladder); header in the campaign-wide
lowercase-key convention matching accepted precedent; banner rationale in the fixture's
comment style; the corrected wording keeps the artifact byte-consistent with the revised
sibling family (check 13).

**Class 4 — Honesty (blocking): PASS.** Every testable SOURCE.md/LIMITATIONS.md claim audited:
hashes (check 1), provenance fields (class 5), Semantics/Types anchors (checks 3, 5, 6),
golden-reference citation (check 7), ValidityStart-literal claim (check 8), layout claims
(check 10), fail-closed posture and net relation (class 1), parse-gate record (check 9). The
controller fix is itself honestly disclosed in LIMITATIONS.md:41 with its provenance and the
r1 miss. No overstated fidelity, no missing limitation, no fabricated verification data; the
artifact under-claims throughout.

**Class 5 — License/provenance (blocking): PASS.** Header `.abas:1-12` carries unit-id,
corpus-row CC-0175, source-repo, pin `99f432d8ef9dbd1b52b7fa089254de15913b490f`, source-path,
source-sha256 (verified equal to the pinned file's actual digest), license Apache-2.0
(permissive; A8 clean), base-commit `2c2700dcc4b9612dab5bc1fb2b9c91c36f`, date 2026-09-30, lane
`w6-cu-0175-adabasic` (matching the coverage ledger's lane field), reviewer `queued` — correct
per ABA-24(1) for an artifact whose acceptance is being confirmed in this round; the ledger
records the review (check 12). SOURCE.md carries the same fields. Post-fix, the purpose header
token is accurate (the mislabel that would have failed this class in r1 is gone).

**Class 6 — Parse evidence (blocking): PASS.** VERIFICATION.md records the adabasic command,
exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line; I
reproduced the run myself (check 9) with identical path:code and outcome, and identical
line:column (:140:1) against the ask's stated diagnostic. The on-disk VERIFICATION.md's :138
is the pre-fix line number (F-N1) — the same gate state recorded before and after the
comment-only fix, in VERIFICATION.md and the ledger respectively; per the ask's own note this
is expected and not judged as a defect.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is sanctioned by the
locked fixture, the Phase 8 authority (LD-A3/LD-A4 spellings as quoted in the style guide whose
fixture hash I verified), and the style guide — enumerated in class 2; (b) the parse failure is
reproduced by me and logged. The artifact is `accepted-pending-route`; verdict ACCEPT per the
ask's verdict law — FINAL at this round.

## What I did NOT check

- The lane's claim of which commands it ran in its own authoring session (LIMITATIONS "Checks
  run this ask") — I verified the artifacts of those claims, not the lane's execution history.
- SOURCE.md's "(5/5 provenance_ok)" census and the per-lane "Provenance verified by lane: yes"
  entries for the four sibling languages, and the cabol/pascard/karda/cardalog sections of
  LIMITATIONS.md/VERIFICATION.md — each is reviewed by its own reviewer; only the shared
  provenance facts were hash-verified here.
- The Phase 8 HTML authority file was not re-read directly; LD-A3/LD-A4/FAM-2 were taken as
  quoted verbatim in the style guide (`sections/adabasic.md`), whose fixture-hash integrity I
  did verify (check 11).
- No dune/make builds were run (per the ask); the parse used the prebuilt
  `_build/install/default/bin/adabasic` directly, which existed and executed.
- The role-payout validator's compiled blob was never executed or decoded (corpus is read-only
  and never executed); its policy was verified textually from the pinned audit record and CLI
  wiring (F-N3).
- FC00-FC07 examples other than via the style guide's verbatim quotations; prior-wave precedent
  was consulted through the same guide and the W6 sibling CU-169 read (check 13).
