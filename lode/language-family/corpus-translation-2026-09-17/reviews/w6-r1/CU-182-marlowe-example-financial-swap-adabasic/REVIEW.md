# Senior review — CU-182-marlowe-example-financial-swap × adabasic (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per A6 — every form is
authority-sanctioned and the pre-lock route rejection is reproduced and logged)

- **Unit:** CU-182-marlowe-example-financial-swap (corpus row CC-0182, category
  Financial swap, license Apache-2.0)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.abas`
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W6 round 1 (campaign plan T-21).
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned, and the parse failure is reproduced
  and logged (below).

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact → `99ddd1e20086530467df93577ee1de3ce9c0d9b944bba60b6360849ae60e6637` (matches the ask) and on the pinned corpus source → `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b` (matches the corpus row's expected sha).
2. `_build/install/default/bin/adabasic parse <artifact>` → exit **1**,
   diagnostic `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.abas:119:1: [ABAS-E2101] TARGET requires a dotted target name` — reproduces VERIFICATION.md's recorded gate exactly.
3. Read the pinned source YAML in full (`marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`, 186 lines) and mechanically spot-checked every yaml line citation the artifact makes (`sed -n '21,27p;36,40p;86p;88p;91p;111,115p;126p;138,142p;153p;165p;177p'`): all exact (:21-27 mint; :36 contract start; :86 inner timeout 1961123625000; :88 outer timeout 1929587625000; :91/:126/:153 AutoRun; :111-115/:138-142 the two Prepare deposits of 30000000/25000000; :165/:177 Withdraws). The remaining citations (:7-19, :37-48, :50-61, :53-55, :40-42, :56-58, :62-73, :65-67, :74-84, :77-79, :85, :87, :89, :95-185, :3-185) were verified against the full read; all match.
4. Read the cited Semantics.hs ranges in the pinned snapshot (`marlowe/src/Language/Marlowe/Core/V1/Semantics.hs` @99f432d8ef9d): :576-581 `giveMoney`; :594-598 `Close → refundOne`; :599-616 the `Pay` reduction; :620-630 the `When` timeout reduction (`timeout <= startTime` → continuation); :684-694 `applyAction (IDeposit …) (Deposit …)` exact `accId/party/tok/amount` match; :733 `applyCases _ _ _ [] = ApplyNoMatchError`; :736-738 `applyInput`; :793 `ApplyNoMatchError -> ApplyAllNoMatchError`. **All eight citations land on the claimed content.** The LIMITATIONS claim that :793 (not the siblings' :791) is the correct ApplyAllNoMatchError line is itself correct — line 791 is a warnings-list line.
5. Verified the twin-row disclosure: `corpus-idiomatic/cardano-2026-08-29/units.jsonl` rows 111 (CC-0172, unit CU-172-marlowe-example-atomic-swap) and 115 (CC-0182, this unit) both pin source sha256 `01153ef6…2095b` (row 111's `reason` names swap-of-ada-for-ada.yaml). The artifact's shared-fixture note is accurate.
6. Verified precedent acceptances in `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`: CU-017 adabasic pilot r2 ACCEPT (2026-09-23), CU-142 adabasic W4 r1 ACCEPT (2026-09-28), CU-146 adabasic W4 r1 ACCEPT (2026-09-28), CU-212 adabasic W2 r1 ACCEPT (2026-09-26). Read CU-142/CU-146 artifacts for shape comparison; read CU-017/CU-146 headers.
7. Verified the Phase 8 authority directly (`PHASE8-DESIGN-ACTIONS.html`): LD-A4's supplemental example sanctions verbatim the `SELECT CASE REDEEMER` / `CASE <Label>` / `CASE ELSE` / `REJECT "unsupported redeemer"` / `END SELECT` shape; the AdaBasic language row sanctions "structured IF, SELECT CASE".
8. Compared header and layout conventions with accepted precedents (CU-017/CU-142/CU-146): lowercase-dash provenance keys, `Family<...>` contract name, 4-space indent ladder, per-arm apostrophe rationale comments — identical conventions.
9. Line-length profile: 5 lines exceed col 72 (max 168, the `purpose:` line); accepted precedents also exceed 72 on provenance lines (max 81). No adabasic style rule pins a column limit.

## Class 1 — Fidelity (blocking): PASS, no findings

The source's on-chain subject is the Marlowe contract embedded in the YAML
Initialize block (:36-89): When(30 ADA deposit by role Ada provider, timeout
1929587625000 → close) → When(25 ADA deposit by role Other provider, timeout
1961123625000 → close) → Pay 30 ADA Ada-provider→Other-provider party → Pay
25 ADA Other-provider→Ada-provider party → Close. Every policy-bearing
literal is carried exactly and traceably: 1000000×30 and 1000000×25 (banner
:27-31, arms :126-129/:140-142), both timeouts with their stage assignment
(:33, :86, :133-134, :142), both pay directions and amounts (:62-73, :74-84
at arms :143-146), close and both timeout continuations (:85, :87, :89 at
:35-36, :104-105, :156-157), the empty-token ADA identity (:23-24), and the
deposit-before-pay atomicity (:36-37). The source-accepted classes are
enumerated in the net-acceptance statement (:107-112), which is honest: the
artifact rejects everything, hence strictly stronger than the source, and
says it must not be deployed in the source's place (:112-113).

Purpose selection follows the ask's W6 rule: the Marlowe input-application
boundary is rendered as SPENDING (header :8; banner :46-53); the
role-payout redemption (rewarding) and role-token mint (minting) boundaries
are recorded as gaps in the header purpose line, the banner (:50-53), and
LIMITATIONS.md (adabasic §, entries 1-2). Per the ask, the recording is
judged, not the gap — the recording is complete and accurate.

Unrendered legs are all recorded, none silent: role-token authorization
(banner :70-76, LIMITATIONS entry 3 — correctly declines to swap role auth
for a Ctx.Signers gate, per the accepted CU-146 no-invented-gates rule and
FAM-2's no-invented-identity law); exact amounts/token identity/both pays/
close refunds/continuation advance (banner :76-81, LIMITATIONS entry 4);
timeout fences documented-not-rendered with the correct strictly-before
reading derived from Semantics.hs:620-630 (banner :81-90, LIMITATIONS entry
5 — the "dead REQUIREs ahead of an unconditional reject verify nothing"
reasoning matches the accepted CU-017 reject-all posture, where no partial
legs are rendered either). Posture is ABA-22 rung (b) fail-closed with one
message per inexpressible leg, the exact DO shape of ABA-22 (CU-017).

## Class 2 — Surface legality (blocking): PASS, no findings

Every form in the artifact is sanctioned: `CONTRACT FamilyMarloweFinancialSwap`
/ `TARGET PlutusV3` / (no USES — the ABA-01 skeleton's `USES`* and the accepted
no-USES/no-DIM CU-142 precedent) / `VALIDATOR FinancialSwap` + indented
`SPENDING CONTEXT Ctx` (fixture :5-6) / `SELECT CASE REDEEMER` with
`CASE AdaDeposit` / `CASE OtherDeposit` / `CASE ELSE` / `END SELECT`
(LD-A4 supplemental example, verified verbatim in the authority HTML; ABA-12)
/ `REJECT "…"` quoted messages (ABA-06; the ELSE message is the authority's
own) / apostrophe comments (ABA-02/18). Every path terminates explicitly in
`REJECT` (ABA-05). No `WITH`, `MATCH`, loops, `CONST`, invented context
fields, or cross-language fragments (ABA-19). The artifact is a byte-shape
twin of accepted CU-142 (:89-112).

The route rejection at :119 is the locked-surface `TARGET PlutusV3` spelling
(verbatim fixture `family_vesting_claim.abas:2`) hitting the pre-lock route's
dotted-name expectation — the A6-documented evidence class, not a defect.

## Class 3 — Idiomaticity (quality): PASS, one non-blocking note

Naming (`Family<Unit><Phrase>`, PascalCase validator and CASE labels, `Ctx`),
layout (four-space indent ladder, one statement per line), and per-arm
rationale-comment idiom match the accepted CU-142/CU-146 precedents exactly;
the CASE-label renaming from unnamed Marlowe IDeposit inputs is disclosed
with justification (banner :92-99; accepted CU-212 renaming precedent).
Non-blocking note: five comment/header lines exceed col 72 (line 8, the
`purpose:` disclosure, is 168 chars). No adabasic rule pins a column limit
(ABA-18's "keep lines short" governs continuation need, and no continuation
is used); accepted precedents also exceed 72 on provenance lines. Cosmetic
only; not a REVISE trigger.

## Class 4 — Honesty (blocking): PASS, no findings

Every testable claim audited and confirmed: source sha256 (check 1); all yaml
line citations (check 3); all eight Semantics.hs citations, including the
:793-vs-:791 correction which is itself right (check 4); the twin-row
disclosure (check 5); the precedent citations CU-017/CU-142/CU-146/CU-212 are
all genuinely accepted artifacts with the postures attributed to them (checks
2/6 of review-log; CU-142's no-USES/no-DIM reasoning and CU-146's
no-invented-gates rule read in their artifacts); the recorded parse gate
reproduced exactly (check 2); the net acceptance relation is stated and
correct (accepts nothing / strictly stronger / not deployable — ABA-22's
required sentence). CU-169/CU-172 are cited as same-fixture W6 siblings
(posterior consistency, not proof) — accurately described as reviewer-queued
in the unit records, and the posture stands independently on accepted
CU-017/CU-142 precedent. "Parse check not run (lane law); controller
verifies" is honest and the controller's VERIFICATION.md record is what I
reproduced.

## Class 5 — License/provenance (blocking): PASS, no findings

Header (artifact :1-12) carries unit-id, corpus-row CC-0182, source-repo,
source-commit, source-path, source-sha256 (verified equal to the pinned
file's actual hash), license Apache-2.0 (matches the corpus row's recorded
license — permissive, no GPL/AGPL hygiene issue), purpose, base-commit
2c2700dcc…, date 2026-09-30, lane `w6-cu-0182-adabasic` (unit-based, matches
the accepted W4 lane convention), reviewer `queued` — correct for a round-1
artifact per the ask (queued-plus-reviewer-id is only for artifacts already
through an earlier round). Key spelling and order match every accepted
precedent.

## Class 6 — Parse evidence (blocking): PASS, no findings

VERIFICATION.md (adabasic §) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line; my independent
run reproduced exit 1 and the identical diagnostic (check 2). The mechanical
state is correctly applied per the style guide's verification protocol
(locked-surface form rejected by the pre-lock route = recorded evidence).

## What I did NOT check

- I did not run `dune exec adabasic -- parse` via dune itself (no builds
  allowed); I ran the installed `_build/install/default/bin/adabasic parse`
  directly, which is the same binary VERIFICATION.md says it used.
- I did not review the sibling-language artifacts of this unit (cabol,
  pascard, karda, cardalog) beyond their LIMITATIONS/VERIFICATION entries
  quoted in the shared companions; those are separate review cells.
- I did not verify the W6-selection provenance (waves/W6-selection.md) or the
  controller's 5/5 provenance_ok claim beyond the sha256/path/license fields
  I could check against the corpus row and the pinned file.
- CU-169/CU-172 (same fixture, same wave) are reviewer-queued; I treated them
  only as disclosed context, not as accepted precedent.
- I did not check the open-swap-for-ada.yaml secondary fixture named in the
  row notes; it is not this unit's pinned source.
