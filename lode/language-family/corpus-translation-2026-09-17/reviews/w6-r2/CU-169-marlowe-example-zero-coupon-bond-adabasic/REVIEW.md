# REVIEW — CU-169-marlowe-example-zero-coupon-bond × adabasic (W6 round 2, FINAL)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed and the pre-lock route
  rejects the locked surface; per the verdict law this is FINAL at this round)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned;
  the parse failure was reproduced by me this session and is logged in VERIFICATION.md)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution after
  the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 round 2 (plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.abas`
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2; A6 caveat §5). Bias control honored: the translator's and
  reviser's notes were neither requested nor seen; SOURCE.md/LIMITATIONS.md are
  controller-assembled and every testable claim in them was audited against reality —
  none credited as proof.

---

## Round-1 corrections — verification on current bytes

Round 1 (`reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-adabasic/REVIEW.md`)
returned REVISE with one finding F-1 (class 5): the role-payout redemption boundary was
mislabeled `rewarding`; at the pin it is a spending boundary on a second validator.
Its three exact corrections:

1. **`.abas` purpose line — applied-exactly.** Current `.abas:8` reads `' purpose:
   Marlowe contract (input application is the Marlowe spending boundary; built as
   spending; the role-payout redemption boundary is a second spending validator (the
   role-payout script) and a recorded gap)` — the round-1 e.g. wording verbatim.
2. **`.abas:42-48` role-payout paragraph — applied-exactly.** Current text: "run on
   the separate role-payout spending validator (role token required in valueSpent;
   withdrawn by spending the payout UTxO -- Run.hs withdrawFunds) and are a recorded
   second-script gap (ABA-20: no value access, no pair-datum schema), while the
   role-token mint (:19-25) is the one true minting-purpose gap" — the round-1 e.g.
   text (ASCII `--` for the em-dash), and the mint is kept as the one minting-purpose
   gap as required. `git diff 7f29d5d56..a7cf7f6bd -- <unit dir>` shows these two
   hunks are the ONLY changes to the `.abas`; the statement body (`.abas:99-137`) is
   byte-identical to the round-1 version, so the revision introduced no new code
   defect.
3. **`LIMITATIONS.md` adabasic boundary-gaps bullet — applied-exactly.** Current
   `LIMITATIONS.md:44`: "Boundary gaps: role-token mint (YAML :19-25) is the one true
   minting-purpose gap with no locked spelling (ABA-20); role-payout withdrawals
   (YAML :140,:198) run on a separate role-payout spending validator script (role
   token required in valueSpent; withdrawn by spending the payout UTxO, Run.hs
   withdrawFunds) whose legs are inexpressible (ABA-08/ABA-20: no value access, no
   pair-datum schema); artifact is spending-only." — exactly the required rewording
   (the bullet sits at :44 rather than round-1's :42 because the controller's r2
   commit also merged other cells' corrections into the same file; content is what
   the correction specified).

Completeness of the fix: `grep -ni reward` over the `.abas`, SOURCE.md and
LIMITATIONS.md → no matches (exit 1). The mislabel is fully gone. I independently
re-verified the corrected assertion's facts at the pin (see class 5 below).

---

## Class-by-class result (scored afresh; the round-1 verdict did not carry)

### 1. Fidelity — PASS

Every policy-bearing literal, branch, operator, and state transition of the source
traces to the artifact or to a LIMITATIONS entry, verified against the pinned yaml
(read in full this session, sha256 verified) and the pinned V1 semantics:

- Principal 50000000 (yaml:38,45) — `.abas:18,28-29,55,109,115`.
- Repayment add 50000000+3000000 = 53000000 (yaml:59-61,69-70; driver
  `that_deposits: 53000000` yaml:164) — `.abas:19-20,32,55-56,92,121`.
- Timeouts 1929587625000 (yaml:82) and 1961123625000 (yaml:80) —
  `.abas:29,34,56-57,74,92-93,113,122`.
- Both `timeout_continuation: close` (yaml:81,83) — `.abas:35-36,86-87`.
- Roles LenderRoleToken/BorrowerRoleToken (yaml:24-25,37,43,50,53,58,66,75,78,108,
  114,163,169) — `.abas:28,31,33-34,64,110,121-124`.
- Ada as the empty token at all four contract sites (yaml:40-41,46-47,62-63,71-72) —
  `.abas:21-22`.
- Every yaml line citation in the artifact (:1, :19-25, :33-83, :35-43, :44-53,
  :56-66, :59-61, :62-66, :67-79, :80, :81, :82, :83, :105-118, :140, :160-173, :164,
  :198, :3-214) — all checked line-by-line against the yaml this session; all correct.
- Pinned-semantics citations re-verified with exact line numbers in
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` at 99f432d8ef9d:
  `giveMoney` :576-581, `Close`/refundOne :594-598, `Pay` :599-616, `When` :620-630
  (`timeout <= startTime` → timeout continuation; `endTime < timeout` → NotReduced;
  else ambiguity), IDeposit exact-match :684-694 (`accId1 == accId2 && party1 ==
  party2 && tok1 == tok2 && amount == evalValue…` at :685), `applyCases`/ApplyNoMatchError
  :720-733. The artifact's strict-`<` deadline reading (`.abas:71-75`) is accurate:
  a When case is dead once `startTime >= timeout`.
- Sibling citations re-verified at the pin: transfer helper
  `marlowe-contracts/src/Marlowe/Contracts/Common.hs:130-132`, builder
  `ZeroCouponBond.hs:28-36` (nested `transfer … Close $ transfer … Close`), golden
  reference `Golden/ZeroCouponBond.hs:53-74` — all the same
  When/Case(Deposit)/Pay/…/Close tree the artifact describes.
- No silent simplification: every inexpressible leg (role authorization, exact-deposit
  match, payouts, continuation advance, unrendered-but-expressible timeout gates,
  mint, role-payout redemption, off-chain lifecycle) has a LIMITATIONS adabasic entry
  (`LIMITATIONS.md:38-47`).
- Purpose not swapped: the declared subject is the Marlowe semantics validator's
  spending boundary (input application), consistent with the unit's other four
  languages (SOURCE.md purpose quotes for cabol/pascard/karda/cardalog all select the
  contract's spending policy — ABA-23 consistency). The dropped boundaries are now
  recorded accurately: mint = minting-purpose gap; role-payout redemption = spending
  boundary on a second script.
- Posture: reject-all (ABA-22 rung b, CU-017/CU-142 precedent; six W6 adabasic
  sibling cells ACCEPTed in round 1 on the same posture family). The judgment call is
  disclosed with its live alternative in `LIMITATIONS.md:49`. Net acceptance relation
  stated (`.abas:89-97`, `LIMITATIONS.md:46`) and mechanically true: `grep -n ACCEPT
  <artifact>` → no matches (exit 1); all three arms REJECT, so the artifact accepts
  nothing — strictly stronger than the source, which accepts lend, repay, and
  timeout-close refunds.

### 2. Surface legality — PASS

Complete statement inventory, each form sanctioned (judged by document sanction per
the review instruction, not route acceptance):

- `'`-comment provenance block and rationale comments (LD-A3: apostrophe comments);
  `CONTRACT FamilyMarloweZeroCouponBond` (fixture:1, ABA-01/17); `TARGET PlutusV3`
  (fixture:2, ABA-03 — the locked spelling); `VALIDATOR ZeroCouponBond` +
  `    SPENDING CONTEXT Ctx` (fixture:5-6, ABA-04); `    SELECT CASE REDEEMER` /
  `CASE Lend` / `CASE Repay` / `CASE ELSE` / `    END SELECT` (LD-A4 supplemental
  form, ABA-12 — the form is present in the Phase 8 authority HTML: `grep -c
  "SELECT CASE REDEEMER\|REJECT \"unsupported redeemer\"" PHASE8-DESIGN-ACTIONS.html`
  → 2); `REJECT "<message>"` (ABA-06/LD-A4); `END VALIDATOR`/`END CONTRACT`
  (fixture:14-15); four-space indent per level, one statement per line (ABA-18).
- No USES is legal (ABA-01 marks `USES` zero-or-more); no DIM is legal because
  nothing reads a datum (CU-142 precedent is identical). Every path terminates
  explicitly (ABA-05: three REJECT arms).
- No invented syntax and no cross-language leakage: no `WITH`, no `MATCH`/`WHEN`, no
  `TYPE`, no `CONST`, no `TRANSACTION_*` builtins, no loops, no `*>`/`%`/`{…}`
  comments — verified by reading every line of the 137-line file against the
  FC00-FC07 pre-lock forms (e.g. `FC05-vault-claim-cancel/adabasic/port.abas` read
  for contrast) and the ABA-20 gap table.
- The route rejection at `.abas:100` is the locked `TARGET PlutusV3` spelling
  rejected by the pre-lock route — the A6 evidence pattern, not a defect (class 6).

### 3. Idiomaticity — PASS

- Structure mirrors the accepted CU-142 W4 artifact exactly (compared side by side
  this session): `SELECT CASE REDEEMER` at validator-body indent, per-arm rationale
  comments stating the owed source policy (ABA-10 DO pattern), one
  `REJECT "… cannot be verified"` per inexpressible leg (ABA-22 DO, CU-017 ladder),
  trailing `CASE ELSE` → `REJECT "unsupported redeemer"`.
- Naming per ABA-17: `FamilyMarloweZeroCouponBond` = `Family<Unit><Phrase>`;
  validator thing-name `ZeroCouponBond` matches accepted precedents (`Escrow`
  CU-017, `Game` CU-142); PascalCase CASE labels `Lend`/`Repay` as disclosed
  stand-ins for IDeposit input classes (`.abas:82-87`; CU-212 endpoint-naming
  precedent).
- No non-idiomatic-but-legal construct found; nothing to rewrite.

### 4. Honesty — PASS

Audited every testable adabasic claim in SOURCE.md, LIMITATIONS.md, VERIFICATION.md:

- Both hashes verified by me (artifact `1afdc2cd…f116`; source `f8056448…a7d6a`).
- Every yaml / Semantics.hs / sibling / boundary citation checked (all correct —
  classes 1 and 5 above); the corrected role-payout claim re-verified against the
  pin: `Scripts.hs:12-14` `payoutValidator :: PlutusScript PlutusScriptV2`
  (precompiled rolepayout script); `Run.hs` `withdrawFunds` (~:846-872) builds
  `spend = buildPayFromScript roleScript (Just roleDatum) roleRedeemer . fst <$>
  utxos` — it SPENDS payout UTxOs; `response-to-audit-report.md` (~:2073-2085)
  shows `rolePayoutValidator = mkTypedValidator @TypedRolePayoutValidator` with
  `mkUntypedValidator @(CurrencySymbol, TokenName) @()` and body
  `Val.singleton currency role 1 \`Val.leq\` valueSpent …` — a spending validator
  whose authorization is the role token in valueSpent. The corrected recording
  (`.abas:8`, `.abas:42-48`, `LIMITATIONS.md:44`) states exactly this.
- The no-USES/no-DIM rationale, the unrendered-gates disclosure, the IDeposit
  stand-in disclosure, and the net acceptance relation all match the artifact bytes.
- VERIFICATION.md's adabasic record reproduced (class 6). No overstated fidelity, no
  missing limitation, no fabricated verification data. `LIMITATIONS.md:49` discloses
  the posture judgment call with its alternative — honest uncertainty, credited as
  disclosure only.

### 5. License/provenance — PASS

- Header (`.abas:1-12`) carries every plan-A1 field: unit-id, corpus-row CC-0169,
  source-repo marlowe-lang/marlowe-cardano, pin 99f432d8ef9d…, source-path,
  source-sha256 (verified), license Apache-2.0 (matches `waves/W6-selection.md:33`),
  base-commit 2c2700dcc… (matches the campaign base), date 2026-09-30, lane
  `w6-cu-0169-adabasic`, reviewer `queued`. Header shape is byte-conventionally
  identical to accepted precedents CU-017/CU-142 (lowercase keys, same field order).
- `reviewer: queued` is the lane-correct spelling for an unaccepted artifact
  (ABA-24(1): lanes write `queued`; only the controller fills it after ACCEPT). The
  queued-plus-prose variant (CU-142) and bare `queued` (CU-017) both appear in
  accepted precedents; the ledger records this review (A12 — controller side).
- The round-1 class-5 defect (wrong factual assertion in the purpose line) is
  corrected, and the corrected assertion is true at the pin (verified above).

### 6. Parse evidence — PASS

- Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.abas`
  → **exit 1**, first diagnostic
  `…/CU-169-marlowe-example-zero-coupon-bond.abas:100:1: [ABAS-E2101] TARGET requires a dotted target name`.
- VERIFICATION.md (adabasic section, :23-28) records the command, exit 1, mechanical
  state `parse-rejected-route-prelock`, and first diagnostic
  `…abas:97:1: [ABAS-E2101] TARGET require`. The `:97` line number is the
  pre-revision position: the comment-only revision moved `TARGET PlutusV3` from :97
  to :100 (git diff confirms +3 comment lines above it), and VERIFICATION.md was
  not re-run after the revision. Same file, same column, same error code, same
  message prefix — exactly the stale-line-number case the round-2 instruction
  pre-adjudicates as expected ("judge the state, not the stale line number"). The
  width-truncated message matches the accepted campaign convention (CU-142).
- Provenance note for the record: this ask's own description of VERIFICATION.md's
  diagnostic (`:100:1 … TARGET requir`) does not match the actual bytes
  (`VERIFICATION.md:28` records `:97:1 … TARGET require`); my own reproduction on
  the current bytes yields `:100:1 … TARGET requires a dotted target name`, whose
  prefix matches the ask's description. The state judgment (exit 1,
  parse-rejected-route-prelock, ABAS-E2101 at the locked TARGET spelling,
  reproduced and logged) is unaffected.
- The rejected form is `.abas:100 TARGET PlutusV3` — the locked-fixture spelling
  (fixture:2), i.e. the A6 evidence pattern, not an unsanctioned construct.

### A6 determination

`a6_confirmed: true` — (a) every locked-surface form the artifact uses is
fixture/Phase-8/style-guide sanctioned (class 2), and (b) the parse failure is
reproduced by me this session and logged in VERIFICATION.md with the mechanical
state and diagnostic (class 6). Per the verdict law the cell is recorded
**accepted-pending-route** (route rejects the locked surface; re-verification at the
wave integration gate).

---

## Checks run (all this session, read-only; no dune build / make)

1. `shasum -a 256` artifact → `1afdc2cd5b03fc7b157fdd48512b4cc39f7ca1c455f49377acffb187654ef116` (matches the ask).
2. `shasum -a 256` corpus source `…/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml` → `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a` (matches the row pin).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style-guide pin).
4. Read the pinned yaml in full (216 lines); verified every yaml line citation in the artifact/SOURCE/LIMITATIONS.
5. `grep -n` pin of every Semantics.hs citation (:576, :594, :599, :620, :684-685, :720, :733) plus full read of :570-745; verified sibling citations Common.hs:130-132, ZeroCouponBond.hs:28-36, Golden/ZeroCouponBond.hs:53-74.
6. Verified the role-payout boundary facts at the pin: Scripts.hs:1-20, Run.hs:840-875 (withdrawFunds spends payout UTxOs), response-to-audit-report.md:2070-2090 (mkTypedValidator, valueSpent role-token check).
7. `grep -ni reward` artifact + SOURCE.md + LIMITATIONS.md → no matches (exit 1).
8. `git diff 7f29d5d56..a7cf7f6bd -- <unit dir>` (read-only) → the `.abas` changes are exactly the two round-1 corrections; LIMITATIONS.md adabasic bullet corrected; working tree clean for the unit dir (current bytes = HEAD a7cf7f6bd).
9. `_build/install/default/bin/adabasic parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol` → exit 1, `…abas:100:1: [ABAS-E2101] TARGET requires a dotted target name` (A5/A6 reproduction).
10. `grep -n ACCEPT <artifact>` → no matches (exit 1) — the "accepts nothing" net-relation claim is mechanically true.
11. Read in full: REVIEW-RUBRIC.md, sections/adabasic.md, the locked fixture, plan §8 checklist A1-A12; FC00-FC07 adabasic example inventory + FC05 port.abas read; Phase 8 authority greps (LD-A3/LD-A4 present; SELECT CASE REDEEMER / REJECT "unsupported redeemer" forms present); precedents CU-017 and CU-142 headers + CU-142 body; `waves/W6-selection.md:33` carries CC-0169 Apache-2.0; six W6 adabasic sibling cells ACCEPTed in round 1 (CU-170/171/174/231/232/234) noted as same-round precedent context.

## What I did NOT check

- The other four CU-169 language cells (cabol/pascard/karda/cardalog artifacts) were
  not reviewed beyond their SOURCE.md purpose quotes; cross-language subject
  consistency was judged from those quotes only (this review is the adabasic cell).
- The "each lane re-verified independently (5/5 provenance_ok)" claim in SOURCE.md
  was not testable beyond the two hashes I verified myself.
- No FC01 drift gate re-run (`scripts/test/family/check_locked_fc01_sources.py`) —
  not named by this ask; the fixture hash was verified directly instead.
- The parser reports only its first diagnostic, so forms after `.abas:100` were
  never mechanically parsed; their sanction rests on the document review in class 2.
- VERIFICATION.md's non-adabasic sections (cabol/pascard/karda/cardalog commands
  and diagnostics) were read but not reproduced — they belong to other cells' reviews.
- dune build / make were not run (per instruction); the prebuilt
  `_build/install/default/bin/adabasic` binary was used as-is.
- The corpus catalogue row for CC-0169 was cross-checked only via
  `waves/W6-selection.md:33`, not against a separate catalogue file.
