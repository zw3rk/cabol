# REVIEW — CU-182-marlowe-example-financial-swap × adabasic (W6 round 2, FINAL)

**VERDICT: ACCEPT** (recorded accepted-pending-route; a6_confirmed = true).
Post-acceptance controller-fix verification round: the fix is exactly as
described, comment-only, factually correct against the pinned sources, and the
artifact scores zero blocking findings in all six rubric classes judged afresh.
Final at this round per L-5.

- **Unit:** CU-182-marlowe-example-financial-swap (corpus row CC-0182, category
  Financial swap, license Apache-2.0)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.abas`
  (sha256 `212445213db25d9289184e2fed7cbe21b6652f2d0f0b9b2abef818a971346351`,
  verified this session — the post-fix bytes)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 review round 2 (campaign plan T-21/L-5).
- **a6_confirmed: true** — (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (checked form-by-form, class 2 below);
  (b) the parse failure was reproduced by me this session (exit 1, diagnostic
  below) and is logged in VERIFICATION.md and the ledger.

## Corrections verified (the post-acceptance controller fix)

The r1 review of this cell returned ACCEPT but missed the family-wide
role-payout mislabel that four sibling r1 reviews caught (CU-169/171/172/183
were REVISEd on it). The controller then fixed this artifact post-acceptance
with the sibling-prescribed wording. I verified every dimension independently:

1. **The fix is exactly as described and comment-only.**
   `git diff 7f29d5d56 a7cf7f6bd -- <artifact>` shows exactly two hunks, both
   entirely inside apostrophe-comment lines: the purpose header
   (`…the role-payout redemption boundary is rewarding and a recorded gap` →
   `…is a second spending validator (the role-payout script) and a recorded
   gap`) and the banner paragraph (old "run on the rewarding role-payout
   validator… non-spending-purpose gap" → new separate-spending-validator
   wording). No code form (lines 120-164) was touched.
   `git diff --stat` for the unit shows only the `.abas` (10 lines) and
   `LIMITATIONS.md` (1 adabasic bullet) changed; SOURCE.md/VERIFICATION.md
   untouched.
2. **Chain of custody intact.** `git show 7f29d5d56:<artifact> | shasum -a 256`
   → `99ddd1e20086530467df93577ee1de3ce9c0d9b944bba60b6360849ae60e6637`,
   exactly the hash the r1 review recorded; the on-disk post-fix bytes hash to
   the ask's `2124452…351`. The reviewed delta is precisely the fix.
3. **The corrected wording is the reviewer-prescribed one.** It matches the
   CU-172 r1 prescriptions verbatim (prescription 1 word-for-word;
   prescription 2 differing only in dash spelling and "per Run.hs
   withdrawFunds"; prescription 3's substance in LIMITATIONS). The corrected
   purpose line is byte-identical to the revised sibling CU-172's current
   purpose line (compared this session), which was ACCEPTed at r2 —
   family-wide consistency holds.
4. **The correction is factually right against the pinned sources (read by me
   this session at 99f432d8ef9d):**
   - `marlowe/src/Language/Marlowe/Scripts.hs:12-13` declares
     `payoutValidator` loading `scripts/marlowe-rolepayout.plutus` — a second,
     separate script from `marloweValidator` (:9-10).
   - The validator body at the pin (`marlowe/test/response-to-audit-report.md`
     :2074-2091): `mkRolePayoutValidator (currency, role) _ ctx =
     Val.singleton currency role 1 \`Val.leq\` valueSpent
     (scriptContextTxInfo ctx)` — role token required in `valueSpent`, datum
     the `(CurrencySymbol, TokenName)` pair, typed via `mkTypedValidator`
     (a spending validator).
   - `marlowe-cli/src/Language/Marlowe/CLI/Run.hs:814-893` `withdrawFunds`:
     builds the role token from `mtRolesCurrency` + roleName (:849-850), queries
     UTxOs at the role validator's address (:863-870), and
     `spend = buildPayFromScript roleScript (Just roleDatum) roleRedeemer …`
     (:871) — the Withdraw operations redeem by **spending the payout UTxOs
     through the role script**, exactly what the corrected wording says.
