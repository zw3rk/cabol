# REVIEW — CU-006-cardano-foundation-template-auction-scal × cabol (W2 round 1)

**Verdict: REVISE** (one blocking finding — a false net-acceptance-relation sentence in
`LIMITATIONS.md`; exact correction below). Artifact surface, fidelity recording, provenance
and parse evidence otherwise clean. A6: **confirmed** (accepted-pending-route material once
the finding is corrected).

- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-22
  per work order; review executed 2026-09-26.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; campaign plan T-21, W2 review round 1.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.cabol`
  sha256 `df710b9d4ac3ebec74c00c31edac4a48da21477a111c73db7432bbb3b97711a3` (verified, matches the work order).
- Source of record: `auction/fullstack/scalus/Auction.scala` @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72,
  sha256 `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` (verified against the local
  corpus copy; read in full, 863 lines). License MIT (repo `LICENSE`: "MIT License, Copyright (c) 2025
  Cardano Foundation").

Bias control: the translator self-report was not consulted; `SOURCE.md`/`LIMITATIONS.md` were treated
as claims under audit, not proof. Every testable claim was checked against the source, the vendored
scalus snapshot, the locked fixture, the canonical set, the grammar doc and the Phase 8 ledger.

---

## Class 1 — Fidelity (blocking): PASS with one recording defect (Finding F-1, counted under class 4/CBL-28)

Expressed checks, each traced to the source:

| Artifact (line) | Source (Auction.scala) | Verdict |
|---|---|---|
| START in spending → `REJECT BECAUSE "START ACTION IS ONLY VALID FOR MINTING"` (:171-172) | `case Action.Start(...) => fail("Start action is only valid for minting")` (:159-160) | faithful |
| BID: `VALIDATE TIME-RANGE ... IS BEFORE AUCTION-END-TIME` (:182-183) | `require(txInfo.validRange.isEntirelyBefore(auctionEndTime), ...)` (:175-178) | faithful — helper reduces to strict `<` on the effective finite upper bound (vendored `scalus-core/.../v1/Contexts.scala:264-270`: inclusive `toTime < time`, exclusive `toTime <= time`, non-finite `false`); grammar:150 sanctions `IS BEFORE`; banner mapping (:92-96) accurate |
| END: `VALIDATE TIME-RANGE ... IS AFTER AUCTION-END-TIME` (:193-194) | `require(txInfo.validRange.isEntirelyAfter(auctionEndTime), ...)` (:268-271) | faithful — strict `>` on effective finite lower bound (`Contexts.scala:253-262`) |
| END sold branch: `WHEN CONSTR 0 (WS-WINNER)` + winner ≠ seller (:196-202) | `case Option.Some(winner) => require(!(winner === seller), ...)` (:287-292) | faithful; `Some = Constr 0`, `None = Constr 1` verified (`prelude/Option.scala:14-18`, "order of cases matters, as it is used in serialization", Some declared first) |
| END unsold branch: `WHEN CONSTR 1 ()` + `VALIDATE SIGNATURE OF SELLER ...` (:203-207) | `case Option.None => require(txInfo.isSignedBy(seller), ...)` (:342-348) | faithful — seller signature scoped to the None branch exactly as the source; no strengthening |
| Spending datum required (:165, :217) | `case _ => fail("... script credential and inline datum")` (:130, :155) | faithful in content; the credential half is a disclosed gap (banner :85-90, LIMITATIONS cabol §"Input-introspection") |
| Non-Action redeemer → `WHEN OTHER REJECT` (:212-213) | `redeemer.to[Action]` fails on non-Action data (:116) | faithful |

Dropped checks — every one recorded in `LIMITATIONS.md` (cabol section) with line citations I
verified against the source: mint handler dropped with the boundary (:367-466 ✓); mint Start checks
(:393-396, :399-402, :405-414, :417-420, :423-426, :429-439, :442-455 ✓ — the :429-439 cite spans
the exactly-one-script-output filter at :429-433 and the NFT quantity check at :436-439); burn arm
(:457-466 ✓); TxOutRef parameter unused in spend (:114 binds, spend body never references it ✓) and
used only by the dropped mint arm (:393-396 ✓); bidder signature (:181-184 ✓), bidder ≠ seller
(:187-190 ✓), bid > highest (:193-196 ✓); indexed-input self-guard (:119-120, :144-145 ✓);
script-credential decode (:122-130 ✓); continuing-output legs (:199-205, :207-222, :225-228,
:231-234 ✓); refund legs (:237-252 ✓); double-satisfaction fold (:275-284 ✓); winner-output legs
(:295-298, :299-315 ✓); seller payout + scriptHash tag (:318-340 ✓); unsold reclaim outputs
(:350-365 ✓). Datum field order SELLER/HIGHEST-BIDDER/HIGHEST-BID/AUCTION-END-TIME/ITEM-ID matches
source :34-41; Action tags Start=0/Bid=1/End=2 and payloads match source :57-93. Off-chain half
(AuctionFactory/AuctionInstance, :509-863) correctly out of scope (A7). Dual-purpose source rendered
to its expressible spending purpose with mint recorded as a gap — the acceptable pattern; the
recording is what I judge, and apart from F-1 it is complete and accurate.

## Class 2 — Surface legality (blocking): PASS

Every form the artifact uses is sanctioned:

- Tagged positional LINKAGE with typed USAGEs: LOCK:10-43 verbatim register, LD-C3
  (`phase8-action-ledger.json`, id LD-C3: "One inline, tagged LINKAGE record", "TAG 1 on
  SPENDING-INFO is the one purpose declaration", "SCRIPT-PURPOSE cannot accompany this linkage
  description"), CBL-09. All sixteen TxInfo positions present in order (7 FILLER, TIME-RANGE,
  SIGNATORY, 7 FILLER — :124-141) as LD-C3 requires.
- `USAGE DATA TAG 0 OPTIONAL` datum (:149), `PIC X(28) USAGE PAYMENT-KEY-HASH` (:150),
  `USAGE POSIX-TIME` (:154-155), `USAGE INTEGER` (:137, :153), `PIC X(32) USAGE BYTE-STRING` (:146),
  `OCCURS DYNAMIC` (:132-134): all attested in LOCK:20-22, 35-43.
- No `SCRIPT-PURPOSE.` on the tagged linkage (CBL-04); purpose stated in the header banner
  (`* purpose: minting+spending`, :8) per CBL-04's locked-surface clause — and recording the
  source's dual purpose there matches accepted pilot precedent (CU-005 `.cabol:8`, r1 ACCEPT).
- `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR n ()` empty bind lists (:166-184): CBL-15 form
  (FC05:68-88) with empty binds — beyond FC05's exemplar but absorbed campaign register:
  pilot-accepted CU-005 uses exactly `WHEN CONSTR 0 ()`/`1 ()`/`2 ()` on REDEEMER
  (`.cabol:119,129,133`); W1-accepted CU-030/CU-061/CU-204 likewise.
- `EVALUATE MATCHING HIGHEST-BIDDER OF AUCTION-DATUM` (:195): composition of CBL-12 qualified
  reference with CBL-15 tag dispatch on a declared `USAGE DATA` item; flagged in the banner
  (:98-102) per the CBL-14 flag-to-review norm. Not an invented token; judgment: sanctioned by
  composition.
- Nested EVALUATE inside a WHEN branch (:195-211 inside :173): statements nest per grammar §5;
  flagged in the banner. WHEN OTHER present on both EVALUATEs (:208-210, :212-213) per CBL-14/15.
- `VALIDATE SIGNATURE OF SELLER OF AUCTION-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:206-207):
  LOCK:48-49 qualified form. `IF ... IS EQUAL TO` word relational (CBL-13). `REJECT BECAUSE` with
  four distinct literals and `ACCEPT` last (CBL-07). `WS-` bind target (CBL-21, FC05:46-53 pattern).
  `TIME-RANGE` naming per CBL-18. Single self-contained file; no COPY/import/embedded UPLC (CBL-24, A7).
