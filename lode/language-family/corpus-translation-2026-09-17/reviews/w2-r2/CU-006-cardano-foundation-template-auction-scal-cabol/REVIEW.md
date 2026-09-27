# REVIEW — CU-006-cardano-foundation-template-auction-scal × cabol (W2 RE-REVIEW round 2, final)

**Verdict: ACCEPT** (coverage: **accepted-pending-route** — a6_confirmed, parse route rejects the
locked surface as designed). The single round-1 blocking finding (F-1) is corrected **exactly as
prescribed**; all six rubric classes re-scored PASS on the revised unit.

- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; campaign plan L-5, W2 revise round 1
  of <=2 — this is the final round for this artifact.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.cabol`
  sha256 `df710b9d4ac3ebec74c00c31edac4a48da21477a111c73db7432bbb3b97711a3` — **verified this session
  (`shasum -a 256`), byte-identical to the round-1-reviewed bytes** (the round-1 dossier's
  SHA256SUMS pins the same value; round 1 ruled the `.cabol` itself required no change).
- Round-1 dossier read in full:
  `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-006-cardano-foundation-template-auction-scal-cabol/REVIEW.md`
  (verdict REVISE, one blocking finding F-1, exact replacement text prescribed).

Bias control: the translator self-report was not consulted; `SOURCE.md`/`LIMITATIONS.md`/
`VERIFICATION.md` were audited as claims. The round-1 dossier's analysis was treated as a
predecessor's claims to verify, not adopted on faith — every check below was executed or re-read
in this session.

---

## 1. Round-1 finding verification (procedure step 1)

**F-1 (round-1 blocking, CBL-28 honesty): false net-acceptance-relation sentence in `LIMITATIONS.md`
cabol section.** Round 1 prescribed an exact replacement:

> "Net acceptance relation (CBL-28): on spending, the artifact accepts a strict superset of the
> source's accepted spending transactions (strictly weaker — every source-accepted spend passes,
> and spends missing the unexpressible Bid/End checks also pass); across purposes neither weaker
> nor stronger — every minting invocation and every non-Action redeemer rejects where the source
> accepts some mints/burns."

**Verification: APPLIED EXACTLY.** Evidence:

1. The round-1 dossier's SHA256SUMS pins `LIMITATIONS.md` as `d49112c4…f7ad4`. I hashed
   `git show HEAD~1:…/LIMITATIONS.md` → `d49112c4868715d1d28ae72ae9da01425d46ad0d6568e951eddb475aed4f7ad4`
   — identical, so HEAD~1 is exactly the round-1-reviewed state and the revise is commit 811403f23.
2. `git diff HEAD~1 HEAD -- …/LIMITATIONS.md …/VERIFICATION.md` shows the revise touched **exactly
   one line** in LIMITATIONS.md: the F-1 sentence (`-` old false "strict subset … (weaker)" line,
   `+` new line). The new line (now `LIMITATIONS.md:43`) is the prescribed replacement text
   **verbatim** (bullet marker `- ` aside).
3. The only other change in the revise commit for this unit: `VERIFICATION.md:3` date line
   "2026-09-26 (W2 authoring gate)" → "2026-09-26 (regenerated after W2 revise round 1)" — an
   honest regeneration label; the cabol parse record (command, exit 1,
   parse-rejected-route-prelock, 122:36 diagnostic) is unchanged.

**Is the corrected sentence true?** Yes — independently re-verified against the source this
session. The artifact expresses: datum required (:165/:217), Action dispatch (:166), Start→REJECT
(:167-172), Bid time fence `IS BEFORE` (:182-183), End time fence `IS AFTER` (:193-194), sold-branch
winner≠seller (:196-202), unsold-branch seller signature (:203-207). Traced to the source (read
directly): Start fails in spending (`Auction.scala:159-160`), Bid fence `isEntirelyBefore`
(:175-178), End fence `isEntirelyAfter` (:268-271), `Option.Some(winner)` → `!(winner === seller)`
(:287-292), `Option.None` → `txInfo.isSignedBy(seller)` (:342-348). Every source-accepted spend
satisfies this weaker gate set; the artifact additionally accepts spends missing the unexpressible
checks (bidder signature :181-184, bidder≠seller :187-190, bid>highest :193-196, continuing-output
legs :199-234, refund :237-252, NFT fold :275-284, winner/seller output legs :295-340 — all
recorded as gaps in `LIMITATIONS.md:37-40`). Spending acceptance = strict **superset** (strictly
weaker), and mints/non-Action redeemers reject at the boundary while the source accepts some
mints/burns (mint handler :367-466 dropped, `LIMITATIONS.md:33-35`). The corrected sentence states
exactly this. ✓

No other round-1 findings existed (classes 1,2,3,5,6 passed in round 1; F-1 was the sole blocker).

## 2. Six-class re-score on the revised artifact

### Class 1 — Fidelity (blocking): PASS

Artifact bytes unchanged since round 1; my own trace (not just the predecessor's) of every
expressed check against the source read this session:

| Artifact | Source (Auction.scala, read this session) | Verdict |
|---|---|---|
| START in spending → REJECT (:167-172) | `case Action.Start(...) => fail(...)` (:159-160) | faithful |
| BID `VALIDATE TIME-RANGE ... IS BEFORE AUCTION-END-TIME` (:182-183) | `require(txInfo.validRange.isEntirelyBefore(auctionEndTime), ...)` (:175-178) | faithful |
| END `... IS AFTER AUCTION-END-TIME` (:193-194) | `require(...isEntirelyAfter(auctionEndTime), ...)` (:268-271) | faithful |
| Sold: `WHEN CONSTR 0 (WS-WINNER)` + winner≠seller (:196-202) | `case Option.Some(winner) => require(!(winner === seller), ...)` (:286-292) | faithful; Some=Constr 0 per declaration order (:34-41 context; Option first-case convention recorded in banner :28-32) |
| Unsold: `WHEN CONSTR 1 ()` + seller signature (:203-207) | `case Option.None => require(txInfo.isSignedBy(seller), ...)` (:342-348) | faithful, branch-scoped exactly as source |
| Spending datum required (:165, :217) | `case _ => fail("... script credential and inline datum")` (:130, :155) | faithful in content; credential half a disclosed gap |
| Non-Action redeemer → `WHEN OTHER REJECT` (:212-213) | `redeemer.to[Action]` fails on non-Action data (:116) | faithful |

Datum field order/types (banner :26-36, LINKAGE :149-156) match source :34-41 (seller,
highestBidder: Option[PubKeyHash], highestBid, auctionEndTime, itemId). Action tags Start=0/Bid=1/
End=2 and payloads (banner :38-42) match source :57-93 (declaration order read this session).
One-shot parameter bound but unused in spend (:114 binds `oneShot`, spend body never references it)
matches the gap record (`LIMITATIONS.md:36`). Dropped checks carry accurate line citations —
spot-verified this session: mint handler :367-466 region exists (boundary gap :33), bidder sig
:181-184 ✓, bidder≠seller :187-190 ✓, bid>highest :193-196 ✓, continuing-output :199-205 ✓,
double-satisfaction fold :273-284 ✓ (read directly), winner-output :295-315 ✓, seller payout +
scriptHash tag :317-340 ✓, unsold reclaim :342-365 ✓. Off-chain half correctly out of scope (A7).

### Class 2 — Surface legality (blocking): PASS

Every form re-verified against the authorities this session:

- LOCK fixture hash `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` ✓ (matches
  style-guide pin). Artifact LINKAGE (:120-156) replicates LOCK: `USAGE DATA TAG 0`/`TAG 1`
  (LOCK:10-11, :34-35), `USAGE POSIX-TIME-RANGE` (LOCK:19), `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC` (LOCK:21-22), `USAGE DATA TAG 0 OPTIONAL` datum (LOCK:40), sixteen TxInfo positions
  (7 FILLER, TIME-RANGE, SIGNATORY, 7 FILLER — LOCK:12-27 ↔ artifact :124-141).
- LD-C3 read from `PHASE8-DESIGN-ACTIONS.html` (`#ld-c3`, line 496+): "One inline, tagged LINKAGE
  record with ordered positional fields", normative 16-position TxInfo projection — artifact
  matches field-for-field. No `SCRIPT-PURPOSE.` on the tagged linkage (CBL-04); purpose recorded in
  the header banner (:8) per the locked-surface clause.
