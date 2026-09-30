# REVIEW — CU-172-marlowe-example-atomic-swap × cabol (W6 round 2, FINAL)

VERDICT: **ACCEPT** (accepted-pending-route — a6_confirmed true and the route
rejects; final at this round per L-5).

a6_confirmed: **true** — every locked-surface form the artifact uses is
authority-sanctioned (audited afresh below) and the pre-lock parse failure is
reproduced and logged this session (exit 1, `Unknown keyword '0'` on the locked
`USAGE DATA TAG 0` line — the identical rejection class LOCK itself suffers).

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md); date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 2 (campaign plan
T-21/L-5). Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol`
(794 lines; sha256 `ef928490d7fcd93c3a85e8ae8c9d380bed91dff7319d1db8dc455e1030d10319`,
re-verified this session — matches the ask's pin).

Corpus source: CC-0172 (Marlowe example — Atomic swap), `marlowe-lang/marlowe-cardano`
@ `99f432d8ef9dbd1b52b7fa089254de15913b490f`,
`marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml` (186 lines; sha256
`01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b`, re-verified this
session; read in full). The local corpus checkout stores the pin under the abbreviated
directory `99f432d8ef9d/` — the full-pin path in the ask does not exist literally; the
file and hash at the abbreviated path match the row exactly. Apache-2.0.

---

## 0. Round-1 corrections — verification on the current bytes

Round-1 dossier: `reviews/w6-r1/CU-172-marlowe-example-atomic-swap-cabol/REVIEW.md`
(sha256 `da18a423…2dde`, re-verified), verdict REVISE, one blocking finding F-1 with
exact corrections (a)/(b)/(c) (documentation branch) or (b)-in-code.

- **F-1(a) — applied-exactly.** The false parenthetical ("in this artifact
  over-locking continuations are additionally caught by the stage+minTime
  restatement legs") is deleted; the mandated replacement is present verbatim at
  artifact 221-223: "(the CU-170 disclosure; the stage+minTime restatement legs pin
  the continuation datum fields only and catch nothing about value)". The replacement
  is true: the restatement legs (artifact 578-595) bind `WS-OUT-STAGE`/`WS-OUT-MIN`
  (datum fields via `read-output-datum-field-int`) and read no value.
- **F-1(b) — applied-exactly (documentation branch).** The false summary "In every
  configuration the artifact is never weaker than the source:" is gone; the mandated
  replacement is present verbatim at artifact 266-270, with the following LD-C3
  LINKAGE-boundary sentence kept unchanged (270-273). The code alternative
  (tightening the locked-value leg to `IS NOT EQUAL TO`) was NOT taken — artifact
  607 still reads `IF WS-OUT-LOVELACE IS LESS THAN WS-OFFER-AMT` — which round-1's
  mandate expressly allowed ("Either branch resolves F-1"); corrections (a) and (c)
  were required in both branches and are applied.
- **F-1(c) — applied-exactly.** `LIMITATIONS.md` ## cabol line 11 now reads
  verbatim: "over-locking continuations are not caught (the restatement legs pin
  datum fields only) — the advancing arm's single weaker dimension vs the source".
- **F-2 (non-blocking controller followup) — applied.** The ## cabol section now
  carries the explicit "Net acceptance relation (CBL-28): …" summary sentence
  (LIMITATIONS.md:17), folding in the F-1(c) truth — the CU-142-precedent shape the
  round-1 review asked the controller to add.
- **F-3 (non-blocking nits) — not corrected, none mandated.** See finding N-2; they
  remain non-blocking.

Mechanical confirmation the revision introduced no code change:
`git diff 7f29d5d56 a7cf7f6bd -- <artifact>` shows exactly two hunks, both inside
the col-7 comment banner (the F-1(a) and F-1(b) replacements, verbatim); the
artifact is clean in the working tree (`git status --porcelain` empty for it);
`grep -n "additionally caught\|never weaker than the source\|In every configuration"`
over the artifact and LIMITATIONS.md returns zero hits.

## 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition of the yaml's
`Initialize` `source:` contract (yaml 36-89) is present and exact (all yaml line
numbers mechanically re-derived this session with `grep -n` on the pinned file):

- Amounts: `WS-OFFER-AMT 30000000` / `WS-COUNTER-AMT 25000000` (artifact 300-301) =
  `multiply: 1000000 times: 30` (yaml 41-42) / `times: 25` (yaml 54-55); the fold is
  grounded in `evalValue` (Semantics.hs:465-473, read this session — AddValue/
  SubValue shown at those lines, MulValue immediately after).
- Fences: `WS-OFFER-BY 1929587625000` (yaml 88) / `WS-SWAP-BY 1961123625000`
  (yaml 86) (artifact 302-305). The fence spelling is exact against the pinned
  `When` reduction (Semantics.hs:620-630, read this session): `endTime < timeout →
  NotReduced` (inputs applicable) ⇔ deposit arms require `WS-TO IS NOT LESS THAN
  WS-OFFER-BY → REJECT` (artifact 491-493, 619-621); `timeout <= startTime →
  timeout continuation` ⇔ both close arms' two-leg `WS-FROM`/`WS-MIN-TIME` fence
  (artifact 736-740, 758-762) with the trimmed startTime = max(low, minTime) of
  `fixInterval` (Semantics.hs:447-463, read this session: `newLow = max low
  curMinTime`, `newState{minTime = newLow}`); the ambiguous span errors in Marlowe
  (`AmbiguousTimeIntervalReductionError`, Semantics.hs:630) and rejects in the
  artifact on both arm families.
- Timeout continuations: both `close` (yaml 87, 89) — rendered as CHECK-S1-TIMEOUT
  / CHECK-S2-TIMEOUT with the correct consequences: stage-1 accounts empty so
  `refundOne` returns Nothing (Semantics.hs:527-539, read: `[] -> Nothing`) and no
  continuation output exists (census == 0, artifact 747-751); stage-2 refunds the
  standing 30 ADA to the Ada provider's role payout (artifact 776-785, grounded in
  refundOne + `giveMoney` Party, Semantics.hs:576-582, read) then keys fail-closed
  on the unreadable attribution (787-792).
- Deposit equality: account = party = role, token = ADA ("" / ""), quantity — all
  four legs of `applyAction` (Semantics.hs:683-693, read this session:
  `accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue`)
  rendered per arm with Role/Token constr dispatch (artifact 501-545, 626-670).
  Stage-mismatched inputs REJECT (artifact 447-450, 472-475) — correct:
  ApplyNoMatchError → ApplyAllNoMatchError errors the transaction
  (Semantics.hs:786-790, read).
- Pay directions: 30 → Other provider, 25 → Ada provider (yaml 62-85), then close —
  rendered in the swap arm: both accounts drain through Party payments
  (`giveMoney`, read), no continuation output (census == 0, artifact 699-703),
  combined payout ≥ 30+25 at the role-payout address (COMPUTE + `sum-output-value-
  address`, artifact 710-716), keyed fail-closed on the per-payee attribution gap
  (718-724) — CBL-28(b).
- Role-token authorization: `value-spent-of-asset ≥ 1` per depositing role (artifact
  551-556, 676-681).
- State transitions: 1 → 2 (offer deposit), 2 → close+settle (counter deposit),
  1 → close (outer timeout), 2 → close+refund (inner timeout) — all four present
  (stage dispatch artifact 413-426 + the four arm paragraphs).
- Purpose (spending, header line 8, TAG 1 SPENDING-INFO) preserved; W6
  model-translation subject selection (the Initialize source; driver choreography
  dropped) is banner-recorded (artifact 59-70) — judged as recorded, per the ask.

No silent simplification found: every inexpressible leg is either keyed fail-closed
(CBL-28(b), artifact 718-724 and 787-792) or disclosed one-directional — and, post
F-1, recorded accurately (see §4).

## 2. Surface legality (blocking) — PASS

- Locked tagged LINKAGE is the LOCK shape verbatim (artifact 360-394 vs LOCK
  10-37): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` /
  FILLER+`*>` slots (CBL-09) / `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` / all 17 V3
  TxInfo fields in order / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA
  TAG 1.` with SPENDING-REF TAG 0, TX-ID `PIC X(32) USAGE BYTE-STRING`, TX-INDEX
  `USAGE INTEGER`. LOCK sha256 re-verified `e04afa5e…e3c` (matches the style
  guide's pin).
- No `SCRIPT-PURPOSE.` on the tagged linkage — correct CBL-04; purpose in the
  banner (artifact 8).
- `03 SWAP-STATE USAGE DATA OPTIONAL.` without TAG: 11 accepted precedents grepped
  this session (CU-111:138, CU-142:268, CU-135:218, CU-143:396, CU-145:315,
  CU-146:205, CU-147:150, CU-170:336, CU-174:544, CU-182:425, CU-225:381).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER`, nested inside WHEN
  arms and on WORKING-STORAGE `USAGE DATA` bind targets, including nullary
  `WHEN CONSTR 2 ()`: FC05 canonical shape (CBL-15) + nullary form grepped in 15
  accepted units (CU-005/006/008/027/088/105/132/138/145/146/147/159/182/225/234).
