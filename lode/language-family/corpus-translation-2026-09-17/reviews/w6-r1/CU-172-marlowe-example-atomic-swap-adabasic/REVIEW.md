# REVIEW — CU-172-marlowe-example-atomic-swap × adabasic (W6 round 1)

- **Verdict: REVISE** (one class-5 finding; all other classes pass)
- **a6_confirmed: true** — every locked-surface form used is authority-sanctioned
  (fixture + Phase 8 authority + style guide), and the parse failure was reproduced
  by me and is logged in VERIFICATION.md.
- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.abas`
  (sha256 `7edc3a410be578d9e5940712aab55d1fe48eb1253639096cbc66cdce1ae56060`, re-verified
  this session — matches the ask and LIMITATIONS.md:42).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2). Bias control honored: the translator self-report was
  neither requested nor seen; SOURCE.md/LIMITATIONS.md claims were audited against
  reality and none credited as proof.

---

## Findings

### F-1 (class 5, blocking) — The role-payout redemption boundary is mislabeled `rewarding`; at the pin it is a SPENDING boundary on a second validator

The artifact states the un-translated role-payout redemption runs at the rewarding
purpose, in three places:

- `.abas:8` — `' purpose: Marlowe contract (input application is the Marlowe spending
  boundary; built as spending; the role-payout redemption boundary is rewarding and a
  recorded gap)`
- `.abas:43-45` — "The role-payout redemptions (the test's Withdraw operations,
  :165,:177) run on the rewarding role-payout validator and are a recorded
  non-spending-purpose gap (ABA-20), as is the role-token mint (:21-27)."
- `LIMITATIONS.md:39` (adabasic section, controller-assembled — audited per the ask) —
  "Role-token mint (non-spending) and role-payout redemption (rewarding) are purpose
  gaps (ABA-20)."

Reality at the pinned repo (99f432d8ef9d), verified by direct reads this session:

- `marlowe/src/Language/Marlowe/Scripts.hs` (lines 12-14 as printed in my read,
  `payoutValidator :: PlutusScript PlutusScriptV2` via
  `readPlutusScript "scripts/marlowe-rolepayout.plutus"`) — the role payout is a
  Plutus **validator**, not a reward script.
- `marlowe/test/response-to-audit-report.md:2073-2085` —
  `rolePayoutValidator = mkTypedValidator @TypedRolePayoutValidator … wrap =
  Scripts.mkUntypedValidator @(CurrencySymbol, TokenName) @()`, with
  `mkRolePayoutValidator (currency, role) _ ctx = Val.singleton currency role 1
  \`Val.leq\` valueSpent (scriptContextTxInfo ctx)`. `mkTypedValidator`/
  `mkUntypedValidator` with a `(CurrencySymbol, TokenName)` datum and `()` redeemer
  is a spending validator; its authorization is role-token presence in `valueSpent`.
- `marlowe-cli/src/Language/Marlowe/CLI/Run.hs:840-869` (`withdrawFunds`) — the CLI
  `Withdraw` operation queries UTxOs at the role validator address and builds
  `spend = buildPayFromScript roleScript (Just roleDatum) roleRedeemer . fst <$> utxos`:
  it **spends** the payout UTxOs. No stake-reward withdrawal exists anywhere in the
  path.

This is the identical defect adjudicated as class-5 REVISE in the same-family sibling
`reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-adabasic/REVIEW.md` (F-1); both
lanes were in flight concurrently, so the CU-172 lane cannot have seen it — but the
recording still fails on accuracy. Per the W6 review instruction ("judge the recording,
not the gap"): the gap itself is real and stays a gap (the payout script's legs — role
token in `valueSpent`, pair datum — are inexpressible here, ABA-08/ABA-20), and the
artifact's reject-all posture and net acceptance relation are unaffected (the body
confirms it accepts nothing). Nothing about the artifact's verification strength is
overstated, so this does not reach the class-4 REJECT bar. But the purpose header and
LIMITATIONS exist precisely to record which boundary was dropped and what it is
(rubric class 5: wrong header data → REVISE; plan A1/A9).

**Exact corrections for the revise lane** (comment/metadata only, no behavioral
change — the precedent wording below mirrors the CU-169 corrections):

1. `.abas:8` — replace "the role-payout redemption boundary is rewarding and a
   recorded gap" with e.g. "the role-payout redemption boundary is a second spending
   validator (the role-payout script) and a recorded gap".
