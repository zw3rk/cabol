# REVIEW — CU-172-marlowe-example-atomic-swap × adabasic (W6 round 2, FINAL)

- **Verdict: ACCEPT** (recorded accepted-pending-route; a6_confirmed = true). Zero
  findings in all six rubric classes. Final at this round per L-5.
- **a6_confirmed: true** — (a) every locked-surface form used is authority-sanctioned
  (locked fixture + Phase 8 authority + style guide, checked form-by-form below);
  (b) the parse failure was reproduced by me this session and is logged in
  VERIFICATION.md.
- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 2 (campaign plan
  T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.abas`
  (sha256 `495d7b90b9e76a7721fa95b4a5d058d1e197bbbef02bd94d4fb15c7bd9cee6c2`,
  re-verified this session — matches the ask and LIMITATIONS.md:43).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2; A6 §5). Bias control honored: translator/reviser/
  controller notes were not credited as proof; SOURCE.md and LIMITATIONS.md were
  audited claim-by-claim against reality.

---

## Round-1 corrections — verification on current bytes

Round-1 verdict was REVISE with one blocking finding (F-1, class 5: the role-payout
redemption boundary mislabeled `rewarding`) and three exact corrections, plus three
non-blocking observations. Verification, each against the current bytes and the
`git diff 7f29d5d56 a7cf7f6bd` of the revise commit (a7cf7f6bd "campaign(w6): revise
r1 applied (13/13 lanes)"):

1. **F-1 correction 1 (purpose header) — applied-exactly.** `.abas:8` now reads
   "the role-payout redemption boundary is a second spending validator (the
   role-payout script) and a recorded gap" — the round-1 suggested wording verbatim
   (diff `-`/`+` at the header hunk confirms the old "is rewarding and a recorded
   gap" text is gone).
2. **F-1 correction 2 (Withdraw paragraph) — applied-exactly.** `.abas:43-48` now
   reads "run on the separate role-payout spending validator (role token required
   in valueSpent; withdrawn by spending the payout UTxO -- Run.hs withdrawFunds)
   and are a recorded second-script gap (ABA-20: no value access, no pair-datum
   schema); the role-token mint (:21-27) is the one minting-purpose gap" — the
   suggested wording verbatim, with the suggestion's em-dash rendered as the file's
   established ASCII `--` comment convention (a charset adaptation, not a content
   deviation).
3. **F-1 correction 3 (LIMITATIONS.md adabasic section) — applied-exactly.**
   `LIMITATIONS.md:40` now reads "Role-token mint is the one minting-purpose gap;
   the role-payout redemption is a spending boundary on a second script (the
   role-payout validator: role token required in valueSpent, (CurrencySymbol,
   TokenName) pair datum, payout UTxO spent per Run.hs withdrawFunds) whose legs
   are inexpressible here (ABA-08/ABA-20)" — the directed rewording, with added
   detail every piece of which I verified at the pin this session (see class-5
   evidence below).
4. **Non-blocking N-1 (stale citation :791 → :793) — applied-exactly**, at both
   sites (`.abas:96` banner and `.abas:148` CASE ELSE arm). Verified correct by
   direct read: the propagation `ApplyNoMatchError -> ApplyAllNoMatchError` is at
   `Semantics.hs:793` at the pin (`:791` sits inside the `Applied` branch's
   warning continuation).
5. **Non-blocking N-2 (CASE ELSE phrasing) — applied-exactly.** `.abas:96-99` now
   reads "CASE ELSE rejects every other input class; the timeout-close refunds at
   both fences (Semantics.hs:594-598 refundOne on Close) are zero-input reductions
   this surface cannot verify either" — the suggested wording with the citation
   added.
6. **N-3 (CASE-label scheme divergence)** required no change; still honestly
   disclosed at `LIMITATIONS.md:43`.

The revision is **comment-only**: the git diff shows the three banner/header hunks
and the two `:791→:793` fixes and nothing else — no `CONTRACT`/`TARGET`/
`VALIDATOR`/`SELECT`/`REJECT` line was touched, so no new surface form and no
behavioral change was introduced. The `TARGET` line moved 110→112 (banner grew by
two lines), which is exactly the comment-only diagnostic shift the review
instruction pre-adjudicates as expected.

---

## Class-by-class result (scored afresh)

**1. Fidelity — PASS.** Every policy-bearing literal, branch, operator and state
transition of the source traced into the artifact's records, all verified this
session against the yaml read in full (187 lines) and the pinned V1 semantics read
directly:

- 30 ADA offer = `multiply: 1000000` × `times: 30` (yaml:41-42; Prepare
  `that_deposits: 30000000` yaml:115) — artifact `.abas:27,55-56,118-122`. Exact.
- 25 ADA counter = 1000000 × 25 (yaml:54-55; `25000000` yaml:142) —
  `.abas:30,56,132-133`. Exact.
- Outer timeout 1929587625000 (yaml:88) and inner timeout 1961123625000 (yaml:86),
  both `timeout_continuation: close` (yaml:87,89) — `.abas:29,32,56,79-80,126,134`.
  Exact.
- Deposit parties/accounts: role Ada provider into its own account (yaml:37-48);
  role Other provider into its own account (yaml:50-61) —
  `.abas:27-28,31-32,118-127,131-137`. Exact.
- Cross-pays: 30 ADA from Ada provider's account to Other provider party
  (yaml:62-73); 25 ADA from Other provider's account to Ada provider party
  (yaml:74-84); close (yaml:85) — `.abas:33-35,135-139`. Exact.
- Ada as the empty token (`''`/`''`, yaml:43-45,56-58,65-67,77-79,116-118,144-146)
  — `.abas:23-24`. Exact.
- Every banner yaml line citation cross-checked line-by-line, all correct
  (:1,:7-19,:21-27,:36-89,:40-42,:43-45,:50-61,:53-55,:56-58,:62-73,:65-67,:74-84,
  :77-79,:85,:86,:87,:88,:89,:91,:95-185,:111-124,:115,:126,:138-151,:153,:165,:177).
- Semantics citations verified by direct reads at the pin (Semantics.hs sha256
  `8c89b496…7f2889`): deposit exact-match `applyAction` :684-694 (`accId1 == accId2
  && party1 == party2 && tok1 == tok2 && amount == evalValue…`); `giveMoney`
  :576-581 and Pay :599-616; When liveness :620-630 (`endTime < timeout` NotReduced
  / `timeout <= startTime` → continuation), correctly glossed as the strict
  `ValidityStart < deadline` necessary leg; `applyCases _ _ _ [] =
  ApplyNoMatchError` :733; `applyInput` :736-738; propagation `:793`; Close/
  `refundOne` :594-598; IChoice/INotify arms :695-708 (the contract defines no
  Choice/Notify actions, so those input classes fail the source's own case match —
  CASE ELSE honestly carries them plus the zero-input timeout-close refunds).
- No silent simplification: every inexpressible leg (role-token authorization,
  exact deposit match, both payouts, continuation advance, timeout fences,
  redeemer payload binding, role-token mint, role-payout redemption) is enumerated
  in-banner and in LIMITATIONS.md:34-40. Net acceptance relation stated and
  accurate (`.abas:101-109`: accepts nothing, strictly stronger than the source;
  LIMITATIONS.md:34 agrees, with the must-not-be-deployed warning) — the ABA-22
  rung-(b) reject-all posture of accepted precedents CU-017 and CU-142 (W4-r1
  ACCEPT; artifact re-read this session: no USES/no DIM, one quoted REJECT per
  inexpressible leg, "unsupported redeemer" ELSE — same posture and message style).
- Multi-boundary recording (the round-1 defect) now accurate: mint (:21-27) is the
  one minting-purpose gap; the Withdraw redemptions (:165,:177) are a second
  spending script. Both verified at the pin (evidence under class 5).
- Subject selection (ABA-23): the row's only on-chain content is the Initialize
  contract (yaml:36-89), rendered as a spending stand-in; driver choreography
  dropped and disclosed (`.abas:39-48,104-109`); consistent with SOURCE.md:32.

**2. Surface legality — PASS.** Body inventory (`.abas:111-155`) checked
form-by-form against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified
`964b9604…49d9` = style-guide pin) and the style guide:
`CONTRACT Family<Unit><Phrase>` (`FamilyMarloweAtomicSwap`, ABA-01/17) /
`TARGET PlutusV3` (ABA-03 locked spelling) / no USES (optional; accepted CU-142
precedent, no datum read so no schema needed) / `VALIDATOR AtomicSwap` + indented
`SPENDING CONTEXT Ctx` (ABA-04) / `SELECT CASE REDEEMER` with PascalCase `CASE
AdaDeposit`/`CASE OtherDeposit` and `CASE ELSE` (ABA-12, LD-A4 supplemental form)
/ quoted `REJECT "…"` ×3 (ABA-06) / explicit termination on every path (ABA-05:
every arm REJECTs) / `END SELECT`/`END VALIDATOR`/`END CONTRACT` / apostrophe
comments, one statement per line, four-space indent per level (ABA-02/18). No
WITH, no MATCH/WHEN, no REQUIRE…ELSE, no CONST, no loops, no functions, no
invented Ctx projections (the body reads no context at all — bare REDEEMER
selection only), no cross-language leakage (ABA-19), no embedded UPLC or
pseudo-imports (A7). Lane id `w6-cu-0172-adabasic` matches the ABA-24(2) unit-based
pattern (`w4-cu-0142-adabasic` confirmed in CU-142's header this session).

**3. Idiomaticity — PASS.** Naming per `Family<Unit><Phrase>`, single PascalCase
validator name, `Ctx`, PascalCase CASE labels (CU-212 renaming precedent), REJECT
message style matches CU-017/CU-142 ("…cannot be verified" / "unsupported
redeemer"). Layout and banner idiom match the fixture and the accepted W4/W6
conventions. No non-idiomatic-but-legal construct found. The CASE-label scheme
(deposit-class names per CU-169, where accepted same-round siblings CU-170/CU-171
use Marlowe constructor names) is disclosed at LIMITATIONS.md:43; both schemes are
precedented in-wave, every arm REJECTs so no policy rides on the labels, and the
controller reconciles across the wave — recorded as a non-blocking observation,
not a finding.

**4. Honesty — PASS.** Every testable SOURCE.md/LIMITATIONS.md adabasic claim
audited against reality: provenance hashes verified by me (source `01153ef6…`,
artifact `495d7b90…`); "Accepts nothing; strictly stronger than the source"
confirmed against the body (three REJECTs, no ACCEPT, no REQUIRE); "no signer gate
rendered" confirmed and correctly reasoned (CU-146 rule; FAM-2/ABA-16 — no
invented identity); "No USES/DIM" confirmed (CU-142 precedent); "timeout fences
documented, not rendered as dead REQUIREs" confirmed; redeemer-payload gap
confirmed (LD-A4 sanctions bare REDEEMER selection only); "VERIFICATION.md/
LIMITATIONS.md not written [by lane]" consistent with the controller-assembled
files; LIMITATIONS.md:43's hash note (495d7b90… now, 7edc3a41… at round 1, updated
by the revise lane) is accurate — I verified both hashes against the round-1
dossier record and the current bytes. No overstated fidelity, no missing
limitation, no fake verification data. The round-1 wrong claim ("rewarding") is
corrected to an accurate record, verified at the pin.

**5. License/provenance — PASS.** Header block complete and correct (`.abas:1-12`):
unit-id CU-172-marlowe-example-atomic-swap; corpus-row CC-0172; source-repo
marlowe-lang/marlowe-cardano; source-commit
99f432d8ef9dbd1b52b7fa089254de15913b490f; source-path
marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml; source-sha256
01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b (verified by me
this session); license Apache-2.0 (matches the corpus row; permissive — no
GPL/AGPL hygiene issue, A8); base-commit 2c2700dcc…; date 2026-09-30; lane
w6-cu-0172-adabasic; reviewer `queued` — correct for an unaccepted artifact at
round 2 (the ask: queued-plus-prose on unaccepted artifacts is correct for this
round). SOURCE.md:29-33 carries the same row/pin/path/hash/license/date and an
accurate purpose summary. The corrected purpose datum is now accurate at the pin,
verified by direct reads: `marlowe/src/Language/Marlowe/Scripts.hs:12-13`
(`payoutValidator :: PlutusScript PlutusScriptV2` — a validator, not a reward
script); `marlowe/test/response-to-audit-report.md:2074-2085`
(`rolePayoutValidator = mkTypedValidator @TypedRolePayoutValidator`, datum
`(CurrencySymbol, TokenName)`, redeemer `()`, body `Val.singleton currency role 1
\`Val.leq\` valueSpent (scriptContextTxInfo ctx)` — the "role token required in
valueSpent" and "pair-datum schema" wording is exact);
`marlowe-cli/src/Language/Marlowe/CLI/Run.hs:814,845-871` (`withdrawFunds` builds
`spend = buildPayFromScript roleScript (Just roleDatum) roleRedeemer . fst <$>
utxos` — the payout UTxO is spent, no stake-reward withdrawal in the path).

**6. Parse evidence — PASS.** VERIFICATION.md:23-28 records the adabasic gate:
command (`dune exec adabasic -- parse <artifact>` via the snapshot binary), exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic
`…CU-172-…abas:110:1: [ABAS-E2101] TARGET requires a dotte`. Reproduced by me this
session from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/adabasic parse <artifact>` → stderr
`…CU-172-marlowe-example-atomic-swap.abas:112:1: [ABAS-E2101] TARGET requires a
dotted target name`, **exit 1**. Same error code, same site (the `TARGET
PlutusV3` line — the locked spelling), line 110→112 solely from the comment-only
revision growing the banner; the review instruction pre-adjudicates that shift as
expected ("record your own diagnostic and judge the state, not the stale line
number"), and my diagnostic matches the ask's own stated expected diagnostic
(`:112:1`) exactly. The locked fixture itself fails the same way through the same
route (`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101]
TARGET requires a dotted target name`, exit 1) — the rejection is the pre-lock
route rejecting the locked surface: evidence, not a defect (A5/A6).

**A6 determination: a6_confirmed = true.** (a) every locked-surface form used is
sanctioned (class 2); (b) the parse failure is reproduced by me and logged in
VERIFICATION.md. Per the verdict law the artifact is recordable
accepted-pending-route.

---

## Non-blocking observations (not rubric findings; no action required for ACCEPT)

- VERIFICATION.md's recorded diagnostic line (`:110:1`) is stale relative to the
  revised bytes (now `:112:1`) — expected per the comment-only revision, judged on
  the state per the round-2 instruction; a controller refresh of that one line at
  acceptance would be tidy but is not required.
- CASE-label scheme divergence vs CU-170/CU-171 (deposit-class vs constructor
  names) remains disclosed at LIMITATIONS.md:43; controller reconciles across the
  wave (round-1 N-3, unchanged by the revision).

---

## Checks run (commands + outcomes, all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.abas`
   → `495d7b90b9e76a7721fa95b4a5d058d1e197bbbef02bd94d4fb15c7bd9cee6c2` — matches
   the ask and LIMITATIONS.md:43.