- Fixed columns verified mechanically: every non-empty line carries 7 leading spaces or `*` at
  column 7 (awk scan, zero violations); divisions/paragraph at Area A (:13, :108, :112, :158-159, :219).

No cross-language leakage, no invented syntax, no unsanctioned construct found.

## Class 3 — Idiomaticity (quality): PASS (observations only)

Reads like LOCK + FC05: banner documents datum/redeemer Constr shapes (CBL-03/CBL-15 DO),
verb-noun paragraph `VALIDATE-AUCTION` (CBL-20), qualified `OF` access throughout (CBL-12),
distinct REJECT literals (CBL-07). Non-blocking observations: (i) the EVALUATE-MATCHING-on-sub-field
composition extends the canonical register — flagged in the banner, acceptable; (ii)
`IF WS-WINNER IS EQUAL TO SELLER OF AUCTION-DATUM` (:199-200) compares a plain `PIC X(28)` bind
target with a `PAYMENT-KEY-HASH`-typed field — FC05:79 compares plain-with-plain; harmless at equal
28-byte width and disclosed in the lane uncertainties; (iii) empty `()` bind lists are campaign
register, not FC05 exemplar. No rewrite demanded.

## Class 4 — Honesty (blocking): ONE FINDING

**F-1 (blocking, CBL-28 / honesty of the net-acceptance claim):** `LIMITATIONS.md` cabol section,
final bullet before "Lane uncertainties":

