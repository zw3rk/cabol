# REVIEW — CU-183-marlowe-example-zero-coupon-bond-variant × adabasic (W6 round 1)

- **Verdict: REVISE** (one blocking class-5 finding; all other classes pass)
- **a6_confirmed: true** (every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned, and the pre-lock parse rejection is
  reproduced by me and logged in VERIFICATION.md)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md); date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6
  review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.abas`
  (sha256 `8fa52f75918b506fe8c6d159868b3e12a1ee6290abf18740099c48e3b68aad0e`, verified
  this session — matches the ask).
- Corpus row: CC-0183, Marlowe example — Zero-coupon bond variant, category
  Zero-coupon bond, Apache-2.0 (per the ask; corroborated at
  `waves/W6-selection.md:41` — `| 183 | CU-183-marlowe-example-zero-coupon-bond-variant
  | CC-0183 zero-coupon bond variant | Apache-2.0 |`).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2). Bias control honored: the translator self-report was
  neither requested nor reconstructed; the controller-assembled SOURCE.md and
  LIMITATIONS.md claims were audited against reality and none credited as proof.

---

## Findings

### F-1 (class 5, blocking) — The role-payout redemption boundary is mislabeled `rewarding`; at the pin it is a SPENDING boundary on a second validator

The artifact states the un-translated role-payout redemption runs at the rewarding
purpose, in three places:

- `.abas:8` — `' purpose: Marlowe contract (input application is the Marlowe spending
  boundary; built as spending; the role-payout redemption boundary is rewarding and
  the role-token mint is minting -- both recorded gaps)`
- `.abas:61-64` — "The role-payout redemptions (the test's Withdraw operations,
  :144) run on the rewarding role-payout validator and are a recorded
  non-spending-purpose gap (ABA-20), as is the role-token mint (:21-27)."
- `LIMITATIONS.md:37` — "Role-payout redemption (Withdraw yaml:144) is
  rewarding-purpose and the role-token mint (:21-27) is minting-purpose;
  non-spending purposes are recorded gaps (ABA-20), disclosed in the header purpose
  key."

Reality at the pinned repo (99f432d8ef9d), verified this session (paths under
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d`):

- The role payout is a Plutus **validator**, not a reward script:
  `marlowe/src/Language/Marlowe/Scripts.hs:12-14` — `payoutValidator ::
  PlutusScript PlutusScriptV2` (precompiled `scripts/marlowe-rolepayout.plutus`;
  read this session).
- The pinned audit record shows its typing and body:
  `marlowe/test/response-to-audit-report.md` (diff hunk read this session, around the
  `@@ -136,7 +150,7` hunk) — `rolePayoutValidator = mkTypedValidator
  @TypedRolePayoutValidator … wrap = Scripts.mkUntypedValidator @_ @(CurrencySymbol,
  TokenName) @()`, with `mkRolePayoutValidator (currency, role) _ ctx =
  Val.singleton currency role 1 \`Val.leq\` valueSpent (scriptContextTxInfo ctx)`.
  A `mkTypedValidator`/`mkUntypedValidator` pair over a datum and a redeemer is a
  spending validator; its authorization is role-token presence in `valueSpent`, not a
  stake-reward withdrawal.
- The CLI `Withdraw` operation spends those payout UTxOs:
  `marlowe-cli/src/Language/Marlowe/CLI/Run.hs` (`withdrawFunds`, :846-871 read this
  session) — it queries UTxOs at the role validator address and builds
  `let spend = buildPayFromScript roleScript (Just roleDatum) roleRedeemer . fst <$>
  utxos`; the `withdrawal` binding is just the change output naming, not a reward
  claim.

This is the same defect the sibling CU-169 adabasic r1 review found blocking
(`reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-adabasic/REVIEW.md` F-1,
verdict REVISE) — CU-183's lane could not have seen that review (both artifacts were
committed together in `7f29d5d56`, before any w6-r1 dossier existed), so this is an
independent recurrence, not plagiarism of the correction.

The gap itself is real and stays a gap — its legs are inexpressible on this surface
(role token in `valueSpent` needs value access, ABA-08/ABA-20; the
`(CurrencySymbol, TokenName)` pair datum needs a schema `USES` module that does not
exist at this base) — so the artifact's reject-all posture and net acceptance
relation are unaffected. But the *recording* misstates the dropped boundary's script
purpose, which is exactly what the purpose header and LIMITATIONS exist to record
(rubric class 5: wrong header data → REVISE; plan A1/A9). Per the W6 review
instruction ("judge the recording, not the gap"), the recording fails on accuracy.
This is an inaccuracy in disclosure, not an honesty fabrication: nothing about the
artifact's own verification strength is overstated (the artifact accepts nothing,
confirmed by reading all three arms), so it does not reach the class-4 REJECT bar.