2. `shasum -a 256 …/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`
   → `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b` — matches
   the corpus row, artifact header `:6`, SOURCE.md:9. (The ask's stated path with
   the full 40-char commit dir does not exist; the corpus root stores the pin as
   `99f432d8ef9d` — same file, verified there. Round-1 hit the same path fact.)
   Source read in full (187 lines).
3. `_build/install/default/bin/adabasic parse <artifact>` →
   `…abas:112:1: [ABAS-E2101] TARGET requires a dotted target name`, **exit 1** —
   matches the ask's expected diagnostic; VERIFICATION.md's `:110:1` is the
   pre-revision line number (expected shift, see class 6).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (style-guide
   pin); `_build/install/default/bin/adabasic parse` on it → `:2:1: [ABAS-E2101]
   TARGET requires a dotted target name`, exit 1 — the route rejects the locked
   fixture itself, identically.
5. Direct reads at the pin `99f432d8ef9d`: `Semantics.hs:570-714, 726-795` (all
   artifact anchors verified, including `:793`); `Scripts.hs` payoutValidator
   block; `test/response-to-audit-report.md:2074-2090` (mkRolePayoutValidator
   typing, `valueSpent` body); `marlowe-cli/src/Language/Marlowe/CLI/Run.hs`
   grep + withdrawFunds block (`:814,845-871`) — the corrected F-1 record's
   evidence base.
