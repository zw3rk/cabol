# REVIEW — CU-172-marlowe-example-atomic-swap × cabol (W6 round 1)

VERDICT: **REVISE** — one blocking finding (F-1: internally contradictory CBL-28
net-acceptance-relation record on the over-locking dimension; exact corrections below).
Not REJECT: every mechanical evidence claim in the unit verifies true (hashes, parse
diagnostic — reproduced byte-identically this session), every pinned Marlowe-semantics
citation I checked is accurate, the with-constants translation is faithful on every
expressed comparison (verified leg by leg against the pinned Semantics.hs), and the
false sentences are repairable in three comment/LIMITATIONS lines with no code change —
the same-round CU-170 precedent (REVISE for a false posture sentence with genuine
mechanical evidence), not a fabricated-evidence REJECT.

a6_confirmed: **true** — every locked-surface form the artifact uses is
authority-sanctioned (audited below, F-4) and the pre-lock parse failure is reproduced
and logged this session (identical first diagnostic line to VERIFICATION.md).

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md); date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
Reviewer is not the author lane.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol`
(791 lines; sha256 `d10ed118599a47634afd8975c83fe2ac4a776b8259fe9d55cc655d73dee6df67`,
re-verified this session — matches the ask's pin).

Corpus source: CC-0172 (Marlowe example — Atomic swap), `marlowe-lang/marlowe-cardano`
@ `99f432d8ef9dbd1b52b7fa089254de15913b490f`,
`marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml` (186 lines; sha256
`01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b`, re-verified this
session; read in full). Note: the local corpus checkout stores the pin under the
abbreviated directory `99f432d8ef9d/` — the full-pin path in the ask does not exist
literally; the file and hash at the abbreviated path match the row exactly. Apache-2.0.

---

## 1. Fidelity (blocking) — PASS, no findings

Every policy-bearing literal, branch, operator and state transition of the yaml's
`Initialize` `source:` contract (yaml 36-89) is present and exact:

- Amounts: `WS-OFFER-AMT 30000000` / `WS-COUNTER-AMT 25000000` (artifact 297-298) =
  `multiply: 1000000 times: 30/25` (yaml 40-42, 53-55). The fold is correctly grounded:
  `evalValue … MulValue lhs rhs -> eval lhs * eval rhs` at pinned
  `Semantics.hs:465-473` (read this session).
- Fences: `WS-OFFER-BY 1929587625000` (yaml 88) / `WS-SWAP-BY 1961123625000`
  (yaml 86) (artifact 299-302). The fence spelling is exact against the pinned When
  reduction (`Semantics.hs:620-630`, read this session): deposit arms require
  `WS-TO IS NOT LESS THAN WS-OFFER-BY → REJECT` ⇔ endTime < timeout = NotReduced =
  inputs applicable (artifact 488-490, 616-618); both close arms use the two-leg
  `WS-FROM`/`WS-MIN-TIME` fence ⇔ timeout ≤ startTime with the trimmed
  startTime = max(low, minTime) of `fixInterval` (`Semantics.hs:447-463`, read this
  session); the ambiguous span (startTime < timeout ≤ endTime) errors in Marlowe and
  rejects in the artifact on both arm families — decision-exact, as the banner claims.
- Timeout continuations: both `close` — rendered as CHECK-S1-TIMEOUT / CHECK-S2-TIMEOUT
  with the correct empty/close consequences (outer: accounts empty, refundOne returns
  Nothing — `Semantics.hs:527-539` read; inner: 30 ADA refund to the Ada provider's
  role payout via refundOne + giveMoney Party — `Semantics.hs:576-582` read).
- Deposit equality: account = party = role, token = ADA ("" / ""), quantity — all four
  legs of `applyAction` (`Semantics.hs:683-693`, read this session) are rendered per
  arm with the Role/Token constr dispatch (artifact 498-542, 623-667). Stage-mismatched
  inputs REJECT (artifact 444-447, 469-472) — correct: `ApplyNoMatchError →
  ApplyAllNoMatchError` errors the transaction (`Semantics.hs:786-796` read).
- Pay directions: 30 → Other provider, 25 → Ada provider, then close — rendered in the
  swap arm's settlement legs (payout ≥ 30+25 at the role-payout address, artifact
  702-713), grounded in Run.hs:1046/1056-1059 (read) and Export.hs:676-680 buildRoleDatum
  (read); the cross-account drain and no-continuation close are grounded in the Pay
  reduction `min(balance, amount)` (`Semantics.hs:599-616` read), giveMoney Party
  leaving the accounts (`:576-582`), applyAllInputs reducing to quiescence
  (`:758-790`), and outputValue = accounts total with no continuation on empty accounts
  (Run.hs:1030-1044, read).
- Role-token authorization: `value-spent-of-asset ≥ 1` per depositing role (artifact
  548-553, 673-678), grounded in the CLI's role extraction and per-role token output
  (Run.hs:1070-1075, 1091-1093, read).
- State transitions: stage 1 → 2 (offer deposit), 2 → close (counter deposit), 1 →
  close (outer timeout), 2 → close+refund (inner timeout) — all four present; the
  model datum/redeemer encodings are disclosed as model encodings (banner 72-115),
  which is the declared W6 model-translation subject selection (the compiled
  marlowe-semantics validator ships as a precompiled blob — verified:
  `Scripts.hs:9-10 marloweValidator = $(readPlutusScript "scripts/marlowe-semantics.plutus")`).
- Off-chain driver choreography (CreateWallet/Fund, Mint, Initialize/AutoRun,
  CheckBalance, Prepare, Withdraw — yaml 7-19, 21-27, 31-91, 95-185, 111-152, 165/177,
  all line-ranges verified against the yaml) dropped with disclosure (CBL-29) — the
  subject choice is the same one the sibling rows use and is banner-recorded.

No silent simplification found: every inexpressible leg is either keyed fail-closed
(CBL-28(b)) or disclosed one-directional (see F-1 for the one mis-recorded instance).
Purpose (spending, TAG 1) preserved (A9).

## 2. Surface legality (blocking) — PASS (F-4 audit)

Every construct is sanctioned; nothing invented; no cross-language leakage (A7 clean —
no imports, no embedded UPLC, no host-language paths; Semantics.hs/Run.hs citations
appear only as comment provenance, the precedented form):

- Locked tagged LINKAGE is the LOCK shape verbatim: `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / FILLER+`*>` slots / `03 TIME-RANGE USAGE
  POSIX-TIME-RANGE.` / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.`
  with SPENDING-REF TAG 0, TX-ID `PIC X(32) USAGE BYTE-STRING`, TX-INDEX
  `USAGE INTEGER` (artifact 359-386 vs LOCK:10-37, all 17 V3 TxInfo fields in order).
  LOCK sha256 re-verified `e04afa5e…e3c`.
- No `SCRIPT-PURPOSE.` on the tagged linkage — correct CBL-04; purpose in the banner
  (artifact 8).
- `03 SWAP-STATE USAGE DATA OPTIONAL.` without TAG: accepted precedent CU-142:268
  (`03 GAME-STATE USAGE DATA OPTIONAL.`); also CU-014/017/019/048/055/111/135/138/143.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER`, nested inside WHEN arms
  and on WORKING-STORAGE `USAGE DATA` bind targets, including nullary `WHEN CONSTR 2 ()`:
  FC05 `ref.cabol:68-88` canonical shape + CU-142:280-310, 424-435 (accepted);
  `WHEN CONSTR n ()` in 12+ accepted units (CU-005/017/135/136/138/142/145/146/147/149…).