**Exact corrections for the revise lane** (comment/metadata only, no behavioral
change):

1. `.abas:8` — replace "the role-payout redemption boundary is rewarding and the
   role-token mint is minting -- both recorded gaps" with e.g. "the role-payout
   redemption boundary is a second spending validator (the role-payout script) and
   the role-token mint is minting -- both recorded gaps".
2. `.abas:61-64` — replace "run on the rewarding role-payout validator and are a
   recorded non-spending-purpose gap (ABA-20)" with e.g. "run on the separate
   role-payout spending validator (role token required in valueSpent; withdrawn by
   spending the payout UTxO — Run.hs withdrawFunds) and are a recorded second-script
   gap (ABA-20: no value access, no pair-datum schema)". Keep the role-token mint
   (:21-27) as the one true minting-purpose gap.
3. `LIMITATIONS.md:37` (controller-owned file) — reword to match: the mint is the
   purpose gap; the payout redemption is a spending boundary on a second script whose
   legs are inexpressible (ABA-08/ABA-20).

### F-2 (class 3, non-blocking) — Sibling-yaml citation span off by two lines

`.abas:29` cites "the same When/Pay/When/Pay/Close tree as the sibling
zero-coupon-bond.yaml:36-83". In the pinned sibling file
(`…/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml`,
sha256 `f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a` verified
this session) the `source:` key is at line 33, `when:` at 34, and the outer
`timeout_continuation: close` at 83 — the tree spans **:34-83** (CU-169's own header
cites :33-83). Line 36 of the sibling is inside the first deposit case. Cosmetic
comment imprecision; fold the fix into the F-1 revise pass. (The artifact's citation
of its own file — ":36-87" for the contract — is correct: `when:` at 36, outer
`timeout_continuation` at 87.)

### F-3 (class 4 note, non-blocking) — Stale "untracked and unreviewed at HEAD" claim in LIMITATIONS.md