> "Net acceptance relation (CBL-28): on spending, the artifact accepts a strict subset of the
> source's accepted spending transactions (weaker); …"

This is false and self-contradictory. Verified acceptance analysis: every source-accepted spend
passes the artifact — source-accepted Bids satisfy the identical time fence (:175-178 ↔ :182-183);
sold Ends carry `Some(winner)` with `winner ≠ seller` already enforced by the source (:187-190,
:289-292), so the artifact's CONSTR-0 check (:199-202) never rejects a source-accepted tx; unsold
Ends carry the seller signature the artifact requires (:345-348 ↔ :206-207); inline datum presence
and Action-redeemer shape align. And the artifact accepts spends the source rejects: a Bid carrying
no bidder signature, a non-raised bid, no continuing output and no refund (:181-252, all recorded
gaps) passes the artifact's lone time fence. The spending acceptance set is therefore a strict
**superset** of the source's — the artifact is strictly **weaker** on spending, not a "strict
subset" (which, per the unit's own karda/adabasic sections' convention, would be *stronger*). The
second half of the sentence ("across purposes neither weaker nor stronger — every minting invocation
and every non-Action redeemer rejects") is accurate and may stand.

**Exact correction for the revise lane:** replace the first clause with —

> "Net acceptance relation (CBL-28): on spending, the artifact accepts a strict superset of the
> source's accepted spending transactions (strictly weaker — every source-accepted spend passes,
> and spends missing the unexpressible Bid/End checks also pass); across purposes neither weaker
> nor stronger — every minting invocation and every non-Action redeemer rejects where the source
> accepts some mints/burns."