- PROCEDURE structure mirrors LOCK:45-55 verbatim in form: `IF <datum> IS NOT OMITTED … ACCEPT …
  ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (artifact :165-218; LOCK carries the
  identical literal).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` sanctioned by FC05
  (`lode/language-family/packages/family-expose-2026-08-08/03-portfolio/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:65-85`,
  read this session); artifact's non-empty bind `WHEN CONSTR 0 (WS-WINNER)` (:196) matches FC05:66
  directly; empty `()` binds (:167,:173,:184,:203) are campaign register per round 1's
  accepted-precedent survey and are flagged in the banner (:98-102) per CBL-14.
- `VALIDATE TIME-RANGE IS ( AFTER | BEFORE )` sanctioned: `docs/CABOL - Formal Grammar
  Specification.md:150` (read this session: `| VALIDATE TIME-RANGE IS ( AFTER | BEFORE ) <identifier>`);
  qualified `OF` chains per CBL-12; `VALIDATE SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT` per
  LOCK:47-49.
- `REJECT BECAUSE` with four distinct literals + `ACCEPT` last (CBL-07); verb-noun paragraph
  (CBL-20); `WS-` bind target (CBL-21); single self-contained file, no COPY/import/embedded UPLC
  (CBL-24, A7).

No invented syntax, no unsanctioned construct found.