`LIMITATIONS.md:41` (adabasic lane uncertainties) says "W6 Marlowe siblings
(CU-169/175, my structural precedents) are untracked and unreviewed at HEAD". Both
claims are stale now: `git ls-files` lists all CU-169/CU-175/CU-183 unit files, and
`git log --oneline -1 -- <artifact>` shows all three .abas files committed together
in `7f29d5d56` ("campaign(w6): author 65 Marlowe/formal artifacts — 65/65 lanes, r1
gate clean"); r1 review dossiers for CU-169 and CU-175 exist under `reviews/w6-r1/`.
The claim was plausibly true at lane-authoring time (lanes write before the
controller commits and before reviews run), so this is staleness, not fabrication —
no verification strength is overstated. Recorded for the controller's attention; no
artifact change required.

---

## Class-by-class result

### 1. Fidelity — PASS

Read the pinned source yaml in full (204 lines) and verified its sha256
(`0c35e640…dec1f`) against the row pin. Every policy-bearing element of the source
is traceable in the artifact or its records:

- Contract literals: principal `50000000` (yaml:40), repayment `add: 50000000 and:
  3000000` (yaml:61-63, 70-72), both documented in the header (:32-39) and in the
  Lend/Repay arm comments (.abas:133-156). Ada-as-empty-token spellings
  (yaml:41-43,48-50,64-66,73-75) noted at .abas:25-26. Role names
  LenderRoleToken/BorrowerRoleToken throughout.
- Branch structure: the When/Pay/When/Pay/Close tree (yaml:36-87) described arm by
  arm; each timeout_continuation `close` (yaml:84,87) recorded (.abas:38-39).
- The variant's defining feature — both fences `relative: 240` (yaml:82-83,85-86)
  and the delayed-timeout lifecycle the test drives (ShouldFail :162-170, Sleep 240
  :175, empty-input close :179-186) — is documented in depth (.abas:41-55, :107-112,
  :157-164), including the CASE ELSE bucket explicitly covering the timeout-close
  refund leg the test actually exercises.
- No silent simplification: the reject-all posture is ABA-22 rung b with the
  CU-017/CU-142 precedent shape (one REJECT message per inexpressible leg), and the
  artifact argues explicitly (.abas:93-102) why the two partially-expressible legs
  (signer membership, ValidityStart < fence) are documented rather than rendered as
  dead REQUIREs ahead of an unconditional REJECT — sound, since the arms reject
  regardless. The net acceptance relation ("strictly stronger than the source — it
  accepts nothing") is stated (.abas:114-124) and matches the body: all three arms
  REJECT unconditionally (.abas:146,156,164).
- Purpose not swapped: the spending stand-in subject choice is disclosed per
  ABA-23/W6 instruction (.abas:57-64), with the rewarding/minting halves recorded as
  gaps (the recording accuracy of the rewarding half is F-1; the gap itself is
  honest).

All Marlowe-semantics citations verified exact by line at the pin (grep -n this
session): `Semantics.hs` giveMoney :576, Close/refundOne :594-598, Pay :599,
When/:620 with `if timeout <= startTime` :627, applyAction IDeposit exact-match
:684, applyCases→ApplyNoMatchError :720/:733;
`ParametrizedMarloweJSON.hs` rewriteTimeouts :152 with the `{"relative", A.Number}`
rewrite :156, the RelativeTimeout string twin :164, rewriteParametrizedMarloweJSON
:210 (single `Now` threaded); CLI `Types.hs` "relative … expect seconds" :660,
someTimeoutToMilliseconds RelativeTimeout :672-674; `Semantics/Types.hs` When toJSON
with `"timeout" .= getPOSIXTime timeout` :895; `ZeroCouponBond.hs` builder body
:28-36. The strictly-before reading of the When fence (timeout <= startTime reduces
to the continuation, so application requires startTime < timeout) is faithful to
:620-630; the artifact correctly notes only the lower bound is exposed (LD-A3) and
does not code the gate at all.

### 2. Surface legality — PASS

Forms used, each sanctioned: apostrophe comments (LD-A3, ABA-02/18); `CONTRACT
FamilyMarloweZeroCouponBondVariant` + `TARGET PlutusV3` (fixture:1-2, ABA-03 locked
spelling); `VALIDATOR ZeroCouponBondVariant` + indented `SPENDING CONTEXT Ctx`
(fixture:5-6, ABA-04); `SELECT CASE REDEEMER` / `CASE Lend` / `CASE Repay` / `CASE
ELSE` / `END SELECT` (LD-A4 supplemental form, ABA-12); `REJECT "…"` with quoted
messages (ABA-06); `END VALIDATOR` / `END CONTRACT` (fixture:14-15). No USES and no
DIM — permitted by the ABA-01 skeleton (`USES*`) and identical to the CU-142
precedent shape. No invented syntax, no WITH nesting, no MATCH, no pre-lock
builtins, no cross-language leakage, no embedded UPLC (A3/A7). Route behavior was
not the legality test, per the ask.

### 3. Idiomaticity — PASS (one minor note = F-2)

Naming and layout follow the fixture and the accepted precedents: Family-prefixed
PascalCase contract name, one PascalCase validator name, short `Ctx`,
PascalCase CASE labels (Lend/Repay — CU-212 endpoint-renaming precedent, accurately
cited), REJECT messages in the CU-017 "<leg> cannot be verified" / canonical
"unsupported redeemer" pattern, four-space indent per level, one statement per line,
rationale comments per arm. The provenance comment block is long but matches the
CU-142/CU-169 house pattern for Marlowe model-translation rows (policy-owed legs
documented per arm). F-2 is the only idiomaticity slip and is cosmetic.

### 4. Honesty — PASS

Audited every testable SOURCE.md/LIMITATIONS.md claim: the SOURCE.md adabasic
purpose summary matches the artifact's actual shape (two fail-closed arms + CASE
ELSE, gaps in provenance comments, net-acceptance statement — all confirmed by
reading the artifact); the LIMITATIONS adabasic entries (fail-closed legs with
Semantics.hs anchors, timeout gates documented-not-coded, no USES/DIM with CU-142
precedent, ABA-24(3) not triggered) all check out against the artifact and the
pinned sources; the lane-uncertainty hedges ("creation time + 240 s is the loader's
documented semantics, not an executed observation") are accurate and appropriately
 scoped. No overstated fidelity, no missing limitation for any policy-bearing leg,
 no fake verification data — the VERIFICATION.md parse claim reproduces exactly
 (see class 6). F-1 is a class-5 recording inaccuracy, not a verification-strength
 overstatement; F-3 is staleness, not fabrication.

### 5. License/provenance — FAIL (F-1)

All A1 fields present and correct: unit-id, corpus-row CC-0183, repo, pin
99f432d8…, path, source-sha256 (verified), license Apache-2.0 (matches
W6-selection.md:41), base-commit 2c2700dcc… (matches campaign base), date
2026-09-30, lane `w6-cu-0183-adabasic` (ABA-24(2) unit-based wave convention,
same shape as CU-169's `w6-cu-0169-adabasic`), reviewer `queued` — correct for a
first-round artifact (this unit has no earlier review round). The one defect is the
purpose key's misstatement of the dropped role-payout boundary (F-1). Apache-2.0 is
a permissive license; no GPL/AGPL hygiene issue (A8).

### 6. Parse evidence — PASS

VERIFICATION.md (adabasic section) records command
`dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`),
exit 1, mechanical state `parse-rejected-route-prelock`, and first diagnostic
`…CU-183-marlowe-example-zero-coupon-bond-variant.abas:127:1: [ABAS-E210`. I
reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.abas
…CU-183-marlowe-example-zero-coupon-bond-variant.abas:127:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Line 127 is `TARGET PlutusV3` — the locked-fixture spelling (fixture:2). Control:
the same binary rejects the locked fixture itself with the identical diagnostic
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET
requires a dotted target name`, exit 1), so the rejection is the pre-lock route
rejecting the locked surface, the A6 evidence pattern — not an unsanctioned
construct.

### A6 determination

`a6_confirmed: true` — (a) every locked-surface form the artifact uses is
fixture/Phase-8/style-guide sanctioned (class 2 above), and (b) the parse failure is
reproduced by me and logged in VERIFICATION.md. Per the verdict law, once the F-1
revision lands this cell is on the accepted-pending-route path (route rejects the
locked surface).

---

## Checks run (all this session, read-only)

1. `shasum -a 256` artifact → `8fa52f75918b506fe8c6d159868b3e12a1ee6290abf18740099c48e3b68aad0e` (matches ask).
2. `shasum -a 256` corpus source → `0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f` (matches row pin); read the yaml in full (204 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin); read the fixture.
4. Read the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full; read the
   rubric and `sections/adabasic.md` (incl. v1.1 ABA-21..24) in full.
5. Read precedents CU-017, CU-142, CU-212 `.abas` in full and the CU-169 `.abas`
   header/body; confirmed shape, posture, and convention consistency.
6. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `:127:1 [ABAS-E2101]` (A5/A6 reproduction), plus the same command on the locked
   fixture → exit 1, `:2:1 [ABAS-E2101]` (route-rejects-locked-surface control).
7. Verified every Marlowe citation at the pin with grep -n / sed reads:
   Semantics.hs :576,:594,:599,:620,:627,:684,:720,:733;
   ParametrizedMarloweJSON.hs :152,:156,:164,:210; CLI Types.hs :660,:672-674;
   Semantics/Types.hs :895; ZeroCouponBond.hs :28; Scripts.hs :12-14;
   response-to-audit-report.md (rolePayoutValidator typing);
   Run.hs withdrawFunds :846-871 — basis of F-1.
8. Verified the sibling zero-coupon-bond.yaml sha and structure (`source:` 33,
   `when:` 34, ends 83) — basis of F-2; verified the artifact's own-file citations
   (:36-87 etc.) against the full read.
9. `git ls-files` + `git log --oneline` on CU-169/175/183 artifacts → all committed
   in `7f29d5d56` — basis of F-3; confirmed `waves/W6-selection.md:41` carries
   CC-0183.
10. Read the CU-169 adabasic r1 REVIEW.md (sibling dossier) for precedent
    consistency; its F-1 was independently re-derived here from the pinned sources,
    not copied.

## What I did NOT check

- The other four CU-183 language cells (cabol/pascard/karda/cardalog) were not
  reviewed beyond their SOURCE.md purpose quotes; cross-language subject consistency
  was judged from those quotes only (this review is the adabasic cell).
- The "each lane re-verified independently (5/5 provenance_ok)" claim in SOURCE.md
  was not testable beyond the two hashes I verified myself.
- No FC01 drift gate re-run (`scripts/test/family/check_locked_fc01_sources.py`) —
  not named by this ask; the fixture hash was verified directly instead.
- The parser reports only its first diagnostic, so forms after `.abas:127` were
  never mechanically parsed; their sanction rests on the document review in class 2
  (consistent with the ask's A6 rule and the CU-169 r1 handling).
- dune build / make were not run (per instruction); the prebuilt
  `_build/install/default/bin/adabasic` binary (symlink to
  `src/adabasic/adabasic_main.exe`, dated Sep 29) was used as-is. The corpus repo
  was read, never executed; no writes outside this dossier.