- `CALL` spellings are documented builtin registrations verified AT THE BASE
  COMMIT: `git show 2c2700dcc…:src/cps/transform.ml` registration table lines
  3569-3583 contains `value-spent-of-asset`, `tx-valid-from`, `tx-valid-to`,
  `count-tx-inputs-at-script`, `count-tx-outputs-at-script`,
  `sum-output-value-at-address`, `sum-output-value-at-script`,
  `read-output-datum-field-int`. Arities verified at the definition sites in the
  working tree this session: tx-valid-from/to take no USING (transform.ml:2738-2756
  — artifact 411-412 calls them bare ✓); value-spent-of-asset (policy, name)
  (:2763-2775 — artifact 551-553, 676-678 ✓); count-tx-inputs-at-script (hash)
  (:2805-2815 — artifact 561-562, 685-686 ✓); count-tx-outputs-at-script (hash)
  (:3088-3098 — artifact 573-574, 699-700, 747-748, 770-771 ✓);
  sum-output-value-at-address (address, policy, name) (:3177-3211 — artifact
  711-713, 780-782 ✓); sum-output-value-at-script (hash, policy, name)
  (:3240-3271 — artifact 604-606 ✓); read-output-datum-field-int (hash, integer
  literal index) (:3279-3297 — artifact 578-579 / 583-584 pass literals 0 / 1 ✓).