Disposition: REVISE, not REJECT. The campaign's own precedent treats exactly this species of error —
a false fail-closed/acceptance-direction claim — as a round-1 blocking finding corrected in a revise
round (pilot-t17 §5, the CU-017 cardalog correction now recorded inside CBL-28 itself), and the
sentence sits inside an otherwise exhaustive and accurate gap enumeration (no concealment; the
banner's "keeps" list at :58-62 is correct). I found no fabrication and no fake verification data.

Everything else testable checked true: SOURCE.md cabol row claims (spend :107, mint :367,
`DataParameterizedValidator` :105, policyId used as scriptHash :430, one-shot parameterization
:95-105) ✓; banner claims (datum :34-41, Action enum :57-93, Option tag order, helper strictness,
state-machine summary :44-56) ✓; scalus 0.18.2 template pin verified (`auction/fullstack/scalus/
build.sbt:6`); the disclosed datum-source deviation (banner :85-90) is real and honestly described;
lane uncertainties are candid and several were independently confirmed here by reading the vendored
snapshot `scalus3/scalus/ea3f939bdc3b` (Option.scala:14-18; v1 Contexts.scala:253-270 — note the
helpers live in the **v1** Contexts.scala, the banner's unqualified "Contexts.scala 253-270" citation
resolves there; cosmetic imprecision only).

## Class 5 — License/provenance (blocking): PASS

Header (:1-12) carries unit-id, corpus-row CC-0006, repo, pinned commit, path, source sha256
(verified against the actual corpus file), license MIT (verified: repo `LICENSE` is MIT; the source's
in-code blueprint string `license = Some("Apache-2.0")` at :489 is blueprint metadata, not the file
license), base commit, date, lane `w2-cu-0006-cabol`, `reviewer: queued` — correct for a round-1
artifact (CBL-30(1)); lane id matches the accepted W1/W2 pattern (`w1-cu-0042-cabol`,
`w2-cu-0018-cabol`). Header block placement before IDENTIFICATION DIVISION matches the accepted
campaign convention (CU-042 W1, CU-005 pilot). Observation (not a finding): header `date: 2026-09-24`
vs SOURCE.md "Translation date: 2026-09-26" is systematic across W2 (CU-018, CU-024, CU-008 identical)
— controller-side convention, not a CU-006 defect.

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

VERIFICATION.md records command, exit 1, `parse-rejected-route-prelock`, and the first diagnostic
line at 122:36. Reproduced independently in this review:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.cabol
examples/.../CU-006-...cabol:122:36: examples/.../CU-006-...cabol:122:36: Syntax error
 122 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
 ...
Error: Unknown keyword '0'
EXIT=1
```

Exit 1 and the recorded diagnostic match. The failure sits on the first locked-surface line
(`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`) — the identical failure mode as the locked fixture itself
(LOCK:10:36 "Unknown keyword '0'", per the style guide's A6 caveat, re-verified against
`test/family/locked_fc01/family_vesting_claim.cabol` sha256 `e04afa5e…` which matches the plan pin).
A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (class-2
enumeration above), and (b) the parse failure is reproduced and logged. **a6_confirmed = true.**

---

## Checks run (this review)

1. `shasum -a 256` on artifact → `df710b9d…11a3` ✓ matches work order.
2. `shasum -a 256` on corpus source `…/cardano-templates/cbc86fc5d5a2/auction/fullstack/scalus/Auction.scala`
   → `425d6cfc…f0bc` ✓ matches work order/SOURCE.md/header.
3. Read Auction.scala in full (863 lines); traced every expressed check and every LIMITATIONS line
   citation.
4. `_build/install/default/bin/cabol parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol`
   → exit 1, diagnostic at 122:36 (verbatim above) ✓ matches VERIFICATION.md. (No build run; the
   installed binary was present and current enough to reproduce the recorded diagnostic exactly.)
5. `shasum -a 256` on LOCK → `e04afa5e…e379e3c` ✓ matches style-guide pin.
6. Read LOCK in full; read FC05 ref.cabol (EVALUATE MATCHING authority) in full.
7. `phase8-action-ledger.json` id LD-C3 read (single-purpose TAG 1 declaration; SCRIPT-PURPOSE
   exclusion; sixteen-position TxInfo rule).
8. Grammar doc: `VALIDATE TIME-RANGE IS ( AFTER | BEFORE )` (grammar line 150); EVALUATE base form
   (lines 129-132); EVALUATE MATCHING is a post-grammar extension whose authority is FC05/CBL-15.
9. Vendored scalus snapshot `scalus3/scalus/ea3f939bdc3b`: `prelude/Option.scala:14-18` (case order
   matters; Some first) and `v1/Contexts.scala:253-270` (isEntirelyAfter/isEntirelyBefore strict
   effective-bound semantics) read and verified; v3 Contexts.scala contains no such helpers.
10. `auction/fullstack/scalus/build.sbt:6` — `val scalusVersion = "0.18.2"` ✓ (banner claim).
11. Repo `LICENSE` head — "MIT License / Copyright (c) 2025 Cardano Foundation" ✓.
12. Onchain variant `auction/onchain/scalus/src/main/scala/scalus/examples/auction/AuctionValidator.scala`
    spot-checked (`isEntirelyBefore`/`isEntirelyAfter`, spend/mint split) — supports the lane's
    "same helpers/arms" disclosure re W2-selection.md:66; the work order's pin of the fullstack file
    governs.
13. Campaign-convention survey (read-only): CU-042/CU-005 headers, CU-018/CU-024/CU-008 W2 dates,
    `WHEN CONSTR n ()` and `EVALUATE MATCHING REDEEMER` occurrences across accepted W1/pilot
    artifacts (CU-005, CU-008, CU-030, CU-061, CU-138, CU-204).
14. Fixed-column scan of the artifact (awk): zero violations.

## What I did NOT check

- I did not execute the artifact or the source (corpus execution forbidden; no compiler run — the
  parse route rejects the locked surface at the base commit by design, A6).
- I did not verify that the vendored scalus snapshot `ea3f939bdc3b` is byte-identical to the
  released scalus 0.18.2 artifact the template pins (the lane disclosed the same limitation); the
  helper semantics were verified in the snapshot that exists, and the version pin was verified in
  `build.sbt`.
- I did not audit the sibling-language artifacts (.abas/.clog/.karda/.pascard) beyond the SOURCE.md
  purpose rows; they are other reviews' subjects.
- I did not run the other four languages' routes.

## Revise-round note

This is round 1. Per plan L-5 the correction (F-1, single sentence in `LIMITATIONS.md`, exact
replacement text above) goes to a fresh revise lane; the artifact `.cabol` itself requires no change.