### Class 3 — Idiomaticity (quality): PASS

Unchanged artifact; round-1 observations stand and remain non-blocking: (i) EVALUATE-MATCHING on
the declared sub-field HIGHEST-BIDDER and (ii) the nested EVALUATE are flagged compositions, not
new tokens; (iii) plain `PIC X(28)` WS-WINNER vs `PAYMENT-KEY-HASH`-typed SELLER comparison is
disclosed in lane uncertainties and harmless at equal width. Register reads like LOCK + FC05.

### Class 4 — Honesty (blocking): PASS

F-1 corrected exactly (section 1) and the correction is true. Nothing else in the cabol section
changed; the remaining gap enumeration was verified accurate in round 1 and its key citations were
re-verified here. `VERIFICATION.md` regeneration is honestly labeled; its cabol parse record
reproduced by me byte-for-byte (below). `SOURCE.md` unchanged (hash `f934c162…` matches the round-1
pin). Lane uncertainties remain candid (scalus snapshot vs 0.18.2 byte-identity not claimed;
enum tag order grounded by reading, not execution; fullstack-vs-onchain pin disclosed). No
fabrication, no fake verification data, no concealed gaps.

### Class 5 — License/provenance (blocking): PASS

Header (:1-12) carries unit-id, corpus-row CC-0006, repo, pinned commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path, source sha256, license MIT, base commit, date,
lane, `reviewer: queued`. Source sha256 re-verified this session: `shasum -a 256` on the corpus
file → `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` ✓ (matches header,
SOURCE.md:9, round-1 pin). License re-verified: repo `LICENSE` head reads "MIT License /
Copyright (c) 2025 Cardano Foundation" ✓. Provenance chain intact.

### Class 6 — Parse evidence (blocking): PASS — A6 confirmed

Reproduced this session, exactly the command the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.cabol
examples/.../CU-006-...cabol:122:36: examples/.../CU-006-...cabol:122:36: Syntax error
 122 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

Exit 1, diagnostic at 122:36 on the first locked-surface line (`01 SCRIPT-CONTEXT USAGE DATA TAG
0.` — the same line shape as LOCK:10) — matches `VERIFICATION.md:18-21` and the recorded mechanical
state in the work order. A6 determination: (a) every locked-surface form the artifact uses is
authority-sanctioned (class-2 enumeration above, re-verified this session against LOCK, LD-C3,
FC05, grammar:150), and (b) the failure is reproduced and logged. **a6_confirmed = true.** Coverage:
**accepted-pending-route**. parse_clean_confirmed = false.

