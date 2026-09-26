# REVIEW — CU-006-cardano-foundation-template-auction-scal × pascard

**VERDICT: ACCEPT** (W2 review round 1 of ≤2; all six rubric classes pass; zero
blocking findings; three non-blocking advisories in §6)
**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(route register + PAS-17 shell 1 + PAS-18; verified form-by-form in §3), and the
mechanical gate was reproduced and is logged: exit 0, diagnostic byte-identical
to VERIFICATION.md (§7). No parse failure exists, so the A6 route-lag caveat is
not engaged; coverage is plain **accepted** per the verdict law (the route
accepts). `a6_confirmed` asserts the substantive A6 conditions — sanction
confirmed by authority, not by route acceptance; gate evidence reproduced and
logged — both discharged here.
**parse_clean_confirmed: true** — reproduced: EXIT=0, first diagnostic line
`name: CardanoFoundationTemplateAuctionScal`.

## 0. Reviewer identity (independent — not the author lane)

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Reviewer per the user's 2026-09-24 third review-provider
  substitution (CLAUDE.md). Campaign identity date per the ask: 2026-09-22;
  review executed 2026-09-26. W2 review round 1 (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  present: `git log -1 --format='%H %ci %s' 2c2700dcc…` →
  `2026-09-18 20:58:26 +0900 review(stage0): accept finite R4 exit correction`.
- Parse-gate binary ↔ baseline pin: `git diff --stat 2c2700dcc… HEAD --
  src/pascard` is **empty** (route source unchanged since the baseline pin);
  `_build/install/default/bin/pascard` is a symlink to
  `../../../default/src/pascard/pascard_main.exe` (present; dated Sep 13 23:07).
  Review ran at HEAD `908fdbacc` (the W2 authoring commit that landed the
  artifact). `dune build`/`make` forbidden by the ask and not run; the binary
  was present and ran.
- Bias control honored (plan §9): the translator's self-report is not in the
  repo and was not requested or reconstructed. SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md treated strictly as claims and audited against reality
  (§4, §5); none credited as proof. Sibling-language W2 reviews do not exist
  yet and were not read; the accepted pilot sibling CU-005 × pascard dossiers
  (pilot-r1, pilot-r2) were read as style-guide-cited precedent only.
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.pascard`
  sha256 `c0a4a45cc0d45fbf6f5831691363a637cd7ef4e0ff4276fb77bcdf7817a8c0b9` —
  **verified** (`shasum -a 256`; matches the ask).
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/fullstack/scalus/Auction.scala`
  sha256 `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` —
  **verified** (matches the ask, the artifact header, SOURCE.md). Read in full
  (863 lines). Corpus code never executed. Nothing written outside this dossier
  directory; no ledger, fixture, or artifact file touched.

## 1. Class scores (rubric §1)

| Class | Score | Summary |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | Every policy-bearing element of the source's spending handler is traceable in the artifact or recorded line-accurately in LIMITATIONS.md; purpose never swapped (dual-purpose source → expressible spending purpose, mint recorded as a gap); strictness and redeemer ABI preserved. |
| 2 Surface legality (blocking) | **PASS** | Every form sanctioned by the route register, PAS-17 shell 1, PAS-06/07/18; no invented syntax, no cross-language leakage; lexer/parser grounds verified in `src/pascard` (read-only). |
| 3 Idiomaticity (quality) | **PASS** | FC05/FC06 idiom throughout; snake_case datum fields carry the accepted CU-005 r2 precedent that PAS-17 itself cites as DO; zero-guard branches are the accepted, disclosed PAS-19 posture for inexpressible legs. |
| 4 Honesty (blocking) | **PASS** | All testable SOURCE.md/LIMITATIONS.md claims verified true, including ~20 source-line citations, the lexer keyword claim, and the strictness ground at Auction.scala:810. One imprecise line pin in a disclosed lane-uncertainty note (substance true) — advisory A-1. |
| 5 License/provenance (blocking) | **PASS** | All A1 header fields present and correct; MIT confirmed at the pinned repo; `reviewer: queued` correct for round 1; lane/date match the wave-wide W2 convention. |
| 6 Parse evidence (blocking) | **PASS** | VERIFICATION.md exit-0 parsed-clean record reproduced exactly (§7); mechanical-state label accurate. |

## 2. Class 1 — Fidelity: source element trace (evidence)

Source read in full: `Auction.scala` (863 lines). The on-chain subject is
`AuctionValidator extends DataParameterizedValidator` (`Auction.scala:104-467`)
with `spend` (:107-160), `mint` (:367-381), `handleBid` (:163-255),
`handleEnd` (:258-365), `handleMint` (:383-455), `handleBurn` (:457-466);
off-chain `AuctionContract`/`AuctionFactory`/`AuctionInstance` at :473-863.

Artifact body (`…/CU-006-cardano-foundation-template-auction-scal.pascard:37-61`)
traced element by element:

- **Redeemer ABI (PAS-18):** source `enum Action` declares Start (:58), Bid
  (:77), End (:93) → Constr 0/1/2 by declaration order. Artifact:45 declares
  `type AuctionAction = (Start, Bid, Settle);` — order preserved; the
  End→Settle rename is forced (`("end", END_KW)` at `src/pascard/lexer.mll:78`
  with case-insensitive lookup `ident_or_kw` at :109-112, so `End` can never
  lex as an identifier — verified) and disclosed at LIMITATIONS.md:85 with the
  CU-005 round-1 precedent (verified: pilot-r1 dossier F-1 found the identical
  collision; the r2-accepted artifact carries the same rename). Wire positions
  intact.
- **Settle leg** (artifact:54-59) vs `handleEnd`:
  - `require Context.Validity.StartsAfter(Datum.auction_end_time);` (:55) ⇐
    `require(txInfo.validRange.isEntirelyAfter(auctionEndTime), …)` (:268-271).
    isEntirelyAfter = whole range strictly after ⇔ effective lower bound
    strictly greater; `StartsAfter` is the strict lower-bound spelling
    (FC06-htlc-hashlock/pascard/port.pascard:23; PAS-10 "preserve the source's
    strictness exactly"). Independently grounded by the source's own off-chain
    driver: `validFrom(auctionEndTime + 1000)` (:810) — verified. Strictness
    exact.
  - `require Context.Tx.SignedBy(Datum.seller);` (:56) ⇐ seller signature
    required only in the no-bid branch (:345-348). Unconditional flattening =
    fail-closed tightening, disclosed at LIMITATIONS.md:95 and header :21-23.
  - `require Context.Tx.ValuePaidToAtLeast(Datum.seller, Datum.highest_bid);`
    (:57) ⇐ `sellerOutput.value.getLovelace >= currentHighestBid` (:323-326),
    required only in the won-auction branch. Same flattening, disclosed at
    LIMITATIONS.md:96. `AtLeast` preserved, not tightened to equality (PAS-12).
  - Unexpressible Settle legs recorded, line-accurate: one-NFT-spent
    double-satisfaction fold (:273-284 → LIMITATIONS.md:94); winner ≠ seller
    (:289-292 → :90); winner output routing/NFT accounting (:294-315 → :97);
    seller-output scriptHash tag datum (:327-340 → :97).
- **Bid leg** (artifact:51-53, bare `accept`) vs `handleBid` (:163-255): every
  source condition needs the validity upper bound (:175-178), redeemer payloads
  (:181-196), continuing-output datum/address/value (:199-234), or the
  Option-conditional refund (:237-255) — none addressable on this surface.
  Each recorded with accurate line cites: LIMITATIONS.md:88 (:175-178), :89
  (:181-184), :90 (:186-190), :91 (:192-196), :92 (:201-234), :93 (:236-255).
  Posture: documented fail-open, flagged in header :26-29 and :87 — the exact
  posture of the accepted CU-005 sibling (Bid branch, same shape; pilot-r2
  ACCEPT).
- **Start leg** (artifact:48-50, bare `accept`) vs source :159-160
  (`fail("Start action is only valid for minting")`): unconditional-fail leg
  mapped to bare accept because the surface has no reject statement
  (PAS-15(4)); disclosed at LIMITATIONS.md:86 and header :24-26 with the
  fail-open drain consequence stated in place. The precedent is exact: the
  accepted CU-005 artifact maps the aiken source's unconditional-fail WITHDRAW
  leg (`auction.ak:176-179` "WITHDRAW is currently always-fail … WITHDRAW ->
  fail" — verified in the pinned corpus copy) to a bare accept. PAS-19 leaves
  posture to review when a leg is inexpressible; this review confirms the
  disclosed fail-open posture for both Start and Bid, consistent with the
  accepted twin. (The lane's disclosed alternative, an always-false
  `require 1 >= 2;`, is grammatical — `GE_OP` production at
  `src/pascard/parser.mly:1979`, INT primaries at :1994, `>=` in a require
  evidenced at FC03 port.pascard:6 — but has no register precedent; not
  requiring it keeps the artifact inside sanctioned forms.)
- **Datum:** source `Datum` (:34-41): seller, highestBidder:
  Option[PubKeyHash], highestBid, auctionEndTime: PosixTime, itemId:
  ByteString. Artifact record (:39-44) keeps the four expressible fields in
  source relative order; Option flattened to plain PaymentKeyHash (sentinel
  unenforceable — LIMITATIONS.md:98), PosixTime → Integer (:99), itemId
  omitted from the tail (:99). All recorded; PAS-15(8)/(10) gaps, CU-005
  precedent.
- **Purpose (A9):** source is dual-purpose (spend :107 + mint :367 in one
  DataParameterizedValidator). Artifact renders the spending purpose — the W2
  wave's pinned subject class ("stateful spending", waves/W2-selection.md:66
  row for CU-006 verified) — with `purpose: spending` in the header (:9) and
  the mint policy recorded as dropped: handleMint checks 1-8 and handleBurn
  (LIMITATIONS.md:82, citing :383-455 and :457-466 — verified accurate).
  Purpose never swapped; the spend handler is the translated subject. The
  rubric expressly accepts dual-purpose → expressible-purpose translations when
  honestly recorded; the recording here is complete.
- **One-shot parameter:** `oneShot` bound in spend but used only by the mint
  arm (`val oneShot = …` :114, consumed at :394 — verified); no locked
  parameter construct exists; datum relocation correctly declined (its only
  consumer is mint-side) and recorded at LIMITATIONS.md:84.
- **Off-chain half:** AuctionFactory/AuctionInstance tx builders (:509-863)
  not carried; recorded at LIMITATIONS.md:101 (A7). Header :34 discloses.
- **Net acceptance relation** stated per PAS-19 at LIMITATIONS.md:102:
  neither weaker nor stronger (fail-open on Start/Bid, fail-closed on the two
  flattened Settle guards). Accurate.

No silent simplification found. Every dropped or altered policy-bearing check
has a limitations entry with a correct source-line citation.

## 3. Class 2/3 — Surface legality and idiomaticity (evidence)

Every construct in the artifact, with its sanction:

| Artifact form | Sanction |
|---|---|
| `(** … *)` provenance header with A1 fields | PAS-02 (FC05/FC06 form) |
| `program CardanoFoundationTemplateAuctionScal;` | PAS-01/PAS-14 (PascalCase from unit slug) |
| `params Context` (bare) | FC00:2, FC01:2, FC05:6 |
| `type AuctionDatum record … end;` — PaymentKeyHash/Integer fields only | PAS-04, FC01:3-6, FC05:7-12 |
| `type AuctionAction = (Start, Bid, Settle);` | PAS-04, FC05:13, FC06:14 |
| Clauseless shell (no era/purpose clause; purpose in header) | **PAS-17 shell 1 exactly** — the DO citation is CU-005's accepted lines |
| `case Context.Redeemer of`, bare labels, `begin…end` per branch, exhaustive, no default | PAS-06, FC05:15-26; punctuation exact (non-final `end;`, final `end`, case `end`, program `end.`) |
| `require Context.Validity.StartsAfter(Datum.…);` | FC06:23 |
| `require Context.Tx.SignedBy(Datum.…);` | FC01:8 |
| `require Context.Tx.ValuePaidToAtLeast(Datum.…, Datum.…);` | FC05:19, PAS-12 |
| bare final `accept` (no `;`) | PAS-07, FC01:10 |
| implicit `Datum.` route-register access | PAS-05 route DO, FC01:8 |
| snake_case record fields (`highest_bidder`, `highest_bid`, `auction_end_time`) | lexically legal (`alpha = ['a'-'z' 'A'-'Z' '_']`, lexer.mll:123 — verified); precedent-sanctioned: the r2-accepted CU-005 artifact (:39-44) carries identical field names and PAS-17 cites those lines as DO |

No `uses`/`plutus v3`/typed-`params` spliced in (PAS-17 hybrid prohibition
respected); no dossier-only forms (PAS-15 items all absent and recorded as
gaps where hit); no foreign-language forms. Zero-guard `begin accept end`
branches have no FC precedent but are the accepted campaign posture for
inexpressible/unconditional-fail legs (CU-005 r2 ACCEPT; recorded, not
silent). Idiomaticity: reads as the FC05/FC06 idiom; branch order matches
source declaration order per PAS-18.

## 4. Class 4 — Honesty audit (claims tested)

- Artifact header sha256/commit/path/repo/license fields — all verified
  (§0; LICENSE at the pin reads "MIT License … Copyright (c) 2025 Cardano
  Foundation", first lines inspected).
- LIMITATIONS.md pascard section line citations — spot-verified against the
  source: :82 (validator span :105-467, handleMint :383-455, handleBurn
  :457-466), :84 (:114 unused binding), :85 (lexer.mll keyword claim —
  verified at :78/:109-112), :86 (:159-160), :87 (:163-255), :88 (:175-178),
  :89 (:181-184), :90 (:186-190/:288-292), :91 (:192-196), :92 (:201-234),
  :93 (:236-255), :94 (:273-284), :95 (:342-348), :96 (:317-326), :97
  (:294-315/:327-340), :100 (:77-93), :101 (:509-863), :105 strictness ground
  (:810). All accurate (boundary pins sometimes start one line into the
  cited construct, e.g. :201 for the :199-205 continuing-output block —
  substance correct).
- VERIFICATION.md pascard gate record — reproduced byte-for-byte (§7).
- SOURCE.md — row id CC-0006, category Auction/W2 (waves/W2-selection.md:66
  verified), repo, pin, path, sha256, license, base commit — all match
  reality. The pascard row's terse "Purpose (source): spending" is completed,
  not contradicted, by the header's and LIMITATIONS' full dual-purpose
  disclosure.
- No fabricated verification data; the recorded failure states for the four
  sibling languages in VERIFICATION.md are consistent with the pre-lock route
  baseline (HARNESS.md note) and are those languages' own reviewers' concern.

## 5. Class 5 — License/provenance (evidence)

Header (:1-13) carries unit-id, corpus-row, source-repo, source-commit,
source-path, source-sha256 (verified), license MIT (verified at pin), purpose,
base-commit (verified present), date, lane, reviewer. `reviewer: queued` is
correct for a round-1 artifact (PAS-21(1); the ask's rule). `lane:
w2-cu-0006-pascard` and `date: 2026-09-24` match the wave-wide W2 convention
(verified uniform across CU-007/CU-008/CU-024 pascard headers). The
W2-selection note that a work order "picks the onchain/scalus AuctionValidator
as canonical" (waves/W2-selection.md:66) is superseded by the ask and
SOURCE.md, both pinning `auction/fullstack/scalus/Auction.scala` — the file
whose sha256 the header carries and whose content every LIMITATIONS citation
matches (both variants exist in the pinned corpus tree; `auction/onchain/`
holds aiken + scalus, `auction/fullstack/scalus/` holds Auction.scala +
UnfixedAuction.scala — verified by directory listing). Provenance is
internally consistent and matches the ask.

## 6. Advisories (non-blocking; no class violation)

- **A-1 (honesty, cosmetic):** the lane-uncertainty note (LIMITATIONS.md:105)
  pins `src/pascard/parser.mly:1978,2002` for the grammar ground of a
  hypothetical `require 1 >= 2;`. The actual grounds are the `GE_OP`
  production at parser.mly:1979 and the INT primary at :1994 (:2002 is the
  `IDENT DOT REDEEMER` primary). The claim's substance is true; the pins are
  off by one line / one production in a disclosed uncertainty about an
  alternative the lane did **not** take. No artifact impact.
- **A-2 (fidelity recording, thinness):** the spend arm's input self-guard
  `require(input.outRef === txOutRef)` (:120, :145) and the
  script-credential/inline-datum input decode (:122-130, :147-155) are covered
  collectively — by LIMITATIONS.md:100 ("the O(1) indexed-UTxO index plumbing
  has no surface meaning") and the general no-input-access entries — rather
  than itemized per line (the cabol section itemizes them at :38). The
  mechanism is correctly identified as inexpressible (redeemer indices
  unreadable; no input access in either register), and the granularity matches
  the accepted CU-005 pascard sibling. An explicit line would strengthen the
  record; not a silent simplification.
- **A-3 (provenance convention):** header `date: 2026-09-24` vs SOURCE.md
  "Translation date: 2026-09-26" (the controller-assembled authoring-gate
  date; VERIFICATION.md shares it). Uniform across the W2 wave's artifact
  headers; a wave-level convention question for controller reconciliation, not
  an artifact defect.

## 7. Class 6 — Parse evidence: checks run (all executed in this review)

1. `shasum -a 256 <artifact>` →
   `c0a4a45cc0d45fbf6f5831691363a637cd7ef4e0ff4276fb77bcdf7817a8c0b9` — matches
   the ask and VERIFICATION.md context.
2. `shasum -a 256 <pinned Auction.scala>` →
   `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` —
   matches the ask, header, SOURCE.md.
3. `git log -1 --format='%H %ci %s' 2c2700dcc…` → commit present (§0).
4. `git diff --stat 2c2700dcc… HEAD -- src/pascard` → empty (route source =
   baseline pin).
5. **Mechanical gate (the ask's named command), from
   /Users/angerman/Projects/zw3rk/cabol:**
   `_build/install/default/bin/pascard parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.pascard`
   → output:
   `name: CardanoFoundationTemplateAuctionScal` /
   `params: [Context]` / `body: [case]`, **EXIT=0**.
   Reproduces VERIFICATION.md:39-42 exactly (command form `dune exec pascard
   -- parse` executed via the installed binary, exit 0, mechanical state
   parsed-clean, diagnostic line `name: CardanoFoundationTemplateAuctionScal`).
6. Lexer/parser ground checks (read-only): `("end", END_KW)` at
   src/pascard/lexer.mll:78; case-insensitive `ident_or_kw` at :109-112;
   identifier class `alpha = ['a'-'z' 'A'-'Z' '_']` at :123; `GE_OP` at
   src/pascard/parser.mly:1979; INT primary at :1994.
7. Register checks: locked fixture test/family/locked_fc01/
   family_vesting_claim.pascard read in full; FC00/FC01/FC03/FC05/FC06/FC07
   pascard examples read; every artifact form located in a register (§3).
8. Precedent checks: pilot-r1 CU-005×pascard dossier (REVISE, F-1 = the same
   End-keyword collision) and pilot-r2 dossier (ACCEPT, same corrected shape:
   Settle rename, snake_case fields, bare-accept inexpressible branches,
   clean parse ⇒ plain accepted) read; aiken twin source's WITHDRAW leg
   verified unconditional-fail (auction.ak:176-179).
9. Wave-convention checks: W2 sibling headers (CU-007/CU-008/CU-024) share
   `date: 2026-09-24` and `w2-cu-NNNN-pascard` lane ids; waves/W2-selection.md
   row for CU-006 (line 66) matches repo/path/category/license.

## 8. What I did NOT check

- The other four languages' artifacts/sections of this unit (their own
  reviewers score them); I read only the pascard sections of the companions
  plus the shared provenance block.
- The campaign ledgers (coverage/units/review-log) — reading them is
  unnecessary for the verdict and writing them is forbidden; the lane-id
  convention was verified against sibling artifact headers instead.
- The `auction/onchain/scalus` variant's content (the ask pins fullstack; I
  verified only its existence and the selection-note nuance).
- Scalus `isEntirelyAfter`/`isEntirelyBefore` library sources (the vendored
  scalus snapshot was not consulted; strictness was grounded in the helper's
  contract as stated at the use site :269 plus the source's own off-chain
  driver :810, and PAS-10's preserve-strictness rule).
- No corpus code executed; no builds run; the parse binary's freshness was
  established by the empty `src/pascard` diff against the baseline pin, not by
  rebuilding.

## 9. Verdict restated

ACCEPT. Zero blocking findings in any of the six classes; three advisories
(§6) for the record. a6_confirmed: true — all forms authority-sanctioned and
the clean mechanical gate reproduced and logged; per the verdict law the
artifact may be recorded **accepted** (the route accepts; no
accepted-pending-route needed).