- `CALL` spellings all documented builtin registrations, verified at the campaign base
  commit (not just the working tree): `git show 2c2700dcc:src/cps/transform.ml`
  contains `count-tx-inputs-at-script` (:1337), `count-tx-outputs-at-script` (:1397),
  `sum-output-value-at-script` (:1512/1535), `sum-output-value-at-address` (:1544), and
  the registration table has `value-spent-of-asset`, `tx-valid-from`, `tx-valid-to`,
  `read-output-datum-field-int` (working tree transform.ml:3612-3626; arities read at
  2763-2815, 3177-3240, 3279-3297 — every call site's USING/RETURNING shape matches).
  `tx-valid-from` takes no USING params (transform.ml:2738-2746) — artifact calls it
  bare (artifact 408) ✓.
- `FUNCTION EQUALS-BYTES` — GRAMMAR §6 catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`) + 20+ accepted units.
- `COMPUTE WS-PAID-NEEDED = WS-OFFER-AMT + WS-COUNTER-AMT` — GRAMMAR:143
  (`COMPUTE <identifier> = <arithmetic-expression>`) + accepted CU-007:271 (`* 2`),
  CU-205:181-188 (`*`, `-`, `/`).
- `VALUE x""` / `VALUE SPACES` placeholders — CBL-30(3) CU-084 spelling; `x""`
  in 8+ accepted units; CBL-22 PIC conventions respected (`S9(18) USAGE COMP-5`
  times/amounts, `X(28)` hashes/currency, `X(32)` tx-id).
- Word relationals only (`IS LESS THAN`, `IS NOT LESS THAN`, `IS EQUAL TO`,
  `IS NOT EQUAL TO`, `IS OMITTED` — bare `IS OMITTED` in 14 accepted non-W6 units);
  no C-family operators outside comments (awk audit, 0 hits).
- CBL-01/02/05/06/07/20/21/23/24 all mechanically verified: divisions in order +
  `END CONTRACT CU-172-MARLOWE-ATOMIC-SWAP.`; 0 tabs; no code before col 8; 456
  col-7 `*` comment lines; verb-noun paragraphs; every non-rejecting path flows to the
  single `ACCEPT.` (artifact 424); distinct REJECT reason literal on every rejection
  branch; single self-contained file.

## 3. Idiomaticity (quality) — PASS with non-blocking nits (F-3)

Reads like the canonical set: numbered policy-step comments per arm, banner datum-shape
documentation (FC05 long form), CU-089/CU-136 deadline idiom via the effective-endpoint
probes (CU-089:163-164, CU-136:205-207 verified). Nits in F-3 below; none rise to
REVISE.

## 4. Honesty (blocking) — ONE BLOCKING FINDING (F-1)

Everything else audited clean:

- Provenance: artifact header fields (artifact 1-12) all present and correct;
  `reviewer: queued` (+ precedented parenthetical — CU-142 carries the identical
  spelling) is correct for a first round; lane `w6-cu-0172-cabol` follows the
  accepted W5 lane-id convention (`w5-cu-028-cabol` accepted in
  reviews/w5-r2/CU-028…cabol, which checked the convention against CU-008/CU-013/CU-027).
- VERIFICATION.md's mechanical gate reproduces byte-identically (see §6).
- As-shipped claims verify TRUE against the code (this is what CU-170's round-1
  finding falsely claimed, so I traced it): with `WS-ROLE-CURRENCY` SPACES the deposit
  arms reject at the role-token leg (value-spent-of-asset reads 0 → `IS LESS THAN 1`,
  artifact 551-553, 676-678); the stage-2 timeout rejects at the payout leg
  (sum at a SPACES address reads 0 < 30, artifact 780-782); the stage-1 close's
  count==0 leg passes vacuously under the SPACES hash — and the banner says exactly
  that, in advance (artifact 184-189), the CU-169-accepted disclosure pattern.
- Pinned-repo citations spot-audited at the pin, all accurate: Semantics.hs 430
  (MarloweParams rolesCurrency), 447-463 (fixInterval), 465-473 (evalValue),
  527-539 (refundOne), 576-582 (giveMoney), 599-616 (Pay), 620-630 (When),
  683-693 (applyAction), 758-790 (applyAllInputs), 821-822 (TEUselessTransaction);
  Types.hs 122-127 (Party), 154-155 (inclusive TimeInterval), 170 (Token), 310-316
  (State.minTime), 1118/1120 (InputContent/Input wire tags), 376-377 (Input);
  Run.hs 1030-1044, 1046, 1056-1059, 1070-1075, 1091-1093, 1100-1112; Export.hs
  676-680; Scripts.hs 9-10; transform.ml 2733-2741 (infinite-bound runtime error —
  the docstring at 2733-2737 confirms).
- LIMITATIONS cabol entries map one-to-one onto banner records and onto code.

F-1 is the one place the record misstates the artifact's own enforcement (below).

## 5. License/provenance (blocking) — PASS

Header block complete (row id, repo, full pin, path, source sha256, Apache-2.0, base
commit, date, lane, reviewer) — artifact 1-12; SOURCE.md agrees and its sha256 claim
verified. Apache-2.0 needs no license-hygiene escalation (A8). CONTRACT-ID derived
from the unit id (CBL-20).

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

Reproduced this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol:359:36
… 359 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.  … Error: Unknown keyword '0'
EXIT=1
```

Exit 1; first diagnostic line byte-identical to VERIFICATION.md line 14; mechanical
state `parse-rejected-route-prelock` correct. The rejected form is the locked
`USAGE DATA TAG 0` on the SCRIPT-CONTEXT line — the identical rejection LOCK itself
suffers (style-guide A6 caveat: LOCK exits 1 `Unknown keyword '0'` at 10:36), i.e. the
failure stems from a sanctioned locked form, not an unsanctioned construct. With the
§2 sanction audit, both A6 conditions hold.

---

## Findings

### F-1 — BLOCKING (class 4 honesty / CBL-28): the net-acceptance-relation record is internally contradictory on the over-locking dimension — two sentences and one LIMITATIONS addendum assert what a third sentence (correctly) concedes is false

The artifact's advancing arm (CHECK-OFFER-DEPOSIT) ends with a one-directional locked
value leg:

```
601	           CALL "sum-output-value-at-script"
602	              USING WS-OWN-HASH WS-ADA-POL WS-ADA-NAME
603	                 RETURNING WS-OUT-LOVELACE
604	           IF WS-OUT-LOVELACE IS LESS THAN WS-OFFER-AMT
605	               REJECT BECAUSE "SWAP MUST KEEP THE 30 ADA OFFER"
606	           END-IF.
```

The stage+minTime restatement legs (artifact 575-592) pin the continuation **datum**
fields only (stage = 2, minTime = the fixInterval-trimmed value); they read no value.
Therefore a single-deposit tx that writes the correct continuation datum but locks
more than 30 ADA at the script passes every leg of the arm. The banner concedes this
correctly at artifact 252-257:

> "The advancing arm is decision-exact on every expressed comparison (fence, deposit
> equality, role authorization, census, stage+minTime restatement, locked value) and
> one-directional only on the >= locked value — **weaker only against an over-locking
> continuation the source would reject**."