- `FUNCTION EQUALS-BYTES` — GRAMMAR §6 catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`) + 8 accepted units grepped.
- `COMPUTE WS-PAID-NEEDED = WS-OFFER-AMT + WS-COUNTER-AMT` — GRAMMAR:143
  (`COMPUTE <identifier> = <arithmetic-expression>`) + accepted precedents grepped
  (CU-008:308 `* 2`, CU-008:412 `/ 2`, CU-213:702 `* 12 +`).
- `VALUE x""` / `VALUE SPACES` placeholders — CBL-30(3) CU-084 spelling; `x""`
  grepped in 8 accepted units; CBL-22 PIC conventions respected (`S9(18) USAGE
  COMP-5` times/amounts, `X(28)` hashes/currency, `X(32)` tx-id).
- Word relationals only (`IS LESS THAN`, `IS NOT LESS THAN`, `IS EQUAL TO`,
  `IS NOT EQUAL TO`, `IS OMITTED` — bare `IS OMITTED` grepped in 16 accepted
  units); awk audit found no C-family operators outside comments (the single awk
  hit, artifact 372, is an inline `*>` comment tail).
- CBL-01/02 mechanically verified: divisions in order (13/290/294) +
  `END CONTRACT CU-172-MARLOWE-ATOMIC-SWAP.` (794); 0 tabs (grep -c "$(printf
  '\t')" → 0); no code before col 8 (awk); 459 col-7 `*` comment lines.
- No cross-language leakage: no imports, no COPY, no embedded UPLC, no
  host-language paths; Haskell file citations appear only as comment provenance
  (the precedented W6 form).

## 3. Idiomaticity (quality) — PASS with non-blocking nits (N-1/N-2)

Reads like the canonical set: numbered policy-step comments per arm (CBL-23),
banner datum-shape documentation (FC05 long form), CU-169/CU-089/CU-136 deadline
idiom (`IS NOT LESS THAN` on `tx-valid-to`), CBL-21 `WS-` scratch groups, CBL-22
PIC conventions. Nits in N-1/N-2 below; none rise to REVISE.

## 4. Honesty (blocking) — PASS

- The F-1 false sentences are gone (grep: 0 hits in artifact and LIMITATIONS.md)
  and the corrected record matches code reality: restatement legs bind datum
  fields only (578-595); the >= legs are 607 (locked value), 714 (swap payout),
  783 (refund payout).
- The net-relation paragraph (artifact 246-273) and LIMITATIONS.md:17 were audited
  clause-by-clause against the code: stage-1 close decision-exact (fence legs
  736-740 + census 747-751; empty accounts, no refund pin); advancing arm
  decision-exact on every expressed comparison with the single weaker dimension =
  an over-locking continuation (line 607 keeps >=) — now stated consistently in
  banner, one-directional-legs record (215-223) and LIMITATIONS:11/17; swap arm
  and stage-2 timeout strictly stronger (unconditional REJECT at 724 and 792 after
  their expressible prefixes) — true.
- As-shipped claims verified against the code: with `WS-ROLE-CURRENCY` SPACES both
  deposit arms reject at the role-token legs (551-556, 676-681: reads 0 < 1); the
  stage-2 timeout rejects at the payout leg (780-785: 0 < 30000000); the stage-1
  close's census passes vacuously and the banner discloses exactly that mechanism
  in advance (artifact 183-189) — the CU-169-accepted disclosure pattern (also
  round-1-adjudicated, r1 REVIEW.md §4).
- VERIFICATION.md's mechanical gate reproduces this session (§6).
- Pinned-semantics citations re-checked true at the pin this session:
  Semantics.hs 447-463 (fixInterval), 465-473 (evalValue), 527-539 (refundOne),
  576-582 (giveMoney), 599-616 (Pay, min(balance, amount)), 620-630 (When),
  683-693 (applyAction), 758-790 (applyAllInputs), 818-824 (TEUselessTransaction).
  Round-1 additionally verified Types.hs/Run.hs/Export.hs/Scripts.hs citations; the
  subset I re-checked was uniformly accurate and I found no contrary evidence.
- LIMITATIONS ## cabol entries map one-to-one onto banner records and code (lines
  9-17 vs artifact 195-239, 718-724, 787-792, 604-609).
- SOURCE.md provenance fields match the row and the artifact header (§5).

Residual recording observation (non-blocking, R-1 below): the round-1-mandated
clause "as shipped, no placeholder-dependent leg accepts anything" is stricter in
isolation than the adjacent disclosure; see R-1 for why it does not block.

## 5. License/provenance (blocking) — PASS

Header block complete (artifact 1-12): unit-id, corpus-row CC-0172, repo, full
pin, path, source sha256 (verified = row `01153ef6…095b`), Apache-2.0,
base-commit `2c2700dcc…`, date 2026-09-30, lane `w6-cu-0172-cabol`, reviewer
"queued (a senior review is pending; you never self-accept)" — queued-plus-prose
is the correct reviewer field for an unaccepted artifact at this round (ask §5;
CBL-30(1)). SOURCE.md agrees (lines 3-12). CONTRACT-ID derived from the unit id
(CBL-20). Apache-2.0 needs no license-hygiene escalation (A8).

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

Reproduced this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol:362:36
… 362 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.  … Error: Unknown keyword '0'
EXIT=1
```

