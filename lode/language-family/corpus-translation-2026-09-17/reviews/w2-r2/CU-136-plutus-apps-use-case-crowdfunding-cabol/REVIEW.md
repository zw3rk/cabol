# Senior re-review (W2 round 2, final) — CU-136-plutus-apps-use-case-crowdfunding × cabol

**VERDICT: ACCEPT** — coverage state **accepted-pending-route** (A6 both limbs
confirmed, §4). The single round-1 blocking finding F-1 (Collect upper fence off by
one millisecond; `IS GREATER THAN` admitted the collection-deadline millisecond the
source's half-open `[deadline, collectionDeadline)` window excludes) is corrected
**exactly as prescribed**, in the artifact and in both text companions, with no
collateral edits to any other policy-bearing line (full-file diff, §1). All six
rubric classes pass on the revised bytes (§3). The base-commit route still rejects
the locked surface — exit 1 at 117:36 reproduced byte-identical this session (§4) —
and every rejected form is authority-sanctioned, so per rubric §5 the artifact is
accepted-pending-route, never weakened to the pre-lock route.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.cabol`
  — 226 lines (`Read`), sha256 `7044e55ed08807dbd299d77bf7b2ac07a9fc3c283c5eff9b53ebc134509c7143`
  (my `shasum -a 256` run) = the ask's recorded hash = `coverage.jsonl` CU-136/cabol
  `artifact_sha256`. Round-1 bytes were `d40b7f5e…d4ce` (round-1 SHA256SUMS:1); the
  revise changed them as expected. `git status --porcelain` on the unit dir is empty;
  the revise is committed at `811403f23` (W2 revise round 1, L-5).
- **Source of record:** corpus checkout `…/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`,
  sha256 `1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45` (round-1
  run, pinned in round-1 SHA256SUMS:9; artifact header :6 and `SOURCE.md`:9 unchanged —
  `SOURCE.md` hash `bf77068c…a88b` identical to the round-1 pin, my run).
- **Companions audited as claims, credited as none:** `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` (hashes in SHA256SUMS). Bias control (plan §9): the translator's
  self-report is not in the repo and was not requested or reconstructed.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max; review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). Review executed **2026-09-26**. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W2 RE-REVIEW round 2 (campaign plan
  L-5: revise round 1 of ≤2) — the final round for this artifact. Not the author
  lane; not the round-1 reviewer instance (fresh context; round-1 dossier read as
  evidence, its conclusions re-derived where cited). Round-1 log entry confirmed:
  `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `w2-r1-CU-136-…-cabol`,
  verdict REVISE, reviewer_model moonshot-kimi/k3 (my `grep`/`python3` read).

## 1. Round-1 correction verification — F-1 applied exactly (all five prescriptions + the optional tidy)

Method: `git diff 908fdbacc..HEAD` (round-1 authoring commit → revise commit
`811403f23`) over the artifact and companions, checked line-by-line against the
round-1 dossier's "Exact corrections" list (w2-r1 REVIEW.md §1, items 1–5 + §4
optional tidy). The diff touches **only** the F-1 regions in the cabol artifact;
the sibling-language LIMITATIONS sections carry the analogous unit-level text
correction (their own reviews' scope).

1. **Operator (correction 1):** artifact :207 now reads `IF WS-VALID-TO IS NOT LESS
   THAN WS-COLLECT-DDL` (diff hunk: `- IF WS-VALID-TO IS GREATER THAN …` /
   `+ IF WS-VALID-TO IS NOT LESS THAN …` — the one-word change, nothing else in the
   PROCEDURE DIVISION). Sanction re-verified: `docs/CABOL - Formal Grammar
   Specification.md`:172 `( IS [ NOT ] { LESS THAN | < } )` (my `grep`); same-wave
   same-repo precedent `CU-138-…-escrow.cabol`:259-260 (`CALL "tx-valid-to"
   RETURNING WS-VALID-TO` / `IF WS-VALID-TO IS NOT LESS THAN WS-ESCROW-DEADLINE`,
   my `sed -n 255,265p` read). **Applied exactly.**
2. **Banner interval reading (correction 2):** :31-37 now pin
   `ValidityInterval.interval campaignDeadline campaignCollectionDeadline (125-127)`
   as "the half-open window [deadline, collectionDeadline): closed (inclusive)
   bottom, open (exclusive) top via toUpperBound (ValidityInterval.hs:53-54, 67-70,
   105; containment compares inclusive endpoints, Interval.hs: 410, 261-263, 178)".
   The "closed at both ends" sentence is gone. **Applied exactly** (citations match
   the prescription and re-verify against the pinned modules — §2).
3. **Banner time-helper mapping + VALIDATE-COLLECTION comment (correction 3):**
   banner :67-76 now reads "The open top of the half-open collection window has no
   VALIDATE spelling; it is materialized with the CALL "tx-valid-to" probe … under a
   strict reject guard: the spend is rejected when that bound is at or past the
   collection deadline (IS NOT LESS THAN), so the comparison is decision-exact — and
   the probe errors at runtime on a PosInf bound, where the source's containment
   also fails (CU-089)". The "closed upper end" phrase is gone; "decision-exact" is
   retained and is now **true** (post-fix semantics, §3 class 1). Comment :194-201
   (VALIDATE-COLLECTION leg 2) now reads "must stay strictly below the collection
   deadline — the source window is half-open [deadline, collectionDeadline), so a
   bound at or past the deadline rejects (IS NOT LESS THAN strict guard; …)".
   **Applied exactly.**
4. **LIMITATIONS.md cabol fence bullet (correction 4):** :23 re-describes the fence
   as "decision-exact for finite bounds … under a strict-top guard … spelled IS NOT
   LESS THAN, matching the source's half-open [deadline, collectionDeadline) window
   (ValidityInterval.hs:53-54, 67-70, 105; … Interval.hs:410, 261-263, 178)", PosInf
   probe-error sentence standing. **Applied exactly.**
5. **LIMITATIONS.md cabol net-relation bullet (correction 5):** :25 keeps "neither
   weaker nor stronger" and now states it "rests on the corrected Collect upper
   fence: the round-1 artifact's IS GREATER THAN guard admitted the
   collection-deadline millisecond (1 ms fail-open at the half-open window top …)
   and was corrected to IS NOT LESS THAN in W2 review round 1". The round-1 corner
   is recorded as corrected, verbatim honest history. **Applied exactly.**
6. **Optional tidy (round-1 §4):** LIMITATIONS.md cabol :24 (NegInf corner) now reads
   "the locked IS AT OR AFTER verb pins the same outcome there (phase8 LD-C3:
   infinite or malformed lower bounds reject) — pinned reject on that corner,
   decision-exact (round-1 text called this corner unpinned; over-cautious, tidied
   in W2 review round 1)". LD-C3 rule text re-verified this session
   (`lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`,
   LD-C3 entry at :73: "IS AT OR AFTER requires the validity interval to start at or
   after the deadline. … infinite or malformed lower bounds reject"). **Applied.**

No correction is missing, none is applied differently. Non-correction regions are
byte-identical to the round-1-reviewed bytes (diff shows no other cabol-artifact
hunks), so the round-1 verdicts of "verified exact" on the remaining fidelity
inventory (redeemer dispatch :174-183, datum-required guard :169/:185-186, refund
lower fence :221-222, collect lower fence :203-204, signature legs :210-211/:223-224,
parameter relocation disclosure, off-chain exclusion) stand without re-litigation;
the source facts underneath them are re-spot-checked in §2.

## 2. Source-fact re-verification (the pins F-1 rests on)

All from the pinned corpus checkouts, read-only, this session:

- `ValidityInterval.hs` (plutus-apps `dbafa0ff`, sha256 `6e95be23…f0c48` round-1
  run): :53-54 "'ValidityInterval' is a half open interval. Closed (inclusive) on
  the bottom, open (exclusive) on the top"; :67-70 "`interval a b` … In math.
  notation: [a,b)"; :100 `toLowerBound (Just v) = LowerBound (Finite v) True`;
  :105 `toUpperBound (Just v) = UpperBound (Finite v) False`; :110 `toPlutusInterval`
  (my `sed -n 50,70p` / `sed -n 95,112p` reads). → The artifact's corrected banner
  citations are accurate.
- `Crowdfunding.hs`: :125-127 `collectionRange cmp = ValidityInterval.interval
  (campaignDeadline cmp) (campaignCollectionDeadline cmp)`; :131-132 `refundRange
  cmp = ValidityInterval.from (campaignCollectionDeadline cmp)`; :154-160
  `validCollection` = `toPlutusInterval (collectionRange campaign)
  \`Interval.contains\` txInfoValidRange` + `txSignedBy` owner (my `sed -n 124,133p`
  / `sed -n 154,161p` reads).
- plutus `Interval.hs` (`c3077e3665ff`, sha256 `9e3da7bc…b69b35` round-1 run): :410
  `contains (Interval l1 h1) (Interval l2 h2) = l1 <= l2 && h2 <= h1`; :178
  `inclusiveUpperBound (UpperBound (Finite x) False) = Finite $ pred x` (my
  `sed -n 405,412p` / `sed -n 176,180p` reads).

Consequence (the semantics of the fix): source Collect accepts iff the tx range's
inclusive upper bound ≤ collectionDeadline − 1 (open top converts to `pred`).
Artifact `tx-valid-to` returns the closure-adjusted effective upper bound (closed
u → u, open u → u−1; substrate registry `src/cps/transform.ml`:3572 re-verified by
`grep`, semantics doc `src/cps/transform_v3_helpers.ml`:2099-2120 per round-1 read)
and now rejects iff that bound ≥ collectionDeadline (`IS NOT LESS THAN`). Accept
condition both sides: effective upper ≤ collectionDeadline − 1 — **decision-exact
for finite bounds**. PosInf: source containment fails (PosInf ≰ Finite), the probe
errors — both reject. The corrected artifact decides exactly the source's on-chain
relation on the shared spend domain, as the banner and LIMITATIONS now claim.

## 3. Six-class re-score on the revised bytes

1. **Fidelity (blocking) — PASS.** F-1 fixed exactly (§1); the fixed guard is
   semantically decision-exact (§2). All other policy-bearing lines are unchanged
   from round-1's verified-exact inventory. No new or residual fidelity gap.
2. **Surface legality (blocking) — PASS.** The only new surface token is the
   operator `IS NOT LESS THAN` — grammar-sanctioned (:172) with in-corpus accepted
   precedent (CU-138:260). Structural re-sweep this session on the revised file:
   zero tabs (`awk 'index($0,"\t")'` → 0); all division/paragraph headers at col 8
   (`grep -nE "^ {7}[A-Z]"` — :96,97,98,99,101,…); zero headers below col 8; 150
   full-line comments with `*` at col 7, zero malformed variants; three banner lines
   >72 cols (:5,:6,:12 — commit/sha256/reviewer lines, the accepted campaign
   convention per round-1 §2); foreign-token sweep over non-comment lines
   (`== != && || { } switch while for import COPY txInfo. datum. ctx. PROGRAM-ID
   REMARKS SCRIPT-PURPOSE GO TO STOP RUN SECTION.`) — only the two legitimate COBOL
   `WORKING-STORAGE SECTION.`/`LINKAGE SECTION.` headers, zero foreign hits. Locked
   LINKAGE/EVALUATE/VALIDATE forms byte-identical to round-1's sanctioned inventory
   (LOCK-shaped; LD-C3 verbatim normative extract re-read at the ledger's :68-100
   this session, including "TAG 1 on SPENDING-INFO is the one purpose declaration …
   SCRIPT-PURPOSE cannot accompany this linkage description" — the artifact conforms).
3. **Idiomaticity (quality) — PASS.** Register unchanged: numbered policy comments
   (CBL-23), banner documenting Constr tags and datum shape (CBL-03/CBL-15),
   qualified `OF` access, `TIME-RANGE` naming (CBL-18), distinct REJECT literals
   (CBL-07), WS-to-WS staging (CU-040 idiom), probe idiom explicitly attributed
   (CU-089/CU-135). The rewritten comments stay in the same FC04/LOCK register and
   now state the guard semantics more precisely. Nothing non-idiomatic to rewrite.
4. **Honesty (blocking) — PASS.** The round-1 misstatement is corrected everywhere
   it appeared (artifact banner + comment, LIMITATIONS :23/:25); the net-relation
   claim is now true and honestly records the round-1 corner as corrected;
   LIMITATIONS :24's tidy matches the LD-C3 rule text I re-read. VERIFICATION.md
   (regenerated 2026-09-26) records exit 1 and the 117:36 diagnostic — I reproduced
   both byte-identical (§4): recorded evidence is truthful, not fabricated. Every
   checkable companion claim I re-ran is true (hashes, diagnostics, precedents).
5. **License/provenance (blocking) — PASS.** Header A1 fields complete and unchanged
   (:1-12: unit-id, corpus-row CC-0136, repo, pin `dbafa0ff…`, path, source sha256
   verified, license Apache-2.0 — round-1 verified against the pinned checkout's
   LICENSE — purpose spending, base commit, date, lane, reviewer `queued`). SOURCE.md
   byte-identical to the round-1-reviewed file (hash matches the round-1 pin).
   `reviewer: queued` remains controller scope (A11/A12). Round-1's non-blocking
   observations stand (lane-token zero-padding and date-token conventions per
   accepted precedent; stale units.jsonl catalogue note for CC-0136 — controller
   hygiene, no reviewer action).
6. **Parse evidence (blocking) — PASS; A6 both limbs confirmed (§4).**

## 4. Parse evidence (reproduced this session)

- VERIFICATION.md cabol entry (:18-21, regenerated 2026-09-26): command
  `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`),
  exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line
  `…cabol:117:36: …cabol:117:36: Syntax error` with the caret excerpt on
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`.
- My reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.cabol`
  → **exit 1**; first diagnostic line byte-identical to the ask's recorded line and
  VERIFICATION.md's (`…:117:36: …:117:36: Syntax error`), caret on
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`, then `Error: Unknown keyword '0'` —
  the exact LOCK pre-lock failure signature (the diagnostic moved from round-1's
  110:36 to 117:36 because the corrected banner grew by seven lines; the failing
  line is the same locked LINKAGE form). The recorded evidence is truthful.
- A6 limb (a): every locked-surface form is authority-sanctioned — round-1 §2
  inventory (unchanged bytes) plus the operator sanction re-verified this session
  (grammar :172; CU-138:260). The pre-lock route's verb table knows only
  `IS AFTER`/`IS BEFORE` (`src/parser/parser.mly`:1869-1873, my `sed` read) and no
  `USAGE DATA TAG`, so rejection is the expected route behavior, not an artifact
  defect.
- A6 limb (b): parse failure reproduced and logged — this section + VERIFICATION.md.
  **a6_confirmed: true.** Coverage state: **accepted-pending-route** (rubric §5).

## Checks run (this session, all from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on the revised artifact → `7044e55e…7143` = ask's recorded hash =
   coverage.jsonl CU-136/cabol `artifact_sha256`.
2. `shasum -a 256` on SOURCE.md (`bf77068c…a88b` = round-1 pin, unchanged),
   LIMITATIONS.md (`4bd26d28…ccdc`, changed by the revise), VERIFICATION.md
   (`08569fd7…8f13`, changed by the revise).
3. `git diff 908fdbacc..HEAD` on the artifact + LIMITATIONS.md + VERIFICATION.md —
   full diff read; cabol-artifact hunks confined to the five F-1 regions.
4. `git status --porcelain` on the unit dir — clean; revise committed at `811403f23`.
5. `_build/install/default/bin/cabol parse <artifact>` → exit 1, first diagnostic
   byte-identical `…:117:36: …:117:36: Syntax error`, caret + `Unknown keyword '0'`.
6. Authority re-hashes: LOCK `e04afa5e…79e3c`, PHASE8 `454ed2ab…f9bf4`,
   REVIEW-RUBRIC `cf881b7a…cc45`, sections/cabol.md `27ff76ce…8b73` — all match the
   round-1 pins.
7. Pinned-module spot re-reads (corpus, read-only): ValidityInterval.hs :50-70,
   :95-112; Crowdfunding.hs :124-133, :154-161; plutus Interval.hs :405-412,
   :176-180 — the F-1 source facts and the corrected banner citations re-verified.
8. Grammar + precedent: `grep` "IS [NOT] LESS THAN" in `docs/CABOL - Formal Grammar
   Specification.md` (:172, :174); `sed -n 255,265p` CU-138 escrow artifact
   (`CALL "tx-valid-to"` + `IS NOT LESS THAN` at :259-260).
9. LD-C3 acceptance rule re-read:
   `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
   LD-C3 entry (:73, rule text :68) — "IS AT OR AFTER … infinite or malformed lower
   bounds reject"; "TAG 1 on SPENDING-INFO … SCRIPT-PURPOSE cannot accompany".
10. Substrate spot-checks (read-only): `grep '"tx-valid-to"' src/cps/transform.ml`
    → :3572; `sed -n 1867,1875p src/parser/parser.mly` — pre-lock verbs only.
11. Structural greps on the revised artifact: zero tabs; col-8 Area A headers; 150
    col-7 comments, zero malformed; 3 banner lines >72 (:5,:6,:12); foreign-token
    sweep over non-comment lines — zero foreign hits.
12. Ledger reads (read-only, no writes): coverage.jsonl CU-136/cabol row (sha256,
    diagnostic, parse_exit 1, `parse-rejected-route-prelock`, "REVISE (W2 round 1) —
    corrections applied; round-2 re-review queued"); review-log.jsonl round-1 cabol
    entry (`w2-r1-CU-136-…-cabol`, REVISE, moonshot-kimi/k3, a6_confirmed true).

## What I did NOT check

- No builds (`dune build`/`make` forbidden and not run); no corpus code executed
  (corpus reads were file reads only). The parser binary is the installed pre-lock
  one (`_build/install/default/bin/cabol`); it reported no missing/stale executable.
- I did not execute compiled UPLC (no compile route exists for the locked surface at
  the base commit); semantic claims derive from the pinned Haskell sources and the
  substrate's documented lowering, cited above.
- Sibling languages' revised artifacts/LIMITATIONS sections were noted in the diff
  as carrying the analogous text correction but are their own dossiers' scope.
- The `reviewer:` header token fill and the coverage-row verdict update are
  controller scope (A11/A12).

## Findings summary

- **No findings.** Round-1's single blocking finding F-1 is corrected exactly as
  prescribed (five of five prescriptions plus the optional NegInf tidy); all six
  rubric classes pass on the revised bytes; parse evidence is reproduced and
  truthful; **a6_confirmed: true** → verdict **ACCEPT**, coverage state
  **accepted-pending-route** (the pre-lock route still rejects the sanctioned locked
  surface; never weaken the artifact to satisfy it, rubric §5).
- Observations carried from round 1 (non-blocking, unchanged): redeemer empty-bind
  arity-blindness is the sanctioned accepted idiom (CU-005 first); lane-token
  zero-padding / date-token conventions per accepted precedent; stale units.jsonl
  catalogue note for CC-0136 (controller hygiene).