(The source would reject it by the artifact's own grounding: the continuation output
value is the accounts total exactly — Run.hs:1030-1044, verified this session.)

But the same banner and the LIMITATIONS assert the opposite in three places:

1. artifact 221-223: "in this artifact **over-locking continuations are additionally
   caught by the stage+minTime restatement legs**)" — false; those legs bind datum
   fields (WS-OUT-STAGE/WS-OUT-MIN) and cannot see value.
2. artifact 265-267: "**In every configuration the artifact is never weaker than the
   source**" — false with the deployment constants substituted, by the banner's own
   252-257 concession.
3. LIMITATIONS.md ## cabol, line 11: "over-locking continuations are **caught only by
   the stage+minTime restatement legs**" — same false claim in the companion.

A controller reading the summary sentence (2) or either addendum (1)/(3) would
mis-record the cell as having no weaker dimension; the truthful statement exists only
mid-banner. This is the CU-170 round-1 class of defect (a false net-relation sentence)
at lower severity — here the accurate statement is present in the same record, and the
false ones are comment/LIMITATIONS lines — so REVISE with documentation-only
corrections, not REJECT.

**Exact corrections for the fresh revise lane** (documentation-only; no code change
required):

- (a) Artifact 215-223: delete the parenthetical "in this artifact over-locking
  continuations are additionally caught by the stage+minTime restatement legs",
  ending the sentence at "(the CU-170 disclosure." → "(the CU-170 disclosure; the
  stage+minTime restatement legs pin the continuation datum fields only and catch
  nothing about value)."
