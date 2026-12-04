# REVIEW — CU-157-anastasia-yield-farming x cabol (W4 round 2 — FINAL, L-5)

**Verdict: REVISE** (two exact corrections, both recording-level; no fabrication, no dishonest
evidence — REJECT not warranted). Per L-5 this second revise round is final and **escalates to
the controller**; it does not loop again.
**a6_confirmed: true** (every locked-surface form used is authority-sanctioned, and the pre-lock
parse failure was reproduced by me and is logged in VERIFICATION.md — exit, state and location).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), after the
  Kimi allowance was exhausted. Date 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W4 review round 2 (campaign plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol`
  (454 lines) — sha256 `3de0e2aa70321076195f8567f8e174a64d141aeda8f9ca0efd91c7128310bf13`,
  re-verified by me (check 1; changed from round-1's `bc0c803f…`, consistent with the revision).
- Source of record: `repositories/Anastasia-Labs/yieldfarming/ec10ce6bbf1c/src/YieldFarming.hs`
  under the corpus root — sha256 `e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08`,
  re-verified by me, read in full (190 lines, check 2).

## Round-1 corrections — verification on current bytes

- **F-1 (address-continuity staking-credential corner) — applied-exactly.**
  LIMITATIONS.md:17 now carries the ordered entry ("Address continuity rides the census pinning,
  which matches the payment credential only: the source's ownOutput.address #== ownInput.address
  (153,172) compares the full Address including the staking credential, so a Harvest continuation
  paid to the same script payment credential with a changed staking credential accepts here and
  rejects in the source - weaker corner"), and the banner net-relation sentence is amended with the
  same corner (artifact:170-174). I re-verified the substrate ground at the base pin:
  `git show 2c2700dcc…:src/cps/transform.ml` — count-tx-inputs-at-script doc "counting entries
  whose payment credential is a [ScriptCredential] matching the supplied hash" (base lines
  2756-2758) and count-tx-outputs-at-script "counting entries whose payment credential is a
  ScriptCredential matching [script-hash]" (base lines 3039-3041). Payment credential only — the
  recording is accurate.
- **F-2 (redeemer/datum decode-strictness corners) — applied-exactly.**
  LIMITATIONS.md:18 (same-tag surplus-arity redeemer enters the arm; source PTryFrom 104 /
  PDataRecord shapes 94-97 decode-errors) and :19 (boundary datum decode pins tag+arity but not
  field types; OWNER-ADDR/LP-CS/LP-TN raw Data vs source PTryFrom 75-78) are the two ordered
  entries; banner:44-46 reworded as ordered ("other tags fail the redeemer decode (PTryFrom, 104)
  — WHEN OTHER rejects (CBL-15); same-tag arity/typing is not checked by EVALUATE MATCHING
  (LIMITATIONS)"). Substrate ground re-verified at the base pin: the EVALUATE MATCHING arm chain
  compares the tag only (`PEq [tag_var; VInt arm.arm_tag]`, base transform.ml:3985-3990) and
  `build_arm_body` walks binds with PHeadList/PTailList and **no PNullList** (base 3941-3973);
  the boundary decode's `validate_exact_list` walks N tails then asserts PNullList — exact arity
  (base transform_v3_helpers.ml:28-38). Both entries are true as recorded.
- **F-3 (Terminate liveness sentence) — applied-exactly.**
  LIMITATIONS.md:21 and banner:92-95 both now read "…the censuses read 0 and the census-gated arms
  (Harvest, AddRewards) reject; Terminate needs no hash and remains live, as in the source." — the
  exact ordered rewording. Verified against the code: CHECK-OWNER-SIGNED (artifact:323-348) uses
  no WS-OWN-HASH; the census CALLs (artifact:404-412) do.
- **F-4 (complete first diagnostic line) — NOT APPLIED.**
  Round 1 ordered: "record the complete first diagnostic line (and ideally the `Error:` line)
  verbatim." VERIFICATION.md:14 was refreshed (location 235:36 → 242:36, and the row now says
  "re-gated post w4-r1-revise 2026-09-28") but the diagnostic text is **still truncated
  mid-token**: raw line length 214, ending "…CU-157-anastasia-yield-farming.cabol:242:36:
  examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-" (awk raw-byte
  check, check 7). No `Error:` line is recorded. The recorded exit (1), state
  (parse-rejected-route-prelock) and location (242:36) are accurate (I reproduced them, check 5),
  but the ordered completion of the diagnostic text was not made. → finding **F-4′** below.

## Six-class scoring (fresh)

### 1. Fidelity (blocking) — ONE new finding (F-5, repairable by recording)

Verified faithful and traceable, source → artifact, with recordings where deviating: the
three-branch dispatch (YieldFarming.hs:177-182 → artifact:296-317); Terminate's pubkey-credential
pmatch with ScriptCredential as keyed reject (:129-134, :133/:152 → artifact:323-348, banner
49-51); Harvest's purpose-keyed input + signature + address/datum continuity (:136-154 → census +
CHECK-OWNER-SIGNED + CHECK-DATUM-CONTINUES, artifact:350-360); AddRewards' auth + datum + value
order + token census (:156-175 → artifact:362-393) with the fail-closed tail (CBL-28(b)); datum
shape (:49-56 → artifact:280-283); redeemer shape (:80-92 → artifact:261-263, 296-317); validator
parameters relocated to disclosed placeholders (CBL-30(3), banner 87-104, LIMITATIONS:20);
whole-Value order and unique-token cap recorded as inexpressible (LIMITATIONS:9-10, banner
107-121); hash-witnessed and continuation corners recorded (LIMITATIONS:14-16); staking corner
recorded (LIMITATIONS:17, round-1 F-1); decode-strictness family recorded (LIMITATIONS:18-19,
round-1 F-2).

**F-5 (class 1/4) — mis-indexed-redeemer weaker corner: the net-relation sentence's "exactly" is
false, and LIMITATIONS:12 characterizes the census replacement one-sidedly as "stronger".**
The source's Harvest selects the checked continuation positionally: `ownOutput <-
pelemAt @PBuiltinList # ownIndex # txInfo.outputs` (YieldFarming.hs:145) and `correctOutput`
compares THAT output (:153) — a Harvest tx whose redeemer `ownIndex` names a non-continuation
output is rejected by the source (address/datum equality fails on the named output) even when a
perfectly valid farm continuation exists elsewhere in the tx. The artifact binds `HS-OWN-IDX`
(artifact:301) and never reads it (grep: declared at :235, bound at :301, no other reference;
same for AR-OWN-IDX/AR-AUTH-IDX, :237-238/:306) — its Harvest acceptance is census-selection
(first-and-only output at the script, artifact:409-412, 429-434). So a tx T with exactly one farm
input and one valid farm continuation output, whose redeemer says `ownIndex = <index of a wallet
output>`, **accepts here and rejects in the source**. T satisfies "farm UTxO is the only input and
the continuation the only output at this script", so the banner's net-relation sentence —
"Terminate and HarvestRewards accept **exactly** the source-accepted transitions whose farm UTxO
is the only input and the continuation the only output at this script (stronger on that pinning)"
(artifact:165-168) — is falsified by T, and by the already-recorded decode-strictness corners of
LIMITATIONS:18-19 (same-tag surplus-arity / mistyped lpCS/lpTN datums also accept here and
decode-error in the source; the banner sentence does not scope its "exactly" by them either).
LIMITATIONS:12 records the mechanism ("indexes are bound but never validated"; "own input/output
selection replaced by census pinning - **stronger**: a second farm input or output at the script
rejects where the source indexes past it") but gives only the rejects-more direction; the
accepts-more direction (mis-indexed redeemers) is absent. This is structurally identical to
round-1's F-1 (census "stronger" without the staking exception → REVISE), on a different corner
of the same replacement. AddRewards has no live instance of this corner (its unconditional
REJECT at artifact:392-393 — "accepts nothing", verified — dominates); Terminate carries no
index. Exact corrections:
1. LIMITATIONS.md:12 — record both directions: keep "stronger: a second farm input or output at
   the script rejects where the source indexes past it", and add "and weaker on mis-indexed
   redeemers: a Harvest tx whose ownIndex names a non-continuation output rejects in the source
   (outputs[ownIndex] fails correctOutput, 145/153) and accepts here, because the indexes are
   bound but never validated and the selection is the census - weaker corner."
2. Banner net-relation sentence (artifact:165-177) — scope the "exactly": e.g. "accept the
   source-accepted transitions whose farm UTxO is the only input and the continuation the only
   output at this script (stronger on that pinning), and additionally accept the recorded weaker
   corners — the staking-credential continuation, the same-tag arity / mistyped-field
   decode-strictness shapes, and mis-indexed redeemers whose named output is not the
   continuation (LIMITATIONS) — while rejecting the hash-witnessed datum/continuation corners the
   source accepts". No code change required or wanted.

### 2. Surface legality (blocking) — PASS

Every construct authority-sanctioned; no invented syntax; no cross-language leakage:

- Locked LINKAGE forms verbatim from LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`,
  read in full): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with
  FILLER slots + `*>` tails (LOCK:10-29 ↔ artifact:242-259), `02 REDEEMER USAGE DATA.`
  (LOCK:31 ↔ artifact:264), `02 SPENDING-INFO USAGE DATA TAG 1.` + `SPENDING-REF USAGE DATA
  TAG 0.` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` (LOCK:34-37 ↔
  artifact:269-272), `USAGE DATA TAG 0 OPTIONAL` datum with typed children (LOCK:40-43 ↔
  artifact:280-283). LOCK itself declares TX-ID/TX-INDEX and leaves them unused — the artifact's
  declared-but-unused SPENDING-REF children mirror LOCK exactly.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` (CBL-15, FC05:68-88);
  empty bind list `WHEN CONSTR 0 ()` (artifact:297); nested MATCHING walk (artifact:332-344);
  qualified subject `EVALUATE MATCHING OWNER-ADDR OF SPENDING-DATUM` (artifact:332, CBL-12).
- `VALIDATE SIGNATURE OF WS-OWNER-PKH USING TX-INFO OF SCRIPT-CONTEXT` (artifact:336-337) —
  LOCK:48-49 qualified form; WS-variable signer per FC05:83.
- All eight CALL spellings dispatched at the **base pin** (checked via
  `git show 2c2700dcc…:src/cps/transform.ml`): inline arms for count-tx-inputs-at-script (:1337),
  count-tx-outputs-at-script (:1397), sum-input-value-at-script (:1503), sum-output-value-at-script
  (:1512/:1535), and the registered table carrying value-spent-of-asset (:3569),
  read-output-datum-field-data (:3585), read-input-datum-field-data (:3591), data-equals (:3601).
  The artifact's CALLs (grep census: 8 distinct spellings, check 8) all match.
- `PIC X(1) VALUE x""` empty-operand lovelace selection (artifact:197-198) — grounded:
  `is_empty_literal_operand` matches `OpLiteral ""` (base transform.ml:37-39) and feeds the
  sum-*-value-at-script lovelace lookups.
- No `SCRIPT-PURPOSE.` statement on the tagged LINKAGE (LD-C3/CBL-04): the single grep hit is the
  banner comment explaining the omission (artifact:27-28); purpose declared in the header
  (`* purpose: spending`, artifact:8) with the TAG 1 declaration (artifact:269).
- Four divisions in order + `END CONTRACT CU-157-YIELD-FARMING.` (CBL-01); column discipline
  clean (check 6: no tabs, Area A/B respected, `*` at col 7); single `01 SCRIPT-CONTEXT`
  (CBL-06/08).

### 3. Idiomaticity (quality) — PASS

Reads like the LOCK/FC05 family: numbered banner policy steps, WS- groups with banner tails,
verb-noun paragraphs, 13 distinct REJECT reason literals (CBL-07; 8 single-line + 5 keyed
multi-line, check 9), per-arm bind groups `01 WS-BIND-HARVEST / 05 HS-OWN-IDX` (CBL-21), PIC
conventions per CBL-22 (X(28) hashes, X(32) tx-id, S9(18) COMP-5), word relationals (CBL-13),
`OF` qualification (CBL-12). Non-blocking observations: (a) the banner cites co-W4 units
(CU-103/CU-110/CU-142/CU-213) as idiom sources — round 1 already noted this; every borrowed form
is independently attested in LOCK/FC05/accepted artifacts, so it stays an observation;
(b) see observations O-1/O-2 below.

### 4. Honesty (blocking) — ONE finding (F-5's overstatement; wording-level, not fabrication)

Every other testable companion claim audited TRUE against the base pin: census intrinsics match
the payment credential only (base transform.ml:2756-2758, 3039-3041 — LIMITATIONS:17 accurate);
value-spent-of-asset folds ALL spent inputs (:2715-2717 — LIMITATIONS:13 accurate);
read-*-datum-field-data take integer-literal indices only (:2825-2836, :3349-3360 and the int
variant's "first spending input … inline OutputDatum" doc :2774-2779 — LIMITATIONS:11 accurate,
and census==1 makes "first" == "the only"); validate_exact_list pins exact arity
(helpers:28-38 — LIMITATIONS:16's parenthetical accurate); EVALUATE MATCHING is tag-only
(:3985-3994) with no NullList in the arm builder (:3941-3973 — LIMITATIONS:18 accurate);
AddRewards "accepts nothing" (unconditional REJECT artifact:392-393 — banner:174-175 accurate);
the re-gated parse row's exit/state/location accurate (check 5). F-5 is an overstated exactness
claim in the CBL-28-mandated net-relation sentence plus a one-sided "stronger" — the same genre
round 1 treated as REVISE-grade (its F-3), not fabrication, so no REJECT.

### 5. License/provenance (blocking) — PASS

Artifact header (artifact:1-12) and SOURCE.md:1-12 carry all A1 fields: unit-id CU-157-…,
corpus-row CC-0157, repo Anastasia-Labs/yieldfarming, pin ec10ce6bbf1c20338c6b786555319aa51fb042e4,
path src/YieldFarming.hs, source sha256 e088f24e… (verified, check 2), license MIT (matches the
corpus row; no GPL/AGPL hygiene issue), base commit 2c2700dcc…, date 2026-09-28, lane
`w4-cu-0157-cabol` (CBL-30(2) unit-based spelling). Reviewer token `queued (a senior review is
pending; you never self-accept)` is correct for an unaccepted artifact at this round
(CBL-30(1)). The ledger records round 1: `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
line 637 (review_id w4-r1-CU-157-anastasia-yield-farming-cabol, verdict REVISE, reviewer GLM-5.3,
dossier path). Round 2 will be recorded by the controller from this dossier.

### 6. Parse evidence (blocking) — ONE finding (F-4′: the ordered completion not applied)

The gate is recorded and accurate in its mechanical facts: VERIFICATION.md:11-13 records the
command (`_build/install/default/bin/cabol`, snapshot copy), exit 1, mechanical state
parse-rejected-route-prelock, re-gated post-revise. I reproduced it myself (check 5): **exit 1**;
first diagnostic line `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol:242:36:
examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol:242:36: Syntax error`
with `Error: Unknown keyword '0'` (and the CLI prefix `error: [CABOL-SYNTAX-ERROR] …:242:36`) at
242:36 on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — the same locked-surface pre-lock
rejection as LOCK's 10:36 (style-guide A6 caveat). **F-4′**: VERIFICATION.md:14 still truncates
that line mid-token (raw 214 chars, ends "…/CU-", check 7) and records no `Error:` line — the
exact completion round 1 ordered was not applied, even though the row was otherwise refreshed
(235:36 → 242:36, re-gate note). Correction: record the complete first diagnostic line verbatim
as quoted above from my reproduction, plus the `Error: Unknown keyword '0'` line.

## Non-blocking observations (for the controller; do not block acceptance on their own)

- **O-1** — the EVALUATE MATCHING tag-only tolerance recorded at LIMITATIONS:18 is worded about
  "the redeemer tag"; the same mechanism (no NullList in build_arm_body) also applies to the two
  owner walks (artifact:332-344): an owner Address or credential Constr with surplus fields
  accepts the walk here where the source's PTryFrom (75-78, PAddress exact shape) decode-errors.
  Banner:44-46 states the mechanism scrutinee-generically ("same-tag arity/typing is not checked
  by EVALUATE MATCHING"), the corner is unreachable via standard Plutus Address encoding
  (hand-crafted data only), and no policy leg is altered — hence an observation. Suggested
  wording if the controller applies F-5: generalize line 18 to "every EVALUATE MATCHING walk
  (redeemer dispatch and the owner address/credential walks)".
- **O-2** — "weaker/stronger" labels are used in both directions across LIMITATIONS: line 12
  labels a rejects-more corner "stronger" while lines 14-15 label rejects-more corners "weaker"
  (functionality loss) and lines 16-19 label accepts-more corners "weaker". Every entry states
  its concrete direction ("accepts here … rejects in the source" or the reverse), so no reader
  can be misled about the acceptance relation; informational only.

## Verdict rationale

- F-4′ is a class-6 finding (an ordered round-1 parse-evidence correction left unapplied — the
  diagnostic still truncated in the raw bytes); F-5 is a class-1/4 finding (a real
  accepts-here/rejects-in-source corner — mis-indexed Harvest redeemers — absent from the
  CBL-28 net-relation sentence, whose "exactly" it falsifies, with LIMITATIONS:12 recording the
  replacement as only "stronger"). The rubric prescribes REVISE for class-1 repairable and
  class-6 findings; round 1 set the precedent that this exact genre (census "stronger" without
  an exception; F-1) is REVISE-grade. Both are recording/wording fixes; neither requires code
  change; nothing is fabricated and every testable claim I could run checked out true, so REJECT
  is not warranted. Per L-5, this second-round REVISE is final and escalates to the controller
  with the two exact corrections above (F-5 items 1-2, F-4′ verbatim diagnostic).
- a6_confirmed: class 2 verified every form as authority-sanctioned, and the pre-lock parse
  failure is reproduced (check 5) and logged in VERIFICATION.md (exit/state/location); the
  truncated diagnostic text is a recording defect (F-4′), not a missing gate — so the A6
  conditions hold and the artifact remains eligible for accepted-pending-route once the
  controller applies the corrections.

## Checks run (all in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `3de0e2aa70321076195f8567f8e174a64d141aeda8f9ca0efd91c7128310bf13` (matches the ask).
2. `shasum -a 256` on the corpus source → `e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08` (matches the ask); read YieldFarming.hs in full (190 lines).
3. Read round-1 REVIEW.md in full; extracted the four corrections and verified each on the current bytes (section above).
4. Read REVIEW-RUBRIC.md, sections/cabol.md, and the LOCK exemplar `test/family/locked_fc01/family_vesting_claim.cabol` in full.
5. Parse gate: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.cabol` → **exit 1**; diagnostics as quoted in class 6 (242:36, `Syntax error`, `Error: Unknown keyword '0'`, on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`).
6. Column-discipline awk scan over the artifact (tabs / first-non-space column / comment marker placement) → clean.
7. `awk 'NR==14 {print length($0); …tail…}'` on VERIFICATION.md → line length 214, tail ends "…CU-" mid-token (truncation is in the raw bytes).
8. `grep -o 'CALL "[a-z-]*"'` on the artifact → exactly the eight spellings, each matching a base-pin dispatch site (see class 2).
9. Greps: index binds (HS-OWN-IDX :235/:301; AR-OWN-IDX :237/:306; AR-AUTH-IDX :238/:306 — never read elsewhere); `SCRIPT-PURPOSE` (1 hit, banner comment artifact:27-28 only); REJECT reasons (13 distinct incl. multi-line).
10. Base-pin substrate reads via `git show 2c2700dcc…:src/cps/transform.ml` / `…:src/cps/transform_v3_helpers.ml` (both files have drifted in the working tree — 73/98 changed lines vs base — so the cited claims were checked at the pin): census docs 2756-2758 / 3039-3041; value-spent-of-asset 2715-2717; read-*-datum-field-data 2724-2799 / 2825-2836 / 3349-3360; is_empty_literal_operand 37-39; data-equals 2968-2984; dispatch arms 1337 / 1397 / 1503 / 1512 / 1535 and table 3569 / 3585 / 3591 / 3601; EVALUATE MATCHING arm builder 3941-3973 + tag compare 3985-3994; validate_exact_list helpers 28-38.
11. Ledger check: `grep -n "CU-157" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → lines 636-640; the cabol row (637) records round 1 REVISE with reviewer provenance.

## What I did NOT check

- The unit's four sibling-language artifacts (pascard/adabasic/karda/cardalog) and their
  VERIFICATION.md rows — out of scope for this cabol review; not run.
- Any route beyond the single `cabol parse` command the ask names (no compile/CEK/golden run;
  builds and makes are forbidden to me — nothing was built; the pinned executable existed and ran).
- The corpus catalogue row JSON for CC-0157 itself: license MIT is corroborated by the ask,
  SOURCE.md and the artifact header agreeing; I did not open the row file.
- Acceptance status of the banner-cited co-W4 units (CU-103/CU-110/CU-142/CU-213): immaterial to
  legality — every borrowed form is independently attested in LOCK, FC05 and the rubric/style
  guide; not looked up in this session beyond round 1's precedent note.
- The translator's/reviser's self-reports (`corpus-idiomatic/cardano-2026-08-29/staging/w4-self-reports.jsonl`
  exists in the repo): deliberately NOT read, per bias control (plan §9); nothing was requested
  or reconstructed.
- Whether the controller (not the lane) owns VERIFICATION.md: the row was demonstrably touched
  post-revise (location refreshed, re-gate note), so the unapplied F-4 completion is recorded as
  a finding against the unit's evidence set regardless of authorship.