Exit 1; mechanical state `parse-rejected-route-prelock` correct. VERIFICATION.md
line 14 records the diagnostic at `:359:36` — the pre-revision line number; the
comment-only F-1 revision shifted the SCRIPT-CONTEXT line 359 → 362, exactly the
drift the review ask anticipates ("comment-only revisions may shift a recorded
diagnostic's line number; that is expected"). The rejected form is the locked
`USAGE DATA TAG 0` declaration — the identical rejection LOCK itself suffers
(style guide A6 caveat: LOCK exits 1 `Unknown keyword '0'` at 10:36), i.e. the
failure stems from a sanctioned locked form, not an unsanctioned construct. With
the §2 sanction audit, both A6 conditions hold.

---

## Findings

### R-1 — Non-blocking recording observation (controller note, no action required for acceptance)

The round-1-mandated summary clause "as shipped, no placeholder-dependent leg
accepts anything" (artifact 269-270) is, read in isolation, stricter than the
record's own finer disclosure: the stage-1 close's census leg IS
placeholder-dependent (`WS-OWN-HASH` SPACES) and passes as shipped (reads 0 ==
0, artifact 747-751) — for genuine stage-1 closes this coincides with the true
state (the source's empty-accounts close produces no continuation output), but an
adversarial spurious-continuation close would pass as shipped where the
substituted-constants build rejects. The record is not misleading as a whole: the
immediately preceding sentence (artifact 263-266) gives the accurate per-arm
summary ("the deposit arms and the stage-2 timeout reject fail-closed and the
stage-1 close stays exact"), and the banner (183-189) discloses the census
"reads 0 and passes" mechanism explicitly — the CU-169-accepted pattern that
round-1 adjudicated honest for this exact sentence. The clause is verbatim the
round-1 reviewer's mandated correction text. Recorded so the controller sees the
nuance; not a blocking defect: the true statement is present in the same
paragraph, so no controller mis-recording follows.

### N-1 — Idiomaticity nits (non-blocking, carried from round-1 F-3, no corrections were mandated)

- `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (artifact 371) is declared but unused —
  the timing legs go through the CALL probes; CU-089 does exactly the same
  (declare + probe), and round-1 noted the identical nit as convention-consistent.
- `PIC X(57)` payout-address width: no accepted-wave precedent outside the W6
  Marlowe siblings (grepped: CU-170/174/175/182 + this unit); it is generic
  grammar-legal `PIC X(n)`, banner-disclosed as the CU-170 spelling, and covers
  the longest Shelley address. Noted, not a deviation.

### N-2 — Carried cosmetic citation imprecision (non-blocking, round-1 F-3)

Banner yaml anchors for role references still point at two `to:` keys instead of
the role_token lines: artifact 306 cites "yaml 39, 47, 52, 70, 82" but the
mechanically-derived role_token lines are 39/47/52/60/69/72/81/84 (70 and 82 are
`to:` lines; the payee role_token lines are 72 and 84); artifact 317 cites
"yaml 43-45, 53-55" for the ADA tokens where the second `of_token` block is
56-58 (53-55 is the deposits block). Cosmetic only — the policy content (which
roles, where) is correct everywhere, and every load-bearing citation I checked
(fences yaml 88/86 at artifact 298; amounts yaml 41-42/54-55 at 296-298 and
20-23; the 36-89 tree range) is exact. Round-1 classed these as non-blocking and
mandated no correction; they persist unchanged.

---

## Checks run (all executed during this review)

1. `shasum -a 256` on the artifact → `ef928490…0319` (matches the ask's pin) and
   on the corpus yaml at the local abbreviated pin dir `99f432d8ef9d/` →
   `01153ef6…095b` (matches the row); `wc -l` → 186 / 794. Note: the full-pin
   directory path in the ask does not exist literally; the abbreviated-dir file
   hash matches the row exactly.
2. `_build/install/default/bin/cabol parse <artifact>` from the repo root →
   exit 1, first diagnostic `…cabol:362:36`, `Unknown keyword '0'` (§6); compared
   against VERIFICATION.md:12-14 (exit/state reproduce; line number shifted by the
   comment-only revision, as the ask anticipates).
3. Full reads this session: corpus yaml (186 lines), artifact (794 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, round-1 REVIEW.md,
   REVIEW-RUBRIC (per ask), sections/cabol.md (CBL-01..CBL-30), LOCK
   (sha256 re-verified `e04afa5e…e3c`), transform.ml arity sites.
4. Pinned-repo reads (99f432d8ef9d, read-only):
   marlowe/src/Language/Marlowe/Core/V1/Semantics.hs at 447-473, 527-539,
   576-616, 620-630, 683-693, 758-796, 818-824.
5. Compiler-source checks: working-tree `src/cps/transform.ml` arity sites
   (2738-2756, 2763-2775, 2805-2815, 3088-3098, 3177-3211, 3240-3271, 3279-3297);
   base-commit verification `git show 2c2700dcc…:src/cps/transform.ml`
   (registration table 3569-3583 — all eight probe names present).
6. GRAMMAR: EQUALS-BYTES at `docs/CABOL - Formal Grammar Specification.md:210`;
   COMPUTE at :143.
7. Revision-diff check: `git diff 7f29d5d56 a7cf7f6bd -- <artifact>` → exactly
   two comment-banner hunks (F-1(a), F-1(b) verbatim); `git status --porcelain
   <artifact>` clean; `git log --oneline -3 -- <artifact>` (authoring commit
   7f29d5d56, revise commit a7cf7f6bd).
8. Stale-sentence grep: "additionally caught" / "never weaker than the source" /
   "In every configuration" → 0 hits in artifact and LIMITATIONS.md.
9. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/`:
   `USAGE DATA OPTIONAL` without TAG (11 units), `WHEN CONSTR n ()` (15 units),
   `FUNCTION EQUALS-BYTES` (8+), `VALUE x""` (8+), bare `IS OMITTED` (16),
   COMPUTE arithmetic (CU-008:308/412, CU-213:702), `PIC X(57)` (W6 siblings
   only).
10. awk fixed-column audit: 0 tabs (`grep -c "$(printf '\t')"` → 0); no code
    before col 8; 459 col-7 comment lines; divisions at 13/290/294 + END CONTRACT
    at 794; no C-family operators outside comments.
11. yaml line-anchor audit: `grep -n 'role_token\|to:\|of_token\|multiply\|times\|timeout'`
    on the pinned yaml (role_token 39/47/52/60/69/72/81/84; `to:` 70/82;
    of_token 43-45 and 56-58; timeouts 86/88) → N-2.

## What I did NOT check

- Did not run dune/make (forbidden by the ask); the parse gate used the existing
  `_build/install/default/bin/cabol` snapshot binary, which was present and
  reproduced the recorded rejection.
- Did not execute any corpus code; corpus root accessed read-only.
- Did not review the four non-cabol sibling artifacts of this unit (pascard,
  adabasic, karda, cardalog) — separate review cells; their LIMITATIONS sections
  were read for context only.
- Did not independently re-verify the round-1-audited Types.hs / Run.hs /
  Export.hs / Scripts.hs citations line-by-line (I re-checked the Semantics.hs
  core this session; found no discrepancy anywhere I looked).
- Did not verify SOURCE.md's "5/5 provenance_ok" lane claims beyond the yaml
  sha256 and the header fields testable from here.
- Did not determine whether cardano-cli coin selection can inflate a script
  continuation output (the == vs >= question round-1 left open): the relevant
  library is not in the pinned sources I read; round-1's mandated corrections
  resolved F-1 on the documentation branch, which is what the bytes now carry.
- Did not run any post-lock route (none exists at the base commit; route behavior
  is not the legality test per the ask — A3 judged by sanction).