- (b) Artifact 265-267: replace "In every configuration the artifact is never weaker
  than the source:" with "With the deployment constants substituted the artifact's
  single weaker dimension is the one conceded above (an over-locking continuation the
  source would reject); as shipped, no placeholder-dependent leg accepts anything:" —
  keeping the following LINKAGE-boundary sentence (LD-C3) unchanged.
- (c) LIMITATIONS.md ## cabol line 11: replace "over-locking continuations are caught
  only by the stage+minTime restatement legs" with "over-locking continuations are not
  caught (the restatement legs pin datum fields only) — the advancing arm's single
  weaker dimension vs the source".

Alternative for (b) only: the revise lane may instead make the summary true in code —
the arm already pins `count-tx-outputs-at-script == 1`, so tightening artifact 604 to
`IF WS-OUT-LOVELACE IS NOT EQUAL TO WS-OFFER-AMT` pins the continuation value exactly
(the lane itself flagged "== vs >= … reviewer may reconcile", LIMITATIONS.md:18; the
source-faithful spelling per Run.hs:1030-1044 is ==; >= was chosen for the
coin-selection rationale at Run.hs:1100-1112, which I could not confirm ever inflates
a script continuation output). Either branch resolves F-1; corrections (a) and (c)
are required in both branches.

### F-2 — Non-blocking recording observation (controller followup, not an artifact defect)

