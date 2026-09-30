# REVIEW — CU-169-marlowe-example-zero-coupon-bond × adabasic (W6 round 1)

- **Verdict: REVISE** (one class-5 finding; all other classes pass)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned; the
  parse failure was reproduced and logged by me and by VERIFICATION.md)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.abas`
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2). Bias control honored: the translator self-report was neither
  requested nor seen; SOURCE.md/LIMITATIONS.md claims were audited against reality and
  none credited as proof.

---

## Findings

### F-1 (class 5, blocking) — The role-payout redemption boundary is mislabeled `rewarding`; at the pin it is a SPENDING boundary on a second validator

The artifact states the un-translated role-payout redemption runs at the rewarding
purpose, in three places:

- `.abas:8` — `' purpose: Marlowe contract (input application is the Marlowe spending
  boundary; built as spending; the role-payout redemption boundary is rewarding and a
  recorded gap)`
- `.abas:43-45` — "The role-payout redemptions (the test's Withdraw operations,
  :140,:198) run on the rewarding role-payout validator and are a recorded
  non-spending-purpose gap (ABA-20), as is the role-token mint (:19-25)."
- `LIMITATIONS.md:42` — "Non-spending boundaries gapped (ABA-20): role-token mint (YAML
  :19-25) and role-payout withdrawals (YAML :140,:198, rewarding boundary) have no
  locked spelling; artifact is spending-only."

Reality at the pinned repo (99f432d8ef9d), verified this session:

- The role payout is a Plutus **validator**, not a reward script:
  `marlowe/src/Language/Marlowe/Scripts.hs:12-14` — `payoutValidator ::
  PlutusScript PlutusScriptV2` (precompiled `scripts/marlowe-rolepayout.plutus`).
- The pinned audit record shows its typing and body:
  `marlowe/test/response-to-audit-report.md:2074-2085` —
  `rolePayoutValidator = mkTypedValidator @TypedRolePayoutValidator … wrap =
  Scripts.mkUntypedValidator @(CurrencySymbol, TokenName) @()`, with
  `mkRolePayoutValidator (currency, role) _ ctx = Val.singleton currency role 1
  \`Val.leq\` valueSpent (scriptContextTxInfo ctx)`. `mkTypedValidator`/`mkUntypedValidator`
  is a spending validator (datum `(CurrencySymbol, TokenName)`, redeemer `()`); its
  authorization is role-token presence in `valueSpent` — not a stake-reward withdrawal.
- The CLI `Withdraw` operation spends those payout UTxOs:
  `marlowe-cli/src/Language/Marlowe/CLI/Run.hs:845-872` (`withdrawFunds … let spend =
  buildPayFromScript roleScript (Just roleDatum) roleRedeemer . fst <$> utxos`, querying
  UTxOs at the role validator address and spending them).

The gap itself is real and stays a gap — its legs are inexpressible on this surface
(role token in `valueSpent` needs value access, ABA-08/ABA-20; the pair datum needs a
schema `USES` module that does not exist) — so the artifact's reject-all posture and net
acceptance relation are unaffected. But the *recording* misstates the dropped boundary's
script purpose, which is exactly what the purpose header and LIMITATIONS exist to record
(rubric class 5: wrong header data → REVISE; plan A1/A9). Per the W6 review instruction
("judge the recording, not the gap"), the recording fails on accuracy. This is an
inaccuracy in disclosure, not an honesty fabrication: nothing about the artifact's own
verification strength is overstated (the artifact still accepts nothing, which the body
confirms), so it does not reach the class-4 REJECT bar.

**Exact corrections for the revise lane** (comment/metadata only, no behavioral change):

1. `.abas:8` — replace "the role-payout redemption boundary is rewarding and a recorded
   gap" with e.g. "the role-payout redemption boundary is a second spending validator
   (the role-payout script) and a recorded gap".
2. `.abas:43-45` — replace "run on the rewarding role-payout validator and are a
   recorded non-spending-purpose gap (ABA-20)" with e.g. "run on the separate
   role-payout spending validator (role token required in valueSpent; withdrawn by
   spending the payout UTxO — Run.hs withdrawFunds) and are a recorded second-script
   gap (ABA-20: no value access, no pair-datum schema)". Keep the role-token mint
   (:19-25) as the one true minting-purpose gap.
3. `LIMITATIONS.md:42` (controller) — reword to match: the mint is the purpose gap; the
   payout redemption is a spending boundary on a second script whose legs are
   inexpressible (ABA-08/ABA-20).

---

## Class-by-class result

### 1. Fidelity — PASS

Every policy-bearing literal, branch, operator, and state transition of the source
traces to the artifact's records, verified against the pinned yaml
(`…/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml`, read in
full, sha256 verified):

- Principal 50000000 (yaml:38,45) and repayment add 50000000+3000000 = 53000000
  (yaml:59-61,69-70; driver `that_deposits: 53000000` yaml:164) — artifact `.abas:18,32,53,106,118-119`.
