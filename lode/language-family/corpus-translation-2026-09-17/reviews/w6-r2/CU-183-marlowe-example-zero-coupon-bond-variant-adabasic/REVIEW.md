# REVIEW — CU-183-marlowe-example-zero-coupon-bond-variant × adabasic (W6 round 2 — FINAL)

- **Verdict: ACCEPT** (accepted-pending-route per rubric §5 / plan A6: `a6_confirmed: true`
  and the pre-lock route rejects the locked surface). Zero blocking findings in all six
  rubric classes; two non-blocking controller-action notes below.
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (class 2 below), and the parse failure is
  reproduced by me this session (class 6 below) and recorded in VERIFICATION.md.
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md); date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6
  review round 2, the final revise round (campaign plan T-21/L-5).
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.abas`
  (sha256 `6f3db6f91a1cab26028340ca4ca0382dd128ab2b3f7d560c8b6d4563b4d7c2b0`, verified
  this session — matches the ask).
- Corpus row: CC-0183, Marlowe example — Zero-coupon bond variant, category
  Zero-coupon bond, Apache-2.0 (per the ask; corroborated at
  `waves/W6-selection.md:41` — `| 183 | CU-183-marlowe-example-zero-coupon-bond-variant
  | CC-0183 zero-coupon bond variant | Apache-2.0 |`).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2). Bias control honored: the controller-assembled SOURCE.md and
  LIMITATIONS.md claims were audited against reality and none credited as proof; the
  round-1 dossier was used only for its exact corrections, then the artifact was scored
  afresh.

---

## Round-1 corrections — verification on the current bytes

Round-1 dossier: `reviews/w6-r1/CU-183-marlowe-example-zero-coupon-bond-variant-adabasic/REVIEW.md`
(verdict REVISE; one blocking class-5 finding F-1, one cosmetic F-2, one controller note
F-3). The artifact hash changed `8fa52f75…` → `6f3db6f9…` via commit `a7cf7f6bd`
("campaign(w6): revise r1 applied (13/13 lanes)…"); `git show a7cf7f6bd -- <unit>` read
this session confirms the revision content. Verdict per correction:

1. **F-1 correction 1 (`.abas:8` purpose key) — applied-exactly.** Current line 8 reads
   `' purpose: Marlowe contract (input application is the Marlowe spending boundary;
   built as spending; the role-payout redemption boundary is a second spending validator
   (the role-payout script) and the role-token mint is minting -- both recorded gaps)` —
   word-for-word the r1-prescribed replacement.
2. **F-1 correction 2 (`.abas:61-66`) — applied-exactly.** Current lines 61-66 carry the
   r1-prescribed wording verbatim: "run on the separate role-payout spending validator
   (role token required in valueSpent; withdrawn by spending the payout UTxO -- Run.hs
   withdrawFunds) and are a recorded second-script gap (ABA-20: no value access, no
   pair-datum schema), as is the role-token mint (:21-27)". I independently verified the
   factual content at the pin this session: `Run.hs withdrawFunds` :845-872 queries UTxOs
   at the role validator address and `spend = buildPayFromScript roleScript (Just
   roleDatum) roleRedeemer . fst <$> utxos`; `response-to-audit-report.md:2083-2090`
   shows `mkRolePayoutValidator (currency, role) _ ctx = Val.singleton currency role 1
   \`Val.leq\` valueSpent (scriptContextTxInfo ctx)` typed by `mkUntypedValidator
   @(CurrencySymbol, TokenName) @()` — a spending validator, not a reward script.
3. **F-1 correction 3 (`LIMITATIONS.md:37`, controller-owned) — applied-exactly in
   substance.** The landed bullet states the payout redemption "is a spending boundary on
   a second script … whose legs are inexpressible (ABA-08/ABA-20), not a
   rewarding-purpose boundary; the role-token mint (:21-27) is the one true purpose gap
   (minting)" — exactly the r1-prescribed semantics, as a faithful expansion of the r1
   sketch.
4. **F-2 correction (`.abas:29` sibling citation span) — applied-exactly.** Current line
   29 cites `zero-coupon-bond.yaml:34-83`; I verified the span myself in the pinned
   sibling file: `when:` at line 34, outer `timeout_continuation: close` at line 83.