6. `git diff 7f29d5d56 a7cf7f6bd -- <artifact>` and `-- <LIMITATIONS.md>` (read-only):
   the revision is comment-only at the three F-1 sites plus the two `:791→:793`
   fixes and the N-2 rephrase; LIMITATIONS adabasic section reworded as directed
   and its hash note updated honestly. `git log --oneline` on the artifact:
   authored 7f29d5d56, revised a7cf7f6bd. Working tree clean for the unit dir.
7. Precedent reads: CU-142 `.abas` (W4-r1 ACCEPT posture — no USES/no DIM, quoted
   REJECT per leg, "unsupported redeemer" ELSE, lane id `w4-cu-0142-adabasic`);
   w6-r1 ACCEPT list (CU-170/171/174 adabasic accepted same-round — CASE-label and
   posture context).
8. Line-by-line cross-check of every yaml line citation in the artifact banner
   against the source read in full (all listed under class 1; all correct).

## What I did NOT check

- The other four languages' artifacts, gates, or reviews for this unit (separate
  review cells); their SOURCE.md/LIMITATIONS.md sections were read only as context
  for subject-selection consistency, and no claim in them is credited as proof.
  The cabol-section lines that changed in the same LIMITATIONS.md diff belong to
  the cabol cell and were not audited.
- I did not run `dune build`/`make` (forbidden); the parse binary was used as
  found at `_build/install/default/bin/adabasic` and was not stale for this
  purpose (it produced the diagnostic under test).
- I did not re-derive the Marlowe-Cardano payout mechanics beyond the three
  pinned files cited (Scripts.hs, response-to-audit-report.md, Run.hs); no
  chain-level simulation of the yaml scenario was executed (corpus code was never
  run).
- CU-169's own round-2 outcome (separate cell, possibly in flight) — it is cited
  here only as the disclosed same-family template; nothing in this verdict relies
  on its acceptance.
- No campaign ledger, coverage file, or tracked source was modified; my only
  writes are this REVIEW.md and SHA256SUMS in this dossier.