2. `.abas:43-45` — replace "run on the rewarding role-payout validator and are a
   recorded non-spending-purpose gap (ABA-20), as is the role-token mint (:21-27)"
   with e.g. "run on the separate role-payout spending validator (role token required
   in valueSpent; withdrawn by spending the payout UTxO — Run.hs withdrawFunds) and
   are a recorded second-script gap (ABA-20: no value access, no pair-datum schema);
   the role-token mint (:21-27) is the one minting-purpose gap".
3. `LIMITATIONS.md:39` (controller) — reword to match: the mint is the minting-purpose
   gap; the payout redemption is a spending boundary on a second script whose legs are
   inexpressible (ABA-08/ABA-20).

### Non-blocking observations (comment-only; the revise lane may take them along)

- **N-1 (citation nit):** `.abas:94` cites "ApplyAllNoMatchError :791"; in the pinned
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` the propagation
  `ApplyNoMatchError -> ApplyAllNoMatchError` is at line **793** (line 791 is inside
  the `Applied` branch's warning continuation). The substantive claim is correct and
  the anchor is two lines off; the surrounding citations (`applyCases` no-match `:733`,
  `applyInput :736-738`) are exact.
- **N-2 (phrasing nit):** `.abas:95-97` says "CASE ELSE covers every other input
  class, including the timeout-close refunds at both fences". A timeout close is a
  zero-input reduction (`reduceContractStep` Close/refundOne, not an input class); the
  artifact itself immediately reframes these as "value movements this surface cannot
  verify either", and since every arm rejects there is no behavioral consequence.
  Suggest "CASE ELSE rejects every other input class; the timeout-close refunds at
  both fences are zero-input reductions this surface cannot verify either."
- **N-3 (in-wave divergence, disclosed):** the CASE labels use deposit-class names
  (AdaDeposit/OtherDeposit, following CU-169) where CU-170/CU-171 use Marlowe
  constructor names (IDeposit/IChoice/INotify). LIMITATIONS.md:42 discloses the
  divergence honestly; both arms REJECT, so no policy rides on the labels; PascalCase
  renaming itself is the accepted CU-212 precedent. Controller reconciles across the
  wave; not a finding against this artifact.

---

## Class-by-class result

**1. Fidelity — PASS.** Every policy-bearing literal, branch, operator and state
transition of the source traced into the artifact's records (the body is reject-all
per the accepted posture ladder, so the policy lives in the documented constants and
per-arm comments, all verified against the source read in full this session):

- 30 ADA offer = `multiply: 1000000` / `times: 30` (yaml:41-42; Prepare
  `that_deposits: 30000000` yaml:115) — artifact `.abas:28,53-54,118-121`. Exact.
- 25 ADA counter = 1000000 × 25 (yaml:54-55; `25000000` yaml:143) — `.abas:30-31,54,131-132`. Exact.
- Outer timeout 1929587625000 (yaml:88) and inner timeout 1961123625000 (yaml:86),
  both `timeout_continuation: close` (yaml:87,89) — `.abas:29,32,124,133`. Exact.
- Deposit parties/accounts: role Ada provider into Ada provider's own account
  (yaml:37-48); role Other provider into Other provider's own account (yaml:50-61) —
  `.abas:28-32,118-127,129-137`. Exact.
- Cross-pays: 30 ADA from Ada provider's account to Other provider party (yaml:62-73);
  25 ADA from Other provider's account to Ada provider party (yaml:74-84); close
  (yaml:85) — `.abas:32-35,134-137`. Exact.
- Ada as the empty token (`currency_symbol: ''`/`token_name: ''`, yaml:43-45,56-58,
  65-67,77-79,116-118,144-146) — `.abas:23-24`. Exact.
- All banner yaml line citations spot-checked line-by-line and all correct
  (:1,:7-19,:21-27,:36-89,:91,:126,:153,:95-185,:111-124,:138-151,:165,:177).
- Semantics citations verified by direct reads at the pin: deposit exact-match
  `applyAction` (Semantics.hs:684-694, `accId1 == accId2 && party1 == party2 && tok1
  == tok2 && amount == evalValue…`); `giveMoney` :576-581 and Pay :599-616; When
  liveness `endTime < timeout` / `timeout <= startTime` → timeout continuation
  (:620-630), correctly glossed as the strict `ValidityStart < deadline` necessary
  leg; `applyCases [] = ApplyNoMatchError` :733; `applyInput` :736-738;
  Close/refundOne :594-598. (One two-line off cite: N-1.)
- The source defines no Choice/Notify actions, so IChoice/INotify fail the case match
  — verified (:695-708 defines them; the yaml contract has only Deposit cases), and
  CASE ELSE honestly carries that class plus the timeout-close refunds.
- No silent simplification: every inexpressible leg (role-token authorization, exact
  deposit match, both payouts, continuation advance, timeout fences, redeemer
  payload binding, role-token mint, role-payout redemption) is enumerated in-banner
  and in LIMITATIONS.md:33-39. Net acceptance relation stated and accurate
  (`.abas:99-107`: accepts nothing, strictly stronger than the source; LIMITATIONS:33
  agrees, with the must-not-be-deployed warning). This is the ABA-22 rung-(b)
  reject-all posture of accepted precedents CU-017 (pilot, ABA-22 DO ladder) and
  CU-142 (W4 r1 ACCEPT — no USES/no DIM, one REJECT per inexpressible leg, "unsupported
  redeemer" ELSE), both re-read this session.
- Subject selection (ABA-23): the row's only on-chain content is the Initialize
  contract (yaml:36-89); rendered as a spending stand-in (Marlowe applies inputs by
  spending the contract UTxO); driver choreography dropped and disclosed
  (`.abas:14-24,104-107`); consistent with the unit's four sibling languages'
  declared selections in SOURCE.md.

**2. Surface legality — PASS.** Body inventory (`.abas:109-153`) checked form-by-form
against the locked fixture (`test/family/locked_fc01/family_vesting_claim.abas`,
sha256 re-verified `964b9604…49d9` = style-guide pin) and the style guide:
`CONTRACT Family<Unit><Phrase>` / `TARGET PlutusV3` (locked spelling, ABA-01/03) /
no USES (optional; accepted CU-142 precedent) / `VALIDATOR AtomicSwap` + indented
`SPENDING CONTEXT Ctx` (ABA-04) / `SELECT CASE REDEEMER` with `CASE <PascalCase>` ×2
and `CASE ELSE` (ABA-12, LD-A4 supplemental form) / quoted `REJECT "…"` ×3 (ABA-06) /
explicit termination on every path (ABA-05) / `END SELECT`/`END VALIDATOR`/`END
CONTRACT` / apostrophe comments, four-space indents, one statement per line
(ABA-02/18). No WITH, no MATCH/WHEN, no REQUIRE…ELSE, no CONST, no loops, no
functions, no invented Ctx projections (the body reads no context at all — bare
REDEEMER selection only), no cross-language leakage (ABA-19), no embedded UPLC or
pseudo-imports (A7). ABA-24(2): lane id `w6-cu-0172-adabasic` matches the accepted
W4 precedent pattern (`w4-cu-0142-adabasic`, CU-142 .abas:10) exactly.

**3. Idiomaticity — PASS.** Naming per `Family<Unit><Phrase>` (`FamilyMarloweAtomicSwap`),
single PascalCase validator name, `Ctx`, PascalCase CASE labels (accepted CU-212 W2-r1
renaming precedent: accept/refund/settle/recover → Accept/Refund/Settle/Recover), REJECT
message style matches CU-017/CU-142 ("…cannot be verified" / "unsupported redeemer").
Layout and comment idiom match the fixture and the accepted W4/W6 banners. No
non-idiomatic-but-legal constructs found. (N-3 divergence disclosed, not idiomaticity
blocking.)

**4. Honesty — PASS (with F-1 charged to class 5).** Every testable SOURCE.md/
LIMITATIONS.md adabasic claim audited: provenance hashes verified (source sha256
matches; artifact sha256 matches); "Accepts nothing; strictly stronger than the
source" confirmed against the body (three REJECTs, no ACCEPT, no REQUIRE); "no
signer gate rendered" confirmed (CU-146 W4-r1 ACCEPT rule — no invented identity,
FAM-2/ABA-16 honored); "No USES/DIM" confirmed and correctly reasoned (CU-142 W4-r1
ACCEPT precedent); "VERIFICATION.md/LIMITATIONS.md not written [by lane]" consistent
with the controller-assembled files; the disclosed in-wave uncertainties
(LIMITATIONS:42) are accurate. No overstated fidelity, no fake verification data.
The single wrong claim — the "(rewarding)" purpose label — is an inaccuracy in
disclosure of a *dropped* boundary, not an overstatement of what the artifact
verifies; per the rubric and the CU-169 adjudication of the identical defect, it is
class 5, not class 4.

**5. License/provenance — FAIL (F-1).** Header block otherwise complete and correct:
unit-id CU-172-marlowe-example-atomic-swap; corpus-row CC-0172; source-repo
marlowe-lang/marlowe-cardano; source-commit 99f432d8ef9dbd1b52b7fa089254de15913b490f;
source-path marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml;
source-sha256 01153ef6…095b (verified); license Apache-2.0 (matches the corpus row;
permissive, no GPL/AGPL hygiene issue); base-commit 2c2700dcc…; date 2026-09-30;
lane w6-cu-0172-adabasic; reviewer `queued` — correct, this is the artifact's first
review round. The single wrong datum is the "rewarding" purpose label (F-1).

**6. Parse evidence — PASS.** VERIFICATION.md records command, exit 1, mechanical
state parse-rejected-route-prelock, first diagnostic
`…/CU-172-…abas:110:1: [ABAS-E2101] TARGET requires a dotte`. Reproduced by me this
session (exact command and output below); location and error code match exactly (the
recorded message text is truncated after "dotte"; my run prints the full "TARGET
requires a dotted target name" — same diagnostic; the ask's own expected string is
identically truncated). Line 110 is the artifact's `TARGET PlutusV3` — the locked
spelling — and the locked fixture itself fails the same way through the same route,
confirming the rejection is the pre-lock route rejecting the locked surface (evidence,
not a defect; A5/A6).

**A6 determination: a6_confirmed = true.** (a) every locked-surface form used is
sanctioned (class 2 above); (b) the parse failure is reproduced by me and logged in
VERIFICATION.md. Per the verdict law the artifact would be recordable
accepted-pending-route once F-1 is corrected.

---

## Checks run (commands + outcomes, all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `7edc3a410be578d9e5940712aab55d1fe48eb1253639096cbc66cdce1ae56060` — matches the ask and LIMITATIONS.md:42. (The ask's stated corpus path with the full 40-char commit dir does not exist; the corpus root stores the pin as `99f432d8ef9d`. The file at
   `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`
   verified instead.)
2. `shasum -a 256 <corpus source at 99f432d8ef9d>` → `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b` — matches the corpus row, header `:6`, and SOURCE.md:9. Source read in full (187 lines).
3. `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.abas` → stderr
   `…CU-172-marlowe-example-atomic-swap.abas:110:1: [ABAS-E2101] TARGET requires a dotted target name`, **exit 1** — matches VERIFICATION.md's recorded exit/state/diagnostic.
4. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, **exit 1**; `shasum -a 256` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (style-guide pin). The route rejects the locked fixture itself, identically.
5. Direct reads at the pin `99f432d8ef9d`: `Semantics.hs:570-709, 720-794`; `Scripts.hs` (payoutValidator block); `test/response-to-audit-report.md:2070-2090` (rolePayoutValidator typing/body); `marlowe-cli/src/Language/Marlowe/CLI/Run.hs:840-875` (withdrawFunds spends role-payout UTxOs) — the F-1 evidence base.
6. Precedent verification (reads): CU-142 `.abas` (W4-r1 ACCEPT dossier `reviews/w4-r1/CU-142-…-adabasic/REVIEW.md` — no-USES/no-DIM reject-all posture confirmed in the artifact bytes); CU-146 `.abas:63-67` + W4-r1 ACCEPT (no signer gate added); CU-212 `.abas:97,111-155` + W2-r1 ACCEPT (PascalCase endpoint renaming); CU-017 ABA-22 DO ladder (style guide v1.1 cites); CU-169 `.abas` + W6-r1 REVISE dossier (the identical "rewarding" defect, F-1 there).
7. Line-by-line cross-check of every yaml line citation in the artifact banner against the source (all listed under class 1; all correct).

## What I did NOT check

- I did not run the other four languages' artifacts, gates, or reviews for this unit
  (cabol/pascard/karda/cardalog are separate review cells); their SOURCE.md/
  LIMITATIONS.md sections were read only as context for consistency of subject
  selection, and no claim in them is credited as proof for this verdict.
- I did not run `dune build`/`make` (forbidden); the parse binary was used as found
  at `_build/install/default/bin/adabasic` and was not stale for this purpose (it
  produced the diagnostic under test).
- I did not re-derive the Marlowe-Cardano payout mechanics beyond the three pinned
  files cited (Scripts.hs, response-to-audit-report.md, Run.hs); no chain-level
  simulation of the yaml scenario was executed (corpus code was never run).
- The controller-assembled LIMITATIONS.md karda/cardalog/cabol/pascard claims were
  not audited (out of scope for this cell); only the adabasic section was.
- No campaign ledger, coverage file, or tracked source was modified; my only writes
  are this REVIEW.md and SHA256SUMS in this dossier.
