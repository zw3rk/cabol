# REVIEW — CU-161-plinth-plutarch-comparison-smart-tokens- x cabol (W7 L-5 escalation confirmation)

**Verdict: REVISE** — the CODE half of the controller-applied fix is present, complete and
source-correct on the final bytes, but the r2-ordered WORDING amendments were NOT applied, and
both the controller's fix description and coverage.jsonl's `controller_fix` field assert wording
updates ("banner + net-relation records updated") that are not in the bytes. Not REJECT: the code
fix is genuinely applied (git diff shows exactly the four prescribed hunks), the bounded change
introduces no new defect, and nothing was fabricated or hidden — the gap is an unapplied part of
the prescription plus an inaccurate record, the same good-faith profile the r2 reviewer granted
the lane. But ACCEPT requires "fix verified correct AND complete"; the r2 reviewer's own
ACCEPT-candidate precondition was "a bounded code change plus the two wording amendments" —
only the code change landed.

**Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — fourth-substitution review provider (CLAUDE.md); date 2026-10-02;
campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; task W7 L-5 escalation
confirmation (W4 CU-130-karda precedent). Reviewer is not the author lane; neither the
controller's description nor the r2 finding was taken on trust — both were re-verified against
the pinned sources and the final bytes.

**Inputs:** artifact
`examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol`
(final bytes, sha256 `d1c84f8a2f1251432f276159559f085f2115ab54a8898a93b4b8fb3d8f2a4562`,
re-hashed by me; equals the git HEAD `6d6014306` blob and coverage.jsonl's pin);
r2 dossier `…/reviews/w7-r2/CU-161-plinth-plutarch-comparison-smart-tokens--cabol/REVIEW.md`
(read in full); pinned source
`…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/SmartTokens/Contracts/ProgrammableLogicBase.hs`
(sha256 re-hashed = pin `3720864b…a91d6a0`) and the Plinth twin
`ProgrammableLogicBasePlinth.hs` (sha256 re-hashed = r2 pin `e6df9729…51161`);
companions LIMITATIONS.md / SOURCE.md / VERIFICATION.md; registry
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only); git lineage
`0a6db8879` (r2-reviewed bytes, `08d15178…33ae5f`) → `6d6014306` (final bytes).

---

## 1. The code fix — PRESENT, COMPLETE, byte-verified

`git diff 0a6db8879 6d6014306 -- <unit dir>` shows EXACTLY four hunks in the `.cabol` and
NOTHING else in the unit directory (all four sibling artifacts, SOURCE.md, VERIFICATION.md,
LIMITATIONS.md unchanged):

1. `+          05 WS-R-NEXT             PIC S9(18) USAGE COMP-5 VALUE 0.` — declared inside
   `WS-REDEEMERS-WALK` (01 at `.cabol:251`), final line `.cabol:257`. `cat -A` on :251-258:
   byte-shape identical to the sibling 05s (indent 10, same PIC clause, no trailing whitespace).
2. `+           COMPUTE WS-R-NEXT = WS-R-TARGET + 1` — final `.cabol:445`, immediately after
   `COMPUTE WS-R-TARGET = WS-LENGTH-INPUT-IDXS` (:444), exactly where the r2 correction placed it.
3. `-              IF WS-R-STEP IS GREATER THAN WS-R-TARGET` →
   `+              IF WS-R-STEP IS EQUAL TO WS-R-NEXT` — final `.cabol:457`.
4. `-                       "SPEND PURPOSE AFTER THE CLAIMED INPUTS"` →
   `+                       "SPEND PURPOSE IMMEDIATELY AFTER THE CLAIMED INPUTS"` — final
   `.cabol:460`. Grep over the whole unit directory: the old message has ZERO hits.

The untouched neighbors are confirmed byte-identical (no diff hunks there): the n<1 reject
(:441-443), the target-entry check (:450-456, `IF WS-R-STEP IS EQUAL TO WS-R-TARGET` …
`REJECT "REDEEMER NOT AT A SPEND PURPOSE"` … `MOVE 1 TO WS-R-FOUND`), and the missing-target
reject (:464-467).

## 2. Correctness against the pinned source — re-derived by me, the r2 finding CONFIRMED