The `## cabol` section of the unit's LIMITATIONS.md carries the per-gap bullets but no
explicit one-sentence "Net acceptance relation (CBL-28): …" summary, which accepted
precedent CU-142's cabol section carries (CU-142 `LIMITATIONS.md:21`) and CBL-28's
DON'T clause asks of every language section. The substance is present in the artifact
banner (246-270, modulo F-1), and the lane is barred by its one-artifact-file law from
writing LIMITATIONS.md (its own entry says so). Same-round sibling adjudication
(CU-169 review F-6) treats this as a one-line controller followup when assembling the
next LIMITATIONS revision; recorded here for the controller. When applied, fold the
F-1(c) correction into the same edit.

### F-3 — Idiomaticity nits (non-blocking)

- `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (artifact 368) is declared but unused — the
  timing legs go through the CALL probes. CU-089:113 does exactly the same
  (declare + probe), and the same-round CU-169 review noted the identical nit as
  convention-consistent; noting for completeness only.
- Banner yaml anchors for two role references point at the `to:` keys instead of the
  `role_token` lines: artifact 303 cites "yaml 39, 47, 52, 70, 82" but the role_token
  lines are 39, 47, 52, 72, 84 (70 and 82 are the `to:` lines); likewise banner 314
  cites "yaml 53-55" for the second deposit's token where the of_token block is 56-58.
  Cosmetic citation imprecision; the policy content (which roles, where) is correct
  everywhere and every other line-range citation I checked (36-89, 37-47, 40-42, 48-87,
  62-85, 62-67, 76-79, 86, 88, 7-19, 21-27, 31-91, 95-185, 111-152, 165/177) is exact.
- `PIC X(57)` payout-address width has no accepted-wave precedent (only the W6
  siblings CU-170/174/175/182 use it); it is banner-disclosed as the CU-170 spelling,
  is generic grammar-legal `PIC X(n)`, and 57 bytes covers the longest Shelley address
  — noted, not a deviation from any accepted precedent.

---

## Checks run (all executed during this review)

1. `shasum -a 256` on the artifact → `d10ed118…df67` (matches ask) and on the corpus
   yaml at the local abbreviated pin dir → `01153ef6…095b` (matches row); `wc -l` 186.
2. `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1,
   first diagnostic byte-identical to VERIFICATION.md:14 (`…cabol:359:36`),
   `Unknown keyword '0'` (§6 above).