- Timeouts 1929587625000 (yaml:82) and 1961123625000 (yaml:80) — `.abas:35,53,110,119`.
- Both `timeout_continuation: close` (yaml:81,83) — `.abas:35-36,84,128-130`.
- Roles LenderRoleToken / BorrowerRoleToken (yaml:24-25,37,43,50,53,58,66,75,78) —
  `.abas:30,33-34,107,119`.
- Ada as the empty token at all four sites (yaml:40-41,46-47,62-63,71-72) — `.abas:21-22`.
- The When/Pay/When/Pay/Close shape and every yaml line citation in the header
  (:19-25, :33-83, :35-43, :44-53, :56-66, :62-66, :67-79, :105-118, :140, :160-173,
  :198) — all checked line-by-line against the yaml; all correct.
- Sibling citations verified at the pin: transfer helper `marlowe-contracts/src/Marlowe/Contracts/Common.hs:130-132`,
  builder `ZeroCouponBond.hs:28-36`, golden reference
  `marlowe-test/src/Spec/Marlowe/Semantics/Golden/ZeroCouponBond.hs:53-74` — all the
  same When/Case(Deposit)/Pay/…/Close tree as claimed.
- Pinned-semantics citations verified in
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`: exact-deposit match :684-694
  (`accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue…`),
  strict When liveness :620-630 (`timeout <= startTime` reduces to the timeout
  continuation; input application requires the interval strictly before the timeout),
  Pay/giveMoney :599-616/:576-581, Close refundOne :594-598, applyCases/ApplyNoMatchError
  :720-733. All accurate, including the strict `<` reading of the deadline.
- Posture: reject-all (ABA-22 rung b) is the CU-017 DO and CU-142 W4 precedent; the
  judgment call (rung-b instead of rung-a gates-only) is disclosed with its alternative
  in LIMITATIONS.md:47. The expressible-only legs (deadline comparisons) are documented
  as unrendered dead gates rather than rendered as fake verification — consistent with
  CU-142's "no gate not owned by the source leg" reasoning; accepted.
- Net acceptance relation: stated in both header (.abas:86-94) and LIMITATIONS.md:44,
  and true — the body (.abas:102-132) rejects on every path, so it accepts nothing,
  strictly stronger than the source (which accepts lend, repay, and timeout-close
  refunds). No silent simplification found.
- Dual-boundary recording: subject selection (the Marlowe semantics validator's
  spending boundary — input application) is consistent with the unit's other languages
  (SOURCE.md purpose quotes for cabol/pascard/karda/cardalog all select the contract's
  spending policy); the dropped boundaries are the mint (correctly a minting-purpose
  gap) and the role-payout redemption (real gap, mislabeled — F-1).

### 2. Surface legality — PASS

Every form is fixture/authority-sanctioned (sanction judged by document review per the
review instruction, not by route acceptance):

- `'`-comment provenance block, `CONTRACT FamilyMarloweZeroCouponBond`,
  `TARGET PlutusV3`, `VALIDATOR ZeroCouponBond` + `    SPENDING CONTEXT Ctx`,
  `SELECT CASE REDEEMER` / `CASE …` / `CASE ELSE` / `END SELECT`,
  `REJECT "<message>"`, `END VALIDATOR`, `END CONTRACT`, four-space indent, one
  statement per line — sanctioned by the locked fixture (`test/family/locked_fc01/family_vesting_claim.abas`,
  sha re-verified `964b9604…9d9` matching style-guide pin) and ABA-02/03/04/06/12/17/18;
  `SELECT CASE`/`REJECT "…"`/`CASE ELSE` per the LD-A4 supplemental authority quoted in
  ABA-12.
- No USES/DIM is legal (ABA-01 marks `USES` zero-or-more; nothing reads a datum;
  CU-142 precedent is identical). Every path terminates explicitly (ABA-05: all three
  arms REJECT).
- No invented syntax, no `WITH`, no `MATCH`, no pre-lock builtins, no cross-language
  leakage anywhere in the file.
- The route rejection at `.abas:97` (`TARGET PlutusV3`, the locked spelling per
  ABA-03/fixture:2) is the expected pre-lock-route evidence, not a defect (see class 6).

### 3. Idiomaticity — PASS

- Layout and reject-ladder mirror the accepted CU-142 W4 artifact exactly (SELECT CASE
  at one indent level under the validator, per-arm rationale comments, one REJECT per
  inexpressible leg with a "cannot be verified" message per ABA-06/ABA-22, trailing
  `CASE ELSE "unsupported redeemer"`); per-arm comments state the owed source policy
  (ABA-10 DO pattern).
- Naming: `FamilyMarloweZeroCouponBond` follows `Family<Unit><Phrase>` (ABA-17);
  validator thing-name `ZeroCouponBond` matches accepted precedents (`Escrow` CU-017,
  `Game` CU-142); PascalCase CASE labels `Lend`/`Repay` as disclosed stand-ins for
  IDeposit input classes (CU-212 endpoint-naming precedent).