- `ProgrammableLogicBase.hs:1017-1031` (read from the pinned bytes this session):
  `isLastSpend # (dropFast # (n - 1) # pto rdmrs)`. `dropFast (n-1)` leaves the entry at
  0-based index n−1 at the head; `constrIdx #== 1` must hold else `perror` (:1027). Then :1029 —
  `pelimList (\x _ -> isNonSpend (pfstBuiltin # x)) (pconstant True) (ptail # redeemers)` —
  on the TAIL: empty tail → `pconstant True`; non-empty → the head of the tail (0-based index n)
  must be non-spend, and `_` IGNORES everything after it. `isNonSpend` is non-recursive; there is
  no self-reference. **Exactly ONE following entry is checked — the r2 finding is correct**, and
  the pre-fix `GREATER THAN` walk (rejecting any later spend) was strictly stronger than the
  source, a real acceptance-set divergence.
- Plinth twin `ProgrammableLogicBasePlinth.hs:584-598`, one-shot check at :596:
  `matchList' rest True (\nextPair _ -> not (isSpendingPurpose …))` — head of rest checked,
  tail `_` ignored; empty rest → True. Identical one-shot shape. (The r2 citation ":591-596"
  points at this same matchList' block.)
- Fixed-artifact mapping re-derived: walk steps are 1-based (s = 0-based s−1). Target check
  fires at step n → 0-based n−1 must be spend ✓ (= source head-of-dropped-list). Next check
  fires at step n+1 (`WS-R-NEXT = WS-R-TARGET + 1`) → 0-based index n must be non-spend ✓ (=
  source head-of-tail). Map of exactly n entries → step n+1 never reached → no reject ✓ (=
  `pconstant True` on empty tail). Entries at 0-based index > n unchecked ✓ (= `_`). n<1 reject
  before the walk ✓ (= dropFast non-termination). Fewer than n entries → `WS-R-FOUND` stays 0 →
  missing-target reject ✓ (= `phead` of empty / twin's `matchList' bl False`). The two IF blocks
  are mutually exclusive per iteration (TARGET ≠ NEXT always). **The rendered leg is now
  verdict-equivalent to the source.**

## 3. No new defect from the bounded change — CHECKED, clean

- Fixed-column audit (awk over the whole file): every CHANGED line ≤ 80 columns; the only
  >80 line in the file is the pre-existing banner line 6 (87 chars, untouched by the diff,
  present in the r2 bytes). Changed lines keep Area-B col-12+ indent matching their context.
- `WS-R-NEXT`: one declaration, two uses (:445, :457), no name collision anywhere in the file.
- The old REJECT literal is fully replaced (zero hits); the REJECT-reason set otherwise
  untouched.
- The per-step `data-constr-tag` CALL, walk order, and surrounding paragraphs are unchanged
  (no hunks); the banner note "The ScriptPurpose tag of each entry key is read per step"
  (:249-250) still matches the code.

## 4. Mechanical gate — REPRODUCED

`_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol`
→ **exit 1**, first line `error: [CABOL-SYNTAX-ERROR] …/CU-161-…cabol:263:36`,
`Error: Unknown keyword '0'` on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — the LOCK-class
pre-lock rejection (A6 evidence, not a defect; the cell's record says
`parse-rejected-route-prelock`, NOT parsed-clean, so nonzero is the expected posture). The
262→263 shift from r2 is exactly the one added declaration line before the LINKAGE section.
VERIFICATION.md's recorded diagnostic (:14) is a verbatim 200-character prefix of my reproduced
first line (verified programmatically: equal strings).

## 5. coverage.jsonl row — hash/parse CONSISTENT; controller_fix wording claim FALSE

The cabol row pins `artifact_sha256 d1c84f8a…a4562` (= my on-disk hash = git HEAD blob),
`parse_exit 1`, `parse_state parse-rejected-route-prelock`, diagnostic `…cabol:263:36` —
all four match the bytes and my reproduction. But its `controller_fix` field ends
"…banner + net-relation records updated" — that clause is contradicted by the bytes (see §6).

## 6. THE GAP — the r2-ordered wording amendments were NOT applied

The r2 correction's bullet list had five sub-items; three (code) are applied, two (wording)
are not:

- **Banner `.cabol:128-136` and step-4 code comment `.cabol:432-440`: the prescribed
  replacement was not made.** Both still read "every later entry's purpose tag must differ
  from 1" (verbatim at :132-133 and :437-438 — grep-confirmed; the phrase "immediately
  following" appears nowhere; "IMEDIATELY"/"immediate" occurs only inside the REJECT literal
  :460). These lines sit outside the diff's hunks (banner within unchanged lines 1-256;
  comment = r2 :431-439 shifted +1 by the declaration). The comment now mis-describes the
  artifact's OWN code — the code checks exactly one following entry while the description
  says every later one — and still attributes the stronger check to source lines 1017-1031.
  This is the same mis-description family the r2 review convicted as limbs of blocking F-1.
- **Net-relation re-derivation (r2 bullet 5: banner :174-186, LIMITATIONS.md line 20): not
  done** — no diff hunks anywhere in LIMITATIONS.md or the banner net-relation paragraph.
  Substantively, the strictly-weaker claim is now TRUE (the code change eliminated the
  strengthening direction, so the claim "may stand" exactly as the r2 reviewer conditioned);
  this omission is a prescription-completeness item, not a false claim.
- **Record inaccuracy:** the controller's fix description and coverage.jsonl's
  `controller_fix` field both assert the banner/net-relation records were updated. They were
  not. The record must match the bytes.

## Round-3 corrections (exact)

1. Banner `.cabol:128-136`: replace "every later entry's purpose tag must differ from 1"
   (:132-133) with the r2-prescribed wording — "the immediately following entry (0-based
   index n), if present, must not carry the spend purpose tag 1 — the source's check reads
   exactly one following entry (pelimList head-of-tail, source:1029; the Plinth twin agrees,
   ProgrammableLogicBasePlinth.hs:591-596); entries after the immediate next one are
   unchecked, as in the source".
2. Step-4 code comment `.cabol:432-440`: same replacement at :437-438.
3. Per r2 bullet 5, re-derive the net-relation sentence (banner :174-186 and LIMITATIONS.md
   line 20) recording this leg's verdict-equivalence (one-shot immediate-next ≡ source's
   check); the strictly-weaker claim itself may stand now that parity is restored.
4. Correct coverage.jsonl's `controller_fix` text (and any ledger echo) to describe what the
   bytes actually contain — as written it claims wording edits that were not made. Once (1)-(3)
   land, re-gate and update the row's hash.

With (1)-(3) applied — comment/banner wording only, no code change needed; the code is already
correct — this artifact is an ACCEPT candidate: every other dimension held under the r2 fresh
re-review and my confirmation (code correctness, no new defect, parse evidence, hash lineage).

---

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `d1c84f8a2f1251432f276159559f085f2115ab54a8898a93b4b8fb3d8f2a4562`
   (= coverage.jsonl pin = working tree = HEAD `6d6014306` blob).
2. `shasum -a 256` pinned `ProgrammableLogicBase.hs` → `3720864b…a91d6a0` (= header pin);
   `ProgrammableLogicBasePlinth.hs` → `e6df9729…51161` (= r2 SHA256SUMS pin).
3. Git lineage: `git show <c>:<artifact> | shasum` for 0851e64b7 (r1, `e6305955…`),
   0a6db8879 (r2-reviewed, `08d15178…` — matches the r2 dossier pin), 6d6014306 (final,
   `d1c84f8a…`).
4. `git diff 0a6db8879 6d6014306 -- <unit dir>` — exactly four code hunks, nothing else.
5. Source re-derivation: read `ProgrammableLogicBase.hs:1005-1035` (enforceNSpendRedeemers,
   pelimList at :1029) and `ProgrammableLogicBasePlinth.hs:580-600` (nextPair at :596);
   grep-pinned the line numbers.
6. Parse gate reproduction (command + output in §4): exit 1, `263:36`,
   `Error: Unknown keyword '0'`; VERIFICATION.md prefix-match verified in python.
7. `cat -A` on :251-258 (declaration shape); awk length audit (changed lines ≤ 80);
   grep `WS-R-NEXT` (1 decl + 2 uses); grep old REJECT message (0 hits); grep "every later"
   (2 hits — the gap); grep "immediate" (1 hit — the new REJECT literal only).
8. coverage.jsonl CU-161 rows parsed in python (all five lanes; cabol row fields checked
   item-by-item against the bytes).

## What I did NOT check

- I did not build anything (dune/make forbidden by the ask); the parse gate used the existing
  `_build/install/default/bin/cabol` binary the r2 review also used.
- I did not re-run the full r2 surface-legality/idiomaticity audit (CBL-01..30, identifier
  census, precedent census) — my mandate is the ONE controller-applied fix; the r2 dossier's
  class 2-5 findings stand as read, and my §3 checks cover the changed lines' legality.
- I did not score the unit's four sibling-language artifacts (controller reconciliation item).
- I did not modify the artifact, any ledger, or any file outside this dossier (hard law).
- The post-lock route does not exist at the base commit; everything past the LOCK-form
  rejection at :263 remains mechanically unconfirmed — unchanged posture from r2.