3. Full reads: corpus yaml (186 lines), artifact (791 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK (sha256 re-verified
   `e04afa5e…e3c`), FC05 ref.cabol, FC00-FC07 directory listing.
4. Pinned-repo reads (99f432d8ef9d, read-only): Semantics.hs (428-473, 527-540,
   574-635, 680-695, 756-800, 818-824), Semantics/Types.hs (122-127, 154-156,
   168-172, 310-317, 374-379, 1116-1122), marlowe-cli Run.hs (1028-1046, 1054-1076,
   1089-1095, 1098-1113), Export.hs (674-681), Scripts.hs (1-14).
5. Compiler-source reads: working-tree transform.ml (1337-1544 registrations context,
   2733-2746 tx-valid-from, 2763-2815 value-spent-of-asset / count-tx-inputs-at-script,
   3177-3240 sum-output-value-at-address/script, 3279-3297 read-output-datum-field-int,
   3612-3626 registration table) and base-commit verification
   `git show 2c2700dcc…:src/cps/transform.ml` (probe names present) and
   `git show 2c2700dcc…:src/cps/transform_expr.ml` (EQUALS-BYTES, 4 hits);
   `git log --oneline -1 2c2700dcc…` → "review(stage0): accept finite R4 exit
   correction".
6. GRAMMAR: EQUALS-BYTES at `docs/CABOL - Formal Grammar Specification.md:210`;
   COMPUTE at :143.
7. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/`:
   `WHEN CONSTR n ()` (12+ accepted units incl. CU-005/017/142/146), `FUNCTION
   EQUALS-BYTES` (20+ incl. CU-040/142), `VALUE x"` (8+ incl. CU-040/205),
   `USAGE DATA OPTIONAL` without TAG (CU-142:268 + 9 others), bare `IS OMITTED`
   (14 accepted units), COMPUTE (CU-007:271, CU-205:181-188), deadline idiom
   (CU-089:163-164, CU-136:205-207), `sum-output-value-at-address` (CU-132:514),
   lane-id prefix (`w5-cu-028-cabol` accepted in reviews/w5-r2/CU-028…cabol),
   reviewer-field parenthetical (CU-142 identical), `PIC X(57)` (W6 siblings only),
   net-relation sentence precedent (CU-142 LIMITATIONS.md:21).
8. awk fixed-column audit: 0 tabs; no code before col 8; 456 col-7 comment lines;
   divisions + `END CONTRACT` present; no C-family operators outside comments.
9. yaml line-citation audit against `grep -n` of the yaml (role_token lines 39/47/52/
   60/69/72/81/84; to: lines 70/82) → F-3 nit.
10. Same-round context reads (convention only, not verdict inputs for the artifact's
    own merits): reviews/w6-r1/CU-169…cabol/REVIEW.md (ACCEPT; F-6/F-7 adjudications),
    reviews/w6-r1/CU-170…cabol/REVIEW.md (REVISE F-1 calibration),
    reviews/w5-r1 + w5-r2/CU-028…cabol/REVIEW.md (net-relation precedent).

## What I did NOT check

- Did not run dune/make (forbidden by the ask); the parse gate used the existing
  `_build/install/default/bin/cabol` snapshot binary — which was present and current
  enough to reproduce the recorded diagnostic exactly.
- Did not execute any corpus code; corpus root accessed read-only.
- Did not review the four non-cabol sibling artifacts of this unit (pascard, adabasic,
  karda, cardalog) — separate review cells; their LIMITATIONS sections were read for
  context only.
- Did not verify SOURCE.md's "5/5 provenance_ok" lane claims beyond the yaml sha256
  and header fields testable from here.
- Did not determine whether cardano-cli coin selection can legitimately inflate a
  script continuation output (the == vs >= question the lane flagged): the relevant
  cardano-coin-selection library is not in the pinned snapshot's marlowe sources I
  read; F-1's mandated corrections do not depend on the answer.
- Did not run any post-lock/locked route (none exists at the base commit; route
  behavior is not the legality test per the ask — A3 judged by sanction).
