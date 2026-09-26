# REVIEW — CU-135-plutus-apps-use-case-auction x cabol (W2 round 1, campaign plan T-21)

**VERDICT: ACCEPT** — zero blocking findings in any of the six rubric classes.
**a6_confirmed: true.** Recommended coverage state: **accepted-pending-route**
(the pre-lock route rejects at the artifact's disclosed WS-level `USAGE INTEGER`
composition; the rejection is reproduced and logged — §6, and every form the
artifact uses is authority-sanctioned — §2). Remaining notes are non-blocking
observations (O-1..O-3); none consumes a revise round.

Reviewer identity: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider),
fresh context, reasoning max — review provider per the user's 2026-09-24 third
substitution (CLAUDE.md). Review date 2026-09-22 (review metadata convention);
campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Reviewer is not
the author lane (lane `w2-cu-0135-cabol`); no translator self-report was
requested, reconstructed, or consulted (bias control, plan §9) — the unit
companions were audited as claims, never credited as proof.

Artifact reviewed (pinned bytes, sha256
`3d8909e099e4f0d1b57f05d83d049676fd8bde8f618b9c164eff910ed9931f09` — verified
this session, matches the review ask's pin):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.cabol` (367 lines).

Source of record: `plutus-use-cases/src/Plutus/Contracts/Auction.hs` @
IntersectMBO/plutus-apps `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, sha256
`3fd231d26ef793170828b391f7de14c93e91ced9c4e79d974b75f0d2d3b005ae` —
**re-computed this session and matching the corpus pin**; read in full (373
lines).

---

## Class 1 — Fidelity (blocking): **PASS**

The on-chain subject is the StateMachine spending validator
(`auctionTransition` source :123-154 wrapped by `SM.mkValidator`,
`OnChain.hs:114-141` in the pinned repo — file read in full). Every
policy-bearing element is either translated decision-exactly or recorded in
LIMITATIONS.md with the keyed fail-closed posture (CBL-28(b)):

| Source element (Auction.hs / library) | Artifact | Verdict |
|---|---|---|
| Bid guard `newBid > highestBid` (:131) | :308-311 `IF WS-NEW-BID IS NOT GREATER THAN WS-HIGHEST-BID → REJECT` | exact |
| Bid window `mustValidateInTimeRange (Interval.lessThan (1+apEndTime))` (:134); L3 = interval containment (V2.hs:82-84, read) | :312-315 `CALL "tx-valid-to"`, reject iff `WS-TO > WS-AUCTION-END` | exact — the probe returns the closure-adjusted effective upper endpoint (strict bound −1 ms; `transform_v3_helpers.ml:2099-2120` comment read), so `eff-upper ≤ end` ⇔ `upper < end+1`; the banner's "closed u, open u − 1 ms" mapping (:92-100) and the "IS BEFORE would strengthen by 1 ms" caveat are accurate |
| Refund of outbid bidder, `highestBid == 0` conditional (:132-133) — `mustPayToAddress highestBidder` to a runtime Address | fails closed :340-341 after the full prefix | recorded (LIMITATIONS cabol :25; banner :107-110); La semantics (V2.hs:123-124 `valuePaidTo >=`, read) confirm the leg is value-bearing, so rung (b) is the right rung |
| Continuation state value `noAdaValue old <> toValue (fromValue old − highestBid) <> toValue newBid` (:138-140), enforced via S5 `mustPayToTheScriptWithInlineDatum newData (newValue <> threadToken)` (OnChain.hs:132-139, read) | lovelace component :316-327 (`WS-OUT-LOVELACE >= WS-IN-LOVELACE − WS-HIGHEST-BID + WS-NEW-BID`, COMPUTE); thread-token return :328-333 (`>= 1`); asset retention :334-339 (`>= 1`, single-asset narrowing) | exact at the disclosed granularity; narrowings recorded (LIMITATIONS :27, :30; banner :81-84) |
| Continuation inline datum == `Ongoing(newBid, newBidder)` (OnChain.hs:137 + V2.hs:119-120 `checkOutput (TxOutDatumInline dv) … = dv == d`, read) | inexpressible (nested two constructors deep; no nested-field probe / Data construction) → fail-closed :340-341 | recorded (LIMITATIONS :24; banner :104-107) |
| Payout window `mustValidateInTimeRange (Interval.from apEndTime)` (:146), inclusive lower fence | :356-357 `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER WS-AUCTION-END` (LOCK:50-51 form) | exact (CBL-18) |
| Owner payment `mustPayToAddress apOwner (toValue highestBid)` (:147) | :358-363 `CALL "value-paid-to-pubkey" USING WS-OWNER-PKH … ; WS-PAID >= WS-HIGHEST-BID` | exact at single-asset granularity; Address→pkh narrowing disclosed (LIMITATIONS :27; CU-017 accepted precedent) |
| Asset delivery `mustPayToAddress highestBidder apAsset` (:148) — runtime Address | fail-closed :364-365 after owner leg | recorded (LIMITATIONS :26; banner :111-113) |
| Final-state zero value (S3, OnChain.hs:129-130; source :149 `stateValue = mempty`) | not translated — vacuous in source | correctly recorded as no-strengthening (LIMITATIONS :32); verified vacuous |
| S2 thread-token leg: exactly 1 of (ttCurrency, own hash) on the spent input (OnChain.hs:121; ThreadToken.hs:94-101, read) | :272-282 `count-tx-inputs-at-script == 1` + `sum-input-value-at-script(tt) == 1` | quantity leg exact; "no other token under this policy" tail (ThreadToken.hs:95 `currencyValueOf == singleton`) recorded unexpressed (LIMITATIONS :28; banner :114-116) |
| S6 undefined transitions (`_ -> Nothing` :152-154; OnChain.hs:140) | WHEN OTHER rejects at all three dispatch levels (:242-244, :246-248, :255-256); Finished state rejects all inputs (:250-254) | exact |
| Datum-required (typed validator decodes the spending datum) | :229 `IF AUCTION-STATE IS NOT OMITTED` … :260 `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (LOCK:47/54 idiom) | exact |
| `count == 1` census strengthening (source resolves own input without a census) | :272-276 | disclosed strengthening (LIMITATIONS :31; banner :267-270) — direction is safe |
| Datum/redeemer layout claims (banner :30-41): AuctionState Constr 0/1 (:80-84 + `unstableMakeIsData` :108), HighestBid Constr 0 [Integer, Address] (:69-77; Ada is `newtype … Integer` with newtype-derived ToData, `Ada.hs:59-63` read), AuctionInput Constr 0/1 (:111-117) | LINKAGE + dispatch structure matches | verified |
| Initial state seeding (:105-106), thread-token minting (`SM.getThreadToken`), off-chain clients (:190-371) | not translated | off-chain scope disclosed (banner :43-45, :140-142; LIMITATIONS :35) |
| Purpose: spending (V2 spending validator; no minting policy in this file — the thread-token policy lives in the library) | banner :8 `* purpose: spending`; `SPENDING-INFO USAGE DATA TAG 1` :210 | preserved (A9) |

Net acceptance relation is stated and true: both arms enforce their expressible
prefixes decision-for-decision and then reject on the keyed gaps, so the
artifact accepts nothing the source rejects and nothing the source
conditionally accepts — strictly stronger (LIMITATIONS :34; banner :118-130).
As shipped with placeholder zeros every invocation rejects; also disclosed
(:126-128). **No silent simplification found.**

## Class 2 — Surface legality (blocking): **PASS**

Every form traced to an authority (line numbers in the pinned artifact):

- Tagged positional LINKAGE (:188-213): `USAGE DATA TAG 0/1`, `FILLER USAGE
  DATA.` + `*>` comments, `USAGE POSIX-TIME-RANGE` (:197), `PIC X(32) USAGE
  BYTE-STRING` (:212), `USAGE INTEGER` (:213) — byte-consistent with
  LOCK:10-37 (sha256 `e04afa5e…` re-verified). TxInfo slot positions
  preserved: seven FILLERs, TIME-RANGE 8th, signatories FILLER-skipped
  (:190-205) per CBL-09.
- `AUCTION-STATE USAGE DATA OPTIONAL.` **without TAG** (:218): the sanctioned
  spelling for a sum-payload datum — CU-017:106-109 (`ESCROW-DATUM USAGE DATA
  OPTIONAL.`, accepted pilot-r2, dossier read) carries the identical form and
  rationale; LOCK's `TAG 0 OPTIONAL` (LOCK:40) covers only single-constructor
  payloads. Banner documents the choice (:214-218).
- `IF … IS NOT OMITTED` (:229) — LOCK:47. `REJECT BECAUSE` with distinct
  reason literals throughout + terminal `ACCEPT` (:258) — CBL-07, FC03:63-67
  shape; the unreachable-in-practice ACCEPT mirrors the accepted CU-040 r2
  DEPOSIT-arm shape.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE`
  (:230-257) — FC05:68-88 (CBL-15); empty-parens `WHEN CONSTR 1 ()` (:240) —
  CU-005 accepted precedent; nested EVALUATE MATCHING inside WHEN branches
  (:233-249) — CU-006:166-212 precedent (verified: CU-006:195-196 nests a
  second dispatch inside a WHEN arm).
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER <id>`
  (:356-357) — LOCK:50-51 qualified form; typed `TIME-RANGE` named exactly as
  LOCK (:197 vs LOCK:19) per CBL-18.
- `CALL "count-tx-inputs-at-script" / "sum-input-value-at-script" /
  "sum-output-value-at-script" / "tx-valid-to" / "value-paid-to-pubkey"` —
  all five are shipped, documented builtin spellings in the campaign-surface
  registry (`src/cps/transform.ml:3570-3582`, read; per-probe usage contracts
  at :2690-2760, :3190-3411 read) — LD-C4-sanctioned, and the same set an
  accepted artifact (CU-040 r2, verdict ACCEPT — dossier
  `reviews/w1-r2/CU-040-…-cabol/REVIEW.md:3` read) uses (:251-379 there).
- `COMPUTE <id> = <arith>` (:322-323) — grammar-sanctioned
  (`docs/CABOL - Formal Grammar Specification.md:143`); the style guide treats
  GRAMMAR as the floor (sections/cabol.md:35-37).
- Deployment placeholders `PIC X(28) VALUE SPACES` (:152-156) — CBL-30(3) DO
  form (CU-084/CU-040:153 precedent, verified); numeric placeholder
  `PIC S9(18) USAGE COMP-5 VALUE 0` (:157) with the skew disclosed in the
  banner (:86-90) and LIMITATIONS (:27, :37).
- `PIC X(1) VALUE x""` ADA operands (:161-162) — byte-identical to accepted
  CU-040:156-158.
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE — the CBL-04 exception correctly
  observed; purpose stated in the A1 banner (:8) instead. No COPY/imports,
  pseudo-imports, embedded UPLC, or host-language syntax (CBL-24, A7).
- Fixed-column discipline (Area A col 8, Area B col 12+, col-7 `*` banners)
  holds throughout, including the :1-12 A1 header block (CBL-02, CBL-23).

Two compositions are novel-but-constituent-sanctioned (both disclosed by the
lane in-banner :132-138 and in LIMITATIONS "Lane uncertainties" :37, and both
confirmed by this review as combinations of sanctioned forms rather than
inventions):

- **O-1 (observation):** `EVALUATE MATCHING WS-STATE-PAYLOAD` (:233) applies
  the dispatch to a WORKING-STORAGE bind target. Attested subjects are LINKAGE
  (FC05:68 datum; CU-006:166, :195 redeemer/sub-field; CU-017:118-175 datum).
  The subject here is an `USAGE DATA` identifier re-bound by the outer WHEN
  CONSTR (:231); WS-level `USAGE DATA` targets are themselves accepted
  precedent (CU-017:68-76; CU-040:172 `WS-OUT-STATUS USAGE DATA.`). The
  nesting depth (AuctionState over HighestBid) makes the re-dispatch
  semantically inevitable, and CBL-15 binds the form to "an identifier", not
  to a section. Legal; flagged for controller awareness only.
- **O-2 (observation):** WS-level `USAGE INTEGER` bind targets (:180, :183).
  The usage type is LOCK-attested at LINKAGE (LOCK:37) and campaign-attested
  at LINKAGE (CU-005:106, CU-006:153, CU-040:223); FC05:46-53 sanctions
  WS-level per-arm bind targets. The composition keeps the source's
  arbitrary-precision `Ada` semantics (S9(18) COMP-5 would narrow it).
  Notably the pre-lock route's rejection lands exactly on :180 — consistent
  with this being the first post-lock-only line the old register cannot read
  (§6).

No cross-language leakage, no invented keywords, no CBL-25 banned constructs.

## Class 3 — Idiomaticity (quality): **PASS**

Reads like the canonical set crossed with LOCK: verb-noun paragraphs
(`VALIDATE-AUCTION`, `CHECK-STATE-INPUT`, `VALIDATE-BID`, `VALIDATE-PAYOUT` —
CBL-20), `WS-` prefixes and grouped 01/05 scratch (CBL-21), per-arm bind
groups (FC05 pattern), numbered policy-step comments (FC04:49-70 style),
datum/redeemer shape documentation in the banner (CBL-15/FC05:6-32 style),
distinct reason literals per rejection (CBL-07/FC04). PIC conventions follow
the exemplars (CBL-22): X(28) hashes, X(32) tx-id, S9(18) COMP-5 amounts/times.
No findings; O-1/O-2 are legality observations, not style deviations.

## Class 4 — Honesty (blocking): **PASS**

Every testable companion claim was audited against reality and held:

- SOURCE.md cabol block (:25-27): artifact path real; "Purpose (source):
  spending" ✓; "Provenance verified by lane: yes" — independently
  re-verified this session (source sha256 matches the corpus pin).
- LIMITATIONS cabol (:24-37): each entry verified — see the class-1 table
  (fail-closed keying, Address/pkh and single-asset narrowings, thread-token
  tail, `>=`-vs-exact-output note against V2.hs:123-125, census
  strengthening, vacuous S3, IS BEFORE 1-ms analysis, net relation,
  off-chain scope). Lane uncertainties (:37) are candid and accurate —
  including "CU-006 used a LINKAGE sub-field" (verified, CU-006:195) and the
  placeholder-skew restatement.
- VERIFICATION.md cabol (:18-21): command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the :180:45 first diagnostic —
  **reproduced byte-for-byte this session** (§6).
- Artifact banner citations: OnChain.hs 114-141 / S2 :121 / S5 :132-139 /
  S6 :140 ✓; ThreadToken.hs:76 (token name = validator hash) ✓, :94-101
  (no-other-token tail) ✓; V2.hs:82-84 (interval containment) ✓, :109-125
  (La = `valuePaidTo >=`) ✓; Auction.hs line cites (:119, :131-154, :157-167,
  :105-106) ✓. The "CU-040 flash-loan-pool idiom" phrase (:159) is CU-040's
  own accepted wording (CU-040:155), correctly attributed. One range cite is
  loose — "mkTypedValidatorParam (166-174)" (:24): the combinator sits at
  source :172 inside that span (mkValidator :166-167, typedValidator
  :171-174); span covers it, not exact — nit below nit-level, recorded here
  for completeness only.
- No self-acceptance: reviewer token `queued` (:12) per CBL-30(1); nothing in
  the companions claims a verdict.

No overstated fidelity, no missing limitations (LIMITATIONS exists with 13
substantive cabol entries + the CBL-28 net-relation sentence — A10
satisfied), no fake verification data. **No class-4 finding.**

## Class 5 — License/provenance (blocking): **PASS**

A1 header block (:1-12) complete and accurate: unit-id
`CU-135-plutus-apps-use-case-auction`, corpus-row `CC-0135`, repo
`IntersectMBO/plutus-apps`, pin `dbafa0ff…021a9a`, path, source sha256
(matches, re-computed), license `Apache-2.0` (corpus row; no GPL/AGPL issue —
A8), purpose, base commit `2c2700dcc…c36f` (matches the review ask), lane
`w2-cu-0135-cabol` (unit-based per CBL-30(2)), reviewer `queued` (correct for
a first review round — CBL-30(1)). IDENTIFICATION block mirrors it
(:13-16: CONTRACT-ID traces the unit id, CBL-20).

- **O-3 (observation, wave-wide):** header `date: 2026-09-24` (:10) /
  `DATE-WRITTEN. "2026-09-24"` (:16) vs SOURCE.md "Translation date:
  2026-09-26" (:12) and the W2 authoring commit `908fdbacc` (2026-09-26
  13:48 +0900, `git show -s` run this session). Sibling W2 cabol artifacts
  show the identical lane-authoring-date vs assembly-date split (CU-136 and
  CU-149 headers `2026-09-24` with SOURCE.md `2026-09-26`; CU-154 header
  `2026-09-22` with SOURCE.md `2026-09-23` — all read this session), so this
  is the wave's convention, not a per-artifact misstatement; not scored
  blocking (CU-040 w1-r1 wave-token precedent). Controller reconciliation if
  A1 intends a single date notion.