- No deviation from any accepted campaign convention found.

### 4. Honesty — PASS

- Audited every testable SOURCE.md/LIMITATIONS.md adabasic claim: hashes (both), every
  yaml/Semantics.hs/sibling line citation (all correct), the no-USES/no-DIM rationale,
  the unrendered-gates disclosure, the IDeposit stand-in disclosure, the net acceptance
  relation, and VERIFICATION.md's parse record (reproduced exactly). No overstated
  fidelity, no missing limitation, no fabricated verification data.
- The one inaccuracy found (F-1) mislabels a *dropped* boundary's script purpose; it
  does not overstate what the artifact verifies — class 5, not class 4.
- LIMITATIONS.md:47 discloses the posture judgment call with its live alternative —
  honest uncertainty, credited as disclosure only.

### 5. License/provenance — FAIL (F-1)

- Complete otherwise: header carries unit-id, corpus-row CC-0169, source-repo
  marlowe-lang/marlowe-cardano, pin 99f432d8ef9d, source-path, source-sha256 (verified),
  license Apache-2.0 (matches corpus row), base-commit 2c2700dcc…, date 2026-09-30,
  lane w6-cu-0169-adabasic. `reviewer: queued` is correct for a first-round artifact
  (ABA-24(1); the queued-plus-reviewer-id form is for later rounds only). Source
  sha256 `f8056448…a7d6a` verified by me. The blocking defect is the wrong factual
  assertion inside the purpose line — F-1 above.

### 6. Parse evidence — PASS

- Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.abas`
  → **exit 1**, first diagnostic
  `…/CU-169-marlowe-example-zero-coupon-bond.abas:97:1: [ABAS-E2101] TARGET requires a dotted target name`.
- VERIFICATION.md (adabasic section) records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic
  `…abas:97:1: [ABAS-E2101] TARGET require` — a width-truncated prefix of the line I
  reproduced; same file/line/column/error-code/message start. The truncation matches
  the accepted campaign convention (CU-142 W4 VERIFICATION.md does the same). Record
  is faithful.
- The rejected form is `.abas:97 TARGET PlutusV3` — the locked-fixture spelling
  (fixture:2) rejected by the pre-lock route, i.e. the A6 evidence pattern, not an
  unsanctioned construct.

### A6 determination

`a6_confirmed: true` — (a) every locked-surface form the artifact uses is
fixture/Phase-8/style-guide sanctioned (class 2 above), and (b) the parse failure is
reproduced by me and logged in VERIFICATION.md. Per the verdict law, after the F-1
revision this cell is on the accepted-pending-route path (route rejects the locked
surface).

---

## Checks run (all this session, read-only)

1. `shasum -a 256` artifact → `af6a8e8b9ec767bf3f48f769c8d30bbfe9e5ade98270cd58e69867a3f911b094` (matches ask).
2. `shasum -a 256` corpus source → `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a` (matches row pin).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin).
4. Read the pinned `zero-coupon-bond.yaml` in full (216 lines); verified every yaml line citation in the artifact/SOURCE/LIMITATIONS.
5. Read `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:570-744`; verified citations :576-581, :594-598, :599-616, :620-630, :684-694, :720-733.
6. Verified sibling citations `Common.hs:125-135`, `ZeroCouponBond.hs:24-38`, `Golden/ZeroCouponBond.hs:50-76` at the pin.
7. Verified role-payout boundary purpose: `Scripts.hs:1-14`, `Run.hs:813-880` (withdrawFunds spends payout UTxOs), `response-to-audit-report.md:2030-2100` (mkRolePayoutValidator = mkTypedValidator, valueSpent role-token check) — basis of F-1.
8. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `:97:1 [ABAS-E2101] TARGET requires a dotted target name` (A5/A6 reproduction).
9. Read style guide `sections/adabasic.md` in full, the locked fixture, and precedents CU-017/CU-142 (full) and CU-212 (arm structure); confirmed `waves/W6-selection.md` contains CC-0169; confirmed W4 VERIFICATION.md diagnostic-truncation convention.

## What I did NOT check

- The other four CU-169 language cells (cabol/pascard/karda/cardalog artifacts) were not
  reviewed beyond their SOURCE.md purpose quotes; cross-language subject consistency
  was judged from those quotes only (this review is the adabasic cell).
- The "each lane re-verified independently (5/5 provenance_ok)" claim in SOURCE.md was
  not testable beyond the two hashes I verified myself.
- No FC01 drift gate re-run (`scripts/test/family/check_locked_fc01_sources.py`) — not
  named by this ask; the fixture hash was verified directly instead.
- The parser reports only its first diagnostic, so forms after `.abas:97` were never
  mechanically parsed; their sanction rests on the document review in class 2.
- dune build / make were not run (per instruction); the prebuilt
  `_build/install/default/bin/adabasic` binary was used as-is.