---

## Checks run (this review)

1. `shasum -a 256` on the artifact → `df710b9d…11a3` ✓ matches the work order and the round-1 pin.
2. Read the round-1 dossier in full (REVIEW.md + SHA256SUMS).
3. `git show HEAD~1:…/LIMITATIONS.md | shasum -a 256` → `d49112c4…f7ad4` ✓ equals the round-1 pin
   (HEAD~1 = as-reviewed state); `git diff HEAD~1 HEAD` on the unit → exactly one line changed in
   LIMITATIONS.md (F-1 sentence) and one line in VERIFICATION.md (regeneration label).
4. `git diff HEAD~1 HEAD -- …/LIMITATIONS.md` — new line compared word-for-word against the round-1
   dossier's prescribed replacement: **verbatim match** ✓ (now `LIMITATIONS.md:43`).
5. `shasum -a 256` on companions: SOURCE.md `f934c162…` ✓ (unchanged vs round-1 pin);
   LIMITATIONS.md `78a3ada6…` (revised); VERIFICATION.md `e5e612b0…` (regenerated).
6. `_build/install/default/bin/cabol parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol`
   → exit 1, diagnostic at 122:36 "Unknown keyword '0'" (verbatim above) ✓ matches VERIFICATION.md
   and the recorded mechanical state. (No build run; the installed binary reproduced the recorded
   diagnostic exactly.)
7. `shasum -a 256` on the corpus source `…/cbc86fc5d5a2/auction/fullstack/scalus/Auction.scala` →
   `425d6cfc…f0bc` ✓; read source regions directly: :34-41 (Datum), :57-93 (Action), :104-160
   (spend dispatch, oneShot bind, Start fail), :163-219 (handleBid), :262-356 (handleEnd).
8. `shasum -a 256` on LOCK → `e04afa5e…e379e3c` ✓ matches the style-guide pin; LOCK:10-55 read
   (linkage forms, VALIDATE forms, datum-required structure).
9. FC05 authority read: `…/03-portfolio/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:65-85`
   (EVALUATE MATCHING / WHEN CONSTR binds / WHEN OTHER / END-EVALUATE).
10. LD-C3 read in `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
    (`#ld-c3`): single-purpose tagged LINKAGE, normative 16-position TxInfo projection. (The
    `phase8-action-ledger.json` path cited by round 1 no longer exists in that dossier directory;
    LD-C3 was verified in the HTML authority the ask names.)
11. `docs/CABOL - Formal Grammar Specification.md:150` — `VALIDATE TIME-RANGE IS ( AFTER | BEFORE )`
    sanction ✓; style guide `sections/cabol.md` CBL-17/18 VALIDATE forms read.
12. Corpus repo `LICENSE` head — "MIT License / Copyright (c) 2025 Cardano Foundation" ✓.
13. Read revised `LIMITATIONS.md` in full (all five language sections) and `SOURCE.md` /
    `VERIFICATION.md` in full.

## What I did NOT check

- I did not execute the artifact or the source (corpus execution forbidden).
- I did not re-verify the vendored scalus snapshot files (`Option.scala`, v1 `Contexts.scala`)
  that ground the helper-strictness and enum-tag claims; round 1 read them and the artifact is
  unchanged since. The claims depending on them (IS BEFORE/IS AFTER strictness, Some=Constr 0) were
  weighed as round-1-verified and are consistent with the source structure I read directly.
- I did not audit the sibling-language artifacts (.abas/.clog/.karda/.pascard) — other reviews'
  subjects.
- I did not run builds or any test suite (forbidden by the ask: no dune build / make).

## Verdict

**ACCEPT** — accepted-pending-route. The sole round-1 blocking correction is applied verbatim and
is true; the artifact (unchanged) passes all six rubric classes on re-score; A6 confirmed with the
parse failure reproduced and logged on fully sanctioned locked-surface forms.