5. **F-3 (`LIMITATIONS.md:41` stale sibling-status claim; r1 required no artifact
   change) — applied-with-deviation.** The controller reconciled the sentence (commit
   `a7cf7f6bd`), removing the staleness — but the replacement claim itself is partially
   inaccurate; see finding R2-1 below. Non-blocking.

The revision is comment/metadata-only: `git show a7cf7f6bd` touches only the three
comment regions and LIMITATIONS.md; the code body (lines 128-169) is byte-identical in
shape to the r1-reviewed body (same validators/arms/messages), and I re-reviewed the whole
current file fresh regardless.

---

## Findings (round 2)

### R2-1 (controller-action, non-blocking) — LIMITATIONS.md:41 reconciliation misstates CU-169's round-1 verdict as ACCEPT

`LIMITATIONS.md:41` now reads "W6 Marlowe siblings (CU-169/175, my structural precedents)
were reviewed in W6 round 1 (both ACCEPT)" (repeated inside the controller-reconciliation
parenthetical). Reality, verified this session from the dossiers themselves:

- `reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-adabasic/REVIEW.md:3` —
  "**Verdict: REVISE** (one class-5 finding…)" — the same 'rewarding' mislabel as this
  unit's F-1. CU-169-adabasic's ACCEPT is round 2
  (`reviews/w6-r2/CU-169-marlowe-example-zero-coupon-bond-adabasic/REVIEW.md` — "Verdict:
  ACCEPT (accepted-pending-route…)"), not round 1.
- CU-169 unit-wide r1 was mixed: cabol r1 `VERDICT: ACCEPT`, cardalog r1 `**Verdict:
  ACCEPT**`, adabasic/karda/pascard r1 REVISE. CU-175's five r1 cells were indeed all
  ACCEPT (adabasic `**VERDICT: ACCEPT**` :3, cabol :3, cardalog, karda, pascard :1/:3).

So "(both ACCEPT)" in round 1 is wrong for CU-169 under either the adabasic-cell or the
unit-wide reading. This is a controller-voice bookkeeping slip in the
controller-assembled LIMITATIONS.md about sibling review history — it is not an artifact
claim, does not touch this artifact's policy, fidelity, or verification strength, and
overstates nothing about the artifact itself (class 4's REJECT bar: overstated fidelity,
missing limitations, fake verification data — none applies). It matches the r1 F-3
category (same paragraph, sibling-status inaccuracy, "recorded for the controller's
attention; no artifact change required"), and the campaign has an established
post-acceptance correction mechanism for exactly this class of note (the CU-130-karda
controller_fix precedent named in commit `a7cf7f6bd`, and this unit's own cardalog
records-correction bullet at `LIMITATIONS.md:63`). Correction for the controller:
reword to "CU-175 r1 ACCEPT (all five cells); CU-169 r1 mixed (cabol/cardalog ACCEPT,
adabasic/karda/pascard REVISE — the adabasic cell's ACCEPT is round 2)". Non-blocking;
does not gate this verdict.

### R2-2 (note, anticipated by the ask) — VERIFICATION.md adabasic diagnostic carries the pre-revision line number

`VERIFICATION.md` (adabasic section, :28) records first diagnostic
`…CU-183-…abas:127:1: [ABAS-E210`. The revision's comment growth moved `TARGET PlutusV3`
from line 127 to line 129. The ask explicitly anticipates comment-only line shifts and
directs judging the state, not the stale number. State verified: my own run this session
(see class 6) reproduces exit 1 with the identical diagnostic code and position semantics
(`:129:1: [ABAS-E2101] TARGET requires a dotted target name`) — same mechanical state
`parse-rejected-route-prelock`, same first-failing construct. No action required beyond
the controller's usual digest/diagnostic refresh at acceptance (the campaign re-gates
diagnostics per `a7cf7f6bd`'s message).

### No blocking findings

All six rubric classes pass; see the class-by-class section. Fidelity, surface legality,
honesty (artifact claims), license/provenance, and parse evidence each verified with
fresh evidence below.

---

## Class-by-class result (scored afresh on the current bytes)

### 1. Fidelity — PASS

Read the pinned source yaml in full (204 lines;
`marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml`, sha256
`0c35e640…dec1f` verified against the row pin). Every policy-bearing element traceable:

- Contract literals: principal `50000000` (yaml:40), repayment `add: 50000000 and:
  3000000` (yaml:61-63, 70-72) — documented at `.abas:32-39` and in the Lend/Repay arm
  comments (`.abas:139-151`); Ada-as-empty-token spellings (yaml:41-43, 48-50, 64-66,
  73-75) noted at `.abas:25-26`; role names LenderRoleToken/BorrowerRoleToken throughout
  (yaml:39,45,52,55,60,68,77,80 ↔ `.abas:32-38, 139-153`).
- Branch structure: the When/Pay/When/Pay/Close tree (yaml:36-87) described arm by arm
  (`.abas:28-39`): deposit case :37-45, pay :46-55, inner deposit :58-68, repay pay
  :69-80, close :81, both `timeout_continuation: close` :84/:87 — all verified against
  the yaml lines.
- The variant's defining feature — both fences `relative: 240` (yaml:82-83, 85-86) and
  the delayed-timeout lifecycle (ShouldFail :162-170, Sleep 240 :175, empty-input close
  :179-186) — documented in depth (`.abas:41-55`, `:107-112`, `:157-165`), with the CASE
  ELSE bucket explicitly covering the timeout-close refund leg the test actually drives.
- No silent simplification: reject-all posture is ABA-22 rung b in the CU-017/CU-142
  precedent shape (one REJECT message per inexpressible leg: `.abas:148,158,166`), the
  two partially-expressible legs (signer membership, ValidityStart < fence) argued
  explicitly as documented-not-dead-REQUIRE (`.abas:93-104`), and the net acceptance
  relation stated and true ("strictly stronger than the source — it accepts nothing",
  `.abas:116-126`; the body confirms — all three arms REJECT unconditionally).
- Purpose not swapped: the spending stand-in subject choice is disclosed per
  ABA-23/W6-instruction (`.abas:57-66`), with the second-script gap and the role-token
  mint recorded accurately post-F-1.
- W6 track fidelity judged against the pinned Marlowe V1 semantics as instructed: every
  semantics citation in the artifact's records verified by line at the pin this session —
  `Core/V1/Semantics.hs` giveMoney :576-581, Close/refundOne :594-598, Pay :599, When
  with `timeout <= startTime` reducing to the continuation :620-630 (the strictly-before
  fence reading is faithful), applyAction IDeposit exact-match :684-688, applyCases →
  ApplyNoMatchError :720-733; `ParametrizedMarloweJSON.hs` rewriteTimeouts :151-152 with
  the `{"relative", A.Number}` rewrite :156-158, RelativeTimeout string twin :160-166,
  rewriteParametrizedMarloweJSON threading one `Now` :210-222; CLI `Types.hs` "relative …
  expect seconds" :660-663 and someTimeoutToMilliseconds :670-679;
  `Core/V1/Semantics/Types.hs:898` `"timeout" .= getPOSIXTime timeout`;
  `ZeroCouponBond.hs` builder :26-37.

### 2. Surface legality — PASS

Forms used, each sanctioned: apostrophe comments (LD-A3, ABA-02/18); `CONTRACT
FamilyMarloweZeroCouponBondVariant` + `TARGET PlutusV3` (fixture:1-2, ABA-03 locked
spelling); `VALIDATOR ZeroCouponBondVariant` + indented `SPENDING CONTEXT Ctx`
(fixture:5-6, ABA-04); `SELECT CASE REDEEMER` / `CASE Lend` / `CASE Repay` / `CASE ELSE`
/ `END SELECT` (ABA-12; Phase 8 authority independently grepped this session — "SELECT
CASE, ACCEPT, and REJECT" appears verbatim in `PHASE8-DESIGN-ACTIONS.html`); `REJECT "…"`
with quoted messages (ABA-06); `END VALIDATOR` / `END CONTRACT` (fixture:14-15). No USES
and no DIM — permitted by the ABA-01 skeleton (`USES*`) and the documented CU-142
no-datum-read precedent; nothing reads `Ctx.` projections at all, so no ABA-08 exposure.
No invented syntax, no WITH nesting, no MATCH, no pre-lock builtins, no cross-language
leakage, no embedded UPLC (A3/A7). Route behavior was not the legality test; the
pre-lock rejection is the A6 evidence pattern (class 6).

### 3. Idiomaticity — PASS

Naming and layout follow the fixture and accepted precedents: Family-prefixed PascalCase
contract name, one PascalCase validator, short `Ctx`, PascalCase CASE labels
(Lend/Repay — the CU-212 endpoint-renaming precedent, accurately cited at `.abas:106-109`),
REJECT messages in the CU-017 "<leg> cannot be verified" / canonical "unsupported
redeemer" pattern, four-space indent per level (SELECT CASE at 4, CASE labels at 8, REJECT
at 12), one statement per line, rationale comments per arm. The long provenance block
matches the CU-142/CU-169 house pattern for W6 Marlowe model-translation rows. The r1
cosmetic slip (F-2 sibling span) is fixed and re-verified. No non-idiomatic-but-legal
constructs remain to flag.

### 4. Honesty — PASS (artifact claims all verified; one controller-voice LIMITATIONS note = R2-1)

Audited every testable SOURCE.md/LIMITATIONS.md adabasic claim and every testable
artifact-comment claim against reality:

- SOURCE.md adabasic purpose summary (:32) matches the artifact's actual shape (two
  fail-closed SELECT CASE arms + CASE ELSE, provenance-comment gap disclosure,
  net-acceptance statement — confirmed by reading the artifact).
- LIMITATIONS.md adabasic (:34-39): parse-not-run-by-lane (correct — the controller's
  run is the mechanical gate, and I performed it); fail-closed legs with Semantics.hs
  anchors (verified by line, above); timeout gates documented-not-coded with LD-A3/ABA-20/
  ABA-16 grounding (matches style guide: only `Ctx.Signers`/`Ctx.ValidityStart` exposed,
  no interval spelling, no constant-literal spelling); the corrected second-script
  role-payout entry (verified against Run.hs/audit-report/Scripts.hs at the pin);
  no-USES/DIM rationale (CU-142 precedent, ABA-24(3) not triggered — true, no leg reads
  a datum).
- The lane-uncertainty hedges ("creation time + 240 s is the loader's documented
  semantics, not an executed observation") are accurate and correctly scoped —
  rewriteTimeouts/someTimeoutToMilliseconds were both read by me and resolve relative
  timeouts against a wall-clock Now at materialization.
- No overstated fidelity, no missing limitation for any policy-bearing leg, no fake
  verification data. R2-1 is a sibling-review-history bookkeeping slip in a
  controller-voice parenthetical — it is not an artifact honesty defect and does not
  reach the class-4 REJECT bar.

### 5. License/provenance — PASS

All A1 fields present and correct in the artifact header (`.abas:1-12`) and SOURCE.md:
unit-id, corpus-row CC-0183, repo marlowe-lang/marlowe-cardano, pin 99f432d8…, source
path, source-sha256 (verified this session), license Apache-2.0 (matches
`waves/W6-selection.md:41`), base-commit 2c2700dcc… (matches the campaign base),
date 2026-09-30, lane `w6-cu-0183-adabasic` (ABA-24(2) unit-based convention, same
shape as CU-169's `w6-cu-0169-adabasic`), reviewer `queued` — correct per the ask for
this round (the controller fills it at acceptance; ABA-24(1)). The purpose key — the one
field r1 failed — is now accurate (F-1 correction verified above). Apache-2.0 is
permissive; no GPL/AGPL hygiene issue (A8). Unit files all git-tracked
(`git ls-files` this session).

### 6. Parse evidence — PASS

VERIFICATION.md (adabasic section :25-28) records command `dune exec adabasic -- parse
<artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `[ABAS-E210` (at the pre-revision line
127 — the anticipated comment-shift, R2-2). I reproduced the gate myself from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.abas
…CU-183-marlowe-example-zero-coupon-bond-variant.abas:129:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Line 129 is `TARGET PlutusV3` — the locked-fixture spelling (fixture:2). Control: the
same binary rejects the locked fixture itself with the identical diagnostic
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
dotted target name`, exit 1) — the rejection is the pre-lock route rejecting the locked
surface, the A6 evidence pattern, not an unsanctioned construct.

### A6 determination

`a6_confirmed: true` — (a) every locked-surface form the artifact uses is
fixture/Phase-8/style-guide sanctioned (class 2), and (b) the parse failure is reproduced
by me this session and logged in VERIFICATION.md (class 6). Per the verdict law the cell
is recorded **accepted-pending-route** (the route rejects the locked surface). FINAL at
this round per L-5.

---

## Checks run (all this session, read-only; no builds, no corpus execution)

1. `shasum -a 256` artifact → `6f3db6f91a1cab26028340ca4ca0382dd128ab2b3f7d560c8b6d4563b4d7c2b0`
   (matches ask).
2. `shasum -a 256` corpus source yaml → `0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f`
   (matches row pin); read the yaml in full (204 lines) and checked every artifact
   citation against it.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
   (matches the style-guide pin); read the fixture in full.
4. Read in full: the artifact (169 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   the rubric, `sections/adabasic.md` (incl. v1.1 ABA-21..24), and the r1 dossier.
5. `_build/install/default/bin/adabasic parse <artifact>` from the repo root → exit 1,
   `:129:1: [ABAS-E2101]` (A5/A6 reproduction); same command on the locked fixture →
   exit 1, `:2:1: [ABAS-E2101]` (route-rejects-locked-surface control).
6. `git show a7cf7f6bd -- <unit .abas + LIMITATIONS.md>` — the revision diff underlying
   corrections_verified; `git log --oneline -- <unit>` → authored in `7f29d5d56`,
   revised in `a7cf7f6bd`; `git ls-files <unit>` → all eight unit files tracked.
7. Pinned-repo citation verification (sed/grep at 99f432d8ef9d):
   `Core/V1/Semantics.hs` :575-581 (giveMoney), :593-600 (Close/refundOne/Pay),
   :618-631 (When / timeout <= startTime), :683-695 (applyAction IDeposit exact match),
   :719-734 (applyCases → ApplyNoMatchError); `ParametrizedMarloweJSON.hs` :150-166,
   :208-224; CLI `Types.hs` :658-680; `Core/V1/Semantics/Types.hs:898`;
   `ZeroCouponBond.hs` :26-37; `Scripts.hs` :10-16 (payoutValidator V2);
   `Run.hs` withdrawFunds :845-872; `response-to-audit-report.md` :2075-2090
   (mkRolePayoutValidator valueSpent check + mkUntypedValidator typing).
8. Sibling span check: `sed -n '33,36p;83p' zero-coupon-bond.yaml` at the pin →
   `source:` 33, `when:` 34, outer `timeout_continuation: close` 83 — F-2 fix correct.
9. Sibling-verdict audit for R2-1: verdict lines grepped from
   `reviews/w6-r1/CU-169-*` (adabasic REVISE :3, cabol ACCEPT, cardalog ACCEPT, karda
   REVISE, pascard REVISE), `reviews/w6-r1/CU-175-*` (all five ACCEPT),
   `reviews/w6-r2/CU-169-…-adabasic/REVIEW.md` (ACCEPT).
10. `grep` PHASE8-DESIGN-ACTIONS.html → "SELECT CASE, ACCEPT, and REJECT" (LD-A4
    sanction); `ls examples/family/contracts/` → FC00–FC07 all present;
    `waves/W6-selection.md:41` carries row 183 / Apache-2.0.

## What I did NOT check

- The other four CU-183 language cells (cabol/pascard/karda/cardalog) were not reviewed
  beyond the SOURCE.md purpose quotes; cross-language subject consistency was judged
  from those quotes only (this review is the adabasic cell).
- The "each lane re-verified independently (5/5 provenance_ok)" claim in SOURCE.md was
  not testable beyond the hashes I verified myself.
- No FC01 drift gate re-run (`scripts/test/family/check_locked_fc01_sources.py`) — not
  named by this ask; the fixture hash was verified directly instead.
- The parser reports only its first diagnostic, so forms after `.abas:129` were never
  mechanically parsed; their sanction rests on the document review in class 2 (per the
  ask's A6 rule and the r1 handling).
- `coverage.jsonl` was not found under `lode/language-family/corpus-translation-2026-09-17/`
  (find returned nothing); the lane-id convention was corroborated via ABA-24(2) and the
  CU-169 sibling shape instead. No ledger was read or written beyond the dossier
  verdict lines quoted for R2-1.
- dune build / make were not run (per instruction); the prebuilt
  `_build/install/default/bin/adabasic` was used as-is. The corpus repo was read, never
  executed; no writes outside this dossier.