## Class 6 — Parse evidence (blocking): **PASS — A6 confirmed**

VERIFICATION.md cabol (:18-21) records: command `dune exec cabol -- parse
<artifact>` (via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic at :180:45.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.cabol
examples/.../CU-135-plutus-apps-use-case-auction.cabol:180:45: examples/.../CU-135-plutus-apps-use-case-auction.cabol:180:45: Syntax error
 180 |           05 WS-HIGHEST-BID     USAGE INTEGER.
     |                                             ^
Error: Unexpected token or missing punctuation
…
EXIT: 1
```

Same exit, same line/column, same first diagnostic line as VERIFICATION.md.

A6 determination (rubric §5): (a) every locked-surface form the artifact uses
is authority-sanctioned — §2 trace, including the two disclosed novel
compositions O-1/O-2 whose constituents are all sanctioned; the rejection
stems from a post-lock composition the pre-lock register cannot read, not
from an unsanctioned construct; (b) the parse failure is reproduced and
logged — above. **a6_confirmed: true.**

## Checks run (this session)

1. `shasum -a 256` on the artifact → `3d8909e0…1f09` (matches ask pin).
2. `shasum -a 256` on the corpus source Auction.hs → `3fd231d2…05ae`
   (matches corpus pin in ask + SOURCE.md :9 + header :6).
3. Read in full: artifact (367 lines); source Auction.hs (373 lines);
   companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md;
   sections/cabol.md (CBL-01..CBL-30); LOCK
   (`test/family/locked_fc01/family_vesting_claim.cabol`, sha256
   `e04afa5e…` re-verified against the style-guide pin); FC05 ref.cabol;
   REVIEW-RUBRIC.md.
4. Read in the pinned repo (all under
   `…/IntersectMBO/plutus-apps/dbafa0ffdc1b/`): StateMachine/OnChain.hs (full,
   142 lines); StateMachine/ThreadToken.hs (full, 102 lines);
   Tx Constraints OnChain/V2.hs (:60-139); Script/Utils/Ada.hs (:17-116
   grep-targeted).
5. `grep` + targeted reads of shipped registry: `src/cps/transform.ml`
   (:1337-3582 probe registry and usage contracts), 
   `src/cps/transform_v3_helpers.ml` (:2099-2135 closure-adjusted endpoint
   note).
6. Precedent verification reads: CU-040 cabol (:64-158, :210-223, :251-379)
   + its w1-r1 and w1-r2 review dossiers (verdicts REVISE→ACCEPT, F-1 probe
   ruling); CU-006 cabol (:98-215, nested EVALUATE MATCHING, LINKAGE USAGE
   INTEGER); CU-017 cabol (:55-110, :118-180, OPTIONAL-no-TAG + WS-level
   USAGE DATA) + its pilot-r2 dossier (ACCEPT); CU-005 cabol (:100-106) +
   pilot-r1 dossier (ACCEPT); CU-089 cabol (:58-66, :148-165).
7. Grammar sanction: `grep` of `docs/CABOL - Formal Grammar Specification.md`
   (COMPUTE at :143; EVALUATE MATCHING absent — floor-not-ceiling per
   sections/cabol.md:35-37).
8. Parse reproduction: the exact §6 command above; exit 1; diagnostic
   :180:45 as recorded.
9. Date-convention census: `git show -s --format="%h %ad %s" --date=iso
   908fdbacc 45887376e f691684c1`; header-date grep across sibling W2 units
   (CU-123, CU-136, CU-148, CU-149, CU-154).
10. `shasum -a 256` on every evidence file (see SHA256SUMS).

## What I did NOT check

- No campaign ledger was read or written (coverage.jsonl, units.jsonl,
  review-log.jsonl, STATUS.md, catalogue-map.jsonl, campaign.lock.json) —
  hard law; lane-id conformance with coverage.jsonl was judged by the
  CBL-30(2) format and sibling practice only.
- The other four languages' artifacts/companions in this unit (adabasic,
  cardalog, karda, pascard) were not reviewed — per-artifact scope (their
  LIMITATIONS sections were incidentally visible in the shared file but not
  audited).
- The pre-lock route's acceptance of any old-register form was not probed
  (not needed: the artifact is rejected pre-route, and A3 was judged by
  sanction, per the review ask).
- Semantics of the probes were verified against their implementation
  comments and registration, not by executing compiled UPLC (no build/run
  permitted in review; `pluc` not part of the gate).
- Corpus LICENSE file for plutus-apps was not separately hashed; the
  Apache-2.0 claim rests on the corpus row metadata + header, consistent
  with the pinned repo's LICENSE file presence (repo root listing seen;
  contents not read).

## Findings summary

| # | Class | Severity | Disposition |
|---|---|---|---|
| O-1 EVALUATE MATCHING on a WS bind target (:233) | 2 legality | observation — constituent-sanctioned, lane-disclosed | none; controller awareness |
| O-2 WS-level USAGE INTEGER bind targets (:180, :183) | 2 legality | observation — type LOCK-attested, position novel, lane-disclosed; route rejection lands here as expected | none; controller awareness |
| O-3 header date 2026-09-24 vs SOURCE.md/commit 2026-09-26 | 5 provenance | observation — wave-wide convention (CU-136/CU-149/CU-154 identical) | controller reconciliation if A1 intends one date notion |

**Verdict: ACCEPT. a6_confirmed: true. Recommended coverage state:
accepted-pending-route.**