5. **The ledger records it.** The coverage.jsonl adabasic row carries
   `controller_fix` ("…pinned Scripts.hs payoutValidator is a second SPENDING
   validator, not rewarding…comment-only; r2 focused confirmation queued"), and
   its `artifact_sha256` (2124452…) and `diagnostic` (:121:1) are refreshed to
   the post-fix values, matching my own measurements.
6. **Policy preservation.** The lane's expressed policy (reject-all fail-closed
   stand-in, one message per inexpressible leg, gaps recorded, purpose
   selection per the W6 rule) is unchanged; the edit corrects a factual label
   in the disclosure and masks nothing — the mislabel previously *understated*
   accuracy ("rewarding"); the fix states the true boundary class.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `2124452…351` (matches the ask) and on
   the pinned corpus source → `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b`
   (matches the corpus row's expected sha).
2. `_build/install/default/bin/adabasic parse <artifact>` → exit **1**,
   diagnostic `<path>.abas:121:1: [ABAS-E2101] TARGET requires a dotted target
   name` — same code/message as VERIFICATION.md's recorded gate; the recorded
   `:119:1` is the pre-fix line number, shifted +2 by the comment-only fix
   (banner hunk net +2 lines), which this round's instruction pre-declares
   expected. Judged per instruction on the state, not the stale number.
3. Read the pinned source YAML in full (186 lines) and checked every line
   citation the artifact makes: mint :21-27; wallet/fund :7-19; Initialize
   :31-35, contract :36-89 (outer When :36-48 incl. 1000000×30 :40-42 and
   empty-token :43-45; inner When :49-61 incl. 1000000×25 :53-55; pays
   :62-73/:74-84; close :85; timeouts 1961123625000 :86 and 1929587625000 :88
   with close continuations :87/:89); AutoRun :91/:126/:153; Prepare deposits
   :111-124/:138-151; Withdraws :165/:177; CheckBalance :95-185. All exact.
4. Verified all eight Semantics.hs citations line-exact at the pin
   (`sed -n '570,635p;680,700p;725,740p;788,796p'`): giveMoney :576-581;
   Close→refundOne :594-598; Pay reduction :599-616; When-timeout :620-630
   (`timeout <= startTime` → continuation, i.e. live only while strictly
   before — the artifact's strictly-before reading is correctly derived);
   applyAction IDeposit exact accId/party/tok/amount match :684-694;
   applyCases no-match :733; applyInput :736-738; ApplyNoMatchError →
   ApplyAllNoMatchError at **:793** (the artifact's :793-not-:791 correction is
   right; :791 is the warnings line).
5. Pinned-source reads for the fix verification (Scripts.hs full;
   Run.hs :814-893; response-to-audit-report.md :2070-2095) — see above.
6. Git archaeology: `git log --oneline -- <unit>` (7f29d5d56 author,
   a7cf7f6bd "revise r1 applied + controller fix of 3 r1-accepted cells");
   diffs and pre-fix hash as in corrections 1-2; working tree clean for the
   unit (no uncommitted edits).
7. Twin-row verification: `units.jsonl` rows 111 (CC-0172) and 115 (CC-0182)
   both pin path `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`
   @99f432d8ef9d, sha `01153ef6…2095b`; row 115 records license Apache-2.0
   (LICENSE+NOTICE) — the banner's shared-fixture note and header license are
   accurate.
8. Ledger records: coverage.jsonl adabasic row (state accepted-pending-route,
   post-fix sha/diagnostic, controller_fix field); review-log.jsonl r1 entry
   `w6-r1-CU-182-…-adabasic` (ACCEPT, GLM-5.3, dossier path, resolution
   accepted-pending-route).
9. Sibling comparison: CU-172 r1 REVIEW.md prescribed corrections (read);
   CU-172 current `.abas` purpose line byte-identical to this artifact's;
   CU-172 r2 REVIEW.md verdict ACCEPT with the same wording family.
10. Style authorities read: `sections/adabasic.md` (ABA-01..24) and the locked
    fixture `test/family/locked_fc01/family_vesting_claim.abas` (full, 15
    lines). Code region of the artifact is 16 non-comment lines — every one
    checked against fixture/authority/guide (class 2 below).
11. Line-length profile (`awk length>72`): pre-fix 5 lines, post-fix 8 lines
    over col 72 — all comment/header lines, max 211 (the corrected purpose
    line). The LIMITATIONS "seven lines" note is the **cabol** lane's note
    about the `.cabol` artifact, not an adabasic claim — no mismatch.

## Class 1 — Fidelity (blocking): PASS, no findings

The on-chain subject is the Marlowe contract embedded in the YAML Initialize
block (:36-89). Every policy-bearing literal is carried exactly and
traceably: 1000000×30 and 1000000×25 (banner :27-31, arms :126-129/:141-143),
both timeouts with correct stage assignment (:29/:32, :88/:86, :135-136/:144),
both pay directions and amounts (:33-35, :144-148), close and both timeout
continuations (:35-36, :148-149), empty-token ADA identity (:23-24), and
deposit-before-pay atomicity (:36-37) — each verified against the yaml I read
in full (check 3). The source-accepted classes are enumerated honestly in the
net-acceptance statement (:109-118): the artifact accepts nothing, strictly
stronger, must not be deployed in the source's place.

Purpose selection follows the W6 rule: the Marlowe input-application boundary
is rendered SPENDING (header :8, banner :46-49); the role-payout redemption is
now correctly recorded as a second spending validator gap (header :8, banner
:50-55, LIMITATIONS adabasic bullet 1) and the role-token mint as the one
minting-purpose gap (banner :55, bullet 2) — the recording is judged, and it
is now complete **and accurate** post-fix. Unrendered legs all recorded, none
silent: role-token authorization declined as a Ctx.Signers swap with the
FAM-2/ABA-16/CU-146 no-invented-identity rule (banner :70-77, bullet 3);
amounts/token/pays/refunds/continuation (banner :77-82, bullet 4); timeout
fences documented-not-rendered with the correct strictly-before reading I
re-derived myself from Semantics.hs:620-630 (banner :82-92, bullet 5). Posture
is ABA-22 rung (b) fail-closed, one message per inexpressible leg.

## Class 2 — Surface legality (blocking): PASS, no findings

Every code form is sanctioned: `CONTRACT FamilyMarloweFinancialSwap` /
`TARGET PlutusV3` (fixture :1-2; ABA-01/03) / no USES (ABA-01's `USES*`;
accepted CU-142 no-USES precedent) / `VALIDATOR FinancialSwap` + indented
`SPENDING CONTEXT Ctx` (fixture :5-6; ABA-04) / `SELECT CASE REDEEMER` with
`CASE AdaDeposit` / `CASE OtherDeposit` / `CASE ELSE` / `END SELECT` (LD-A4
supplemental form; ABA-12) / quoted `REJECT` messages, the ELSE message being
the authority's own (ABA-06) / apostrophe comments (ABA-02/18) / explicit
termination on every path (ABA-05) / four-space indent ladder, one statement
per line (ABA-18). No `WITH`, `MATCH`, loops, `CONST`, invented context
fields, or cross-language fragments (ABA-19/20). The route rejection is the
locked-surface `TARGET PlutusV3` spelling hitting the pre-lock route's
dotted-name expectation — the A6-documented evidence class, not a defect.

## Class 3 — Idiomaticity (quality): PASS, one non-blocking note

Naming (`Family<Unit><Phrase>`, PascalCase validator and CASE labels, `Ctx`),
layout, and per-arm rationale-comment idiom match the locked fixture's idiom
and the accepted CU-142/CU-146 precedents; the CASE-label renaming from
unnamed Marlowe IDeposit inputs is disclosed with justification (banner
:94-99; CU-212 renaming precedent). Non-blocking note: 8 comment/header lines
exceed col 72 (the corrected purpose line is 211 chars). No adabasic rule pins
a column limit; no continuation is used (correct — `_` continuation is
pre-lock-only per ABA-20's table); the purpose line is byte-identical to the
r2-accepted CU-172 sibling's. Cosmetic only; not a REVISE trigger.

## Class 4 — Honesty (blocking): PASS, no findings

Every testable claim audited and confirmed by my own runs/reads: source sha256
(check 1); all yaml line citations (check 3); all eight Semantics.hs
citations including the :793-vs-:791 correction, which is itself right (check
4); the twin-row disclosure (check 7); the corrected role-payout wording's
three factual components against Scripts.hs / mkRolePayoutValidator /
Run.hs withdrawFunds (corrections 4); the parse gate reproduced with the
expected comment-shift renumbering (check 2); the net acceptance relation
consistent with the bytes (all three arms REJECT → accepts nothing);
"Parse check not run (lane law); controller verifies" accurate — the
controller's VERIFICATION.md record is what I reproduced. The LIMITATIONS
bullet's "(Post-acceptance controller fix 2026-09-30…)" annotation discloses
the fix rather than hiding it — the honest posture. Nothing is overstated;
the fix removed the one inaccuracy the r1 review missed.

## Class 5 — License/provenance (blocking): PASS, no findings

Header (:1-12) carries unit-id, corpus-row CC-0182, source-repo, source-commit,
source-path, source-sha256 (verified equal to the pinned file's actual hash),
license Apache-2.0 (matches the corpus row, permissive — no GPL/AGPL hygiene
issue), purpose, base-commit 2c2700dcc…, date 2026-09-30, lane
`w6-cu-0182-adabasic` (matches the ledger's lane field). Reviewer field
`queued` — correct for this round per the review instruction (r2 confirmation
was pending; the ledger, not the header, carries reviewer identity:
coverage.jsonl `reviewer` and review-log.jsonl both record GLM-5.3 / the r1
dossier). Key spelling and order match the accepted precedent family
(CU-017/CU-142/CU-146/CU-172); ABA-02's own note makes the keys campaign
metadata convention, not language syntax.

## Class 6 — Parse evidence (blocking): PASS, no findings

VERIFICATION.md (adabasic §) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line; my independent
run reproduced exit 1 and the identical diagnostic message/code at :121:1
(check 2). The recorded `:119:1` is the pre-fix line number; the +2 shift is
the mechanical consequence of the comment-only fix and was pre-declared
expected by this round's instruction, and the controller's refreshed ledger
row records the current `:121:1`. Data is present, the failure is logged and
reproduced — no class-6 defect.

## What I did NOT check

- I did not run `dune exec adabasic -- parse` via dune itself (no builds
  allowed in this review); I ran the installed
  `_build/install/default/bin/adabasic parse` directly — the same binary
  VERIFICATION.md says it used.
- I did not review the sibling-language artifacts of this unit (cabol,
  pascard, karda, cardalog) beyond the companion sections quoted in
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md; they are separate review cells.
- I did not verify the W6-selection provenance (waves/W6-selection.md) beyond
  the sha256/path/license fields I checked against units.jsonl and the pinned
  file.
- I did not check the open-swap-for-ada.yaml secondary fixture named in the
  row notes; it is not this unit's pinned source.
- I did not read the FC00-FC07 example files individually; I verified the
  artifact's forms against the locked fixture (read in full), the style
  guide's normative citations (ABA-01..24), and the LD-A4 authority content
  as quoted in the guide and the sibling r1/r2 review record.
- The `mkRolePayoutValidator` body was verified in the pinned repo's
  audit-response record (`marlowe/test/response-to-audit-report.md`), not a
  live `.hs` module — at this pin Scripts.hs loads the compiled
  `marlowe-rolepayout.plutus`; the audit record is part of the pinned tree
  and its `valueSpent` body corroborates the test-report description
  (`marlowe/test/test-report.md:49`) and the Run.hs spending behavior.
