# VERDICT: ACCEPT — CU-006-cardano-foundation-template-auction-scal × adabasic (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (workspace instructions); review-round
  label per the ask: W2-r1, date 2026-09-22 (campaign plan T-21); checks executed and dossier written
  2026-09-26.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review: `908fdbacc` ("corpus-idiomatic: W2 authoring (T-19/T-12) — 120 artifacts across
  24 units, unit docs assembled, mechanical gates run (120/120 A1 OK)", 2026-09-26 13:48:55 +0900),
  branch `integration/corpus-idiomatic-translation-20260917`; no branch switch, git read-only only.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.abas`
  sha256 `95bd22588e5fc607b65b26a04ea1e13b8de36384d172315641fea326cf319aad` — **verified by my own
  `shasum -a 256` this session; matches the ask's pin and the `coverage.jsonl` row for this cell
  (my read-only grep).**
- **a6_confirmed: true** (§6); recommended controller recording: **accepted-pending-route** (a6 true +
  the pre-lock route rejects with a reproduced, logged diagnostic).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w2-r1/CU-006-cardano-foundation-template-auction-scal-adabasic/`, created with
  `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was modified — `coverage.jsonl` was read once,
  read-only, to test header/ledger consistency (W1 dossier precedent). No `src/`, `test/`, `Makefile`,
  `examples/` (beyond reading), `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or
  locked-surface-migration file was created, modified, or staged. The artifact and its unit companions
  were not modified. No corpus code was executed (corpus files read and hashed only). No `dune build` /
  `make` was run; the parse check used the pre-existing `_build/install/default/bin/adabasic` exactly
  as the ask prescribed.
- bias control: the translator's self-report was not requested, not reconstructed, and is not in the
  repo. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as controller-assembled claims to
  audit; **none was credited as proof** — every claim below was re-derived this session from the
  artifact bytes, the corpus source (read in full, 863 lines), the vendored pinned scalus copy, the
  Phase 8 authority, the locked fixture, the style guide, or the ledger.

## 0. Verdict in one paragraph

**Zero blocking findings in all six classes.** The artifact is a fully sanctioned locked-surface
fail-closed translation (ABA-22 rung b, the CU-042 accepted pattern) of the Scalus auction validator's
spending arm: every source leg is either traceable in the body or recorded in LIMITATIONS with an
accurate surface-capability ground, every source line citation I tested is accurate, both vendored
scalus helper citations are byte-verified at the cited pin, the net acceptance relation is stated and
correct, the header's substantive provenance is exact against the corpus checkout and catalogue, and
the parse gate is reproduced byte-for-byte. Two header tokens (`lane:` zero-padding, `date:`) diverge
from the ledger row in exactly the way the accepted W1 record treats as a carried, controller-level,
wave-wide convention matter (W1-r2 CU-040 dossier S-1/O-2; the accepted, ledger-pinned CU-001/CU-040
bytes carry the identical drift) — recorded as non-blocking observations in §5, not cell defects.

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** (863 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/fullstack/scalus/Auction.scala`,
sha256 `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` — matches the ask's
expected value, the artifact header `:6`, and SOURCE.md:9 (my `shasum -a 256`).

The on-chain subject is `AuctionValidator extends DataParameterizedValidator` (Auction.scala:104-467):
one parameterized script with a `spend` (:107-160) and a `mint` (:367-381) handler. The artifact
renders the spending purpose only; the mint arm is a recorded gap (LIMITATIONS adabasic bullet 1;
header comments :20-26). Per the ask's fidelity law, a dual-purpose source rendered to its expressible
purpose with the other recorded is acceptable — the recording here is accurate and complete.

Traceability (source → artifact line / LIMITATIONS entry; all line numbers verified against my own
read of the source):

| Source leg (Auction.scala) | Disposition in artifact | Evidence |
|---|---|---|
| `redeemer.to[Action]` decode, :116 | `SELECT CASE REDEEMER` + `CASE ELSE` rejects decode failures | `.abas:96,117-118`; header :75-76; LIMITATIONS — accurate |
| `Action.Bid` arm :117-141 → `handleBid` :163-255 | `CASE Bid` → `REJECT "bid policy is not enforceable on this surface"` | `.abas:97-101`; fail-closed per ABA-22(b) |
| input-index self-guard `input.outRef === txOutRef`, :120 | gap (redeemer indices unreadable) | LIMITATIONS bullet 4 — accurate |
| script-credential + inline-datum decode, :122-130 | `DIM AuctionState AS Datum = Ctx.Datum`; credential half carried only implicitly by the SPENDING purpose constraint | `.abas:94`; header :28-33; LIMITATIONS bullet 14 — disclosure accurate (source re-reads the spent output's inline datum; `Ctx.Datum` is the Spending ScriptInfo datum view, same content for inline-datum spending) |
| bid time fence `isEntirelyBefore(auctionEndTime)`, :175-178 | gap — reads the validity **upper** bound | verified: vendored pin `scalus3/scalus/ea3f939bdc3b`, v1 `Contexts.scala:264-270` reads `self.to` only (my `sed -n '245,275p'`); LD-A3 exposes no upper bound (ABA-08); LIMITATIONS bullet 3 — accurate |
| bidder signature :181-184; seller-cannot-bid :187-190; raise :193-196 | gaps (bidder/amount are redeemer payload; payload binding unattested, ABA-20) | LIMITATIONS bullets 5-6 — accurate |
| continuing-output legs :199-234 (address pin, datum equality, NFT preserved, lovelace ≥ bid) | gap (no output/value access) | LIMITATIONS bullet 7 — accurate (ABA-08/ABA-20) |
| previous-bidder refund legs :237-252 | gap | LIMITATIONS bullet 8 — accurate |
| `Action.End` arm :142-157 → `handleEnd` :258-365 | `CASE Settle` (rename disclosed) with the two expressible legs, then fail-closed | `.abas:102-114` |
| end time fence `isEntirelyAfter(auctionEndTime)`, :268-271 | `REQUIRE Ctx.ValidityStart > AuctionState.AuctionEndTime` | `.abas:107`; reduction verified below |
| one-NFT-per-tx input fold :273-284 | gap (no loop, ABA-13) | LIMITATIONS bullet 9 — accurate |
| winner branch :286-340 (winner≠seller :289-292; winner output :295-315; seller payout + scriptHash tag datum :318-340) | gaps | LIMITATIONS bullets 11-13 — accurate |
| no-bid seller signature `isSignedBy(seller)`, :345-348 | `REQUIRE AuctionState.Seller IN Ctx.Signers`, tightened to **always** | `.abas:111`; ground verified: v3 `Contexts.scala:1092-1093` `isSignedBy` is `signatories.contains` (my `sed -n '1085,1100p'`), exactly `IN Ctx.Signers`; tightening disclosed because `highestBidder: Option[PubKeyHash]` cannot be inspected (LIMITATIONS bullet 10; header :58-62) — accurate |
| no-bid seller reclaim outputs :350-365 | gap | LIMITATIONS bullet 12 — accurate |
| `Action.Start` spend arm fails unconditionally, :159-160 | `CASE Start` → `REJECT "start action is only valid for minting"` | `.abas:115-116`; message preserved with disclosed lowercasing (LIMITATIONS last bullet; header :74-75) |
| mint arm :367-381 + `handleMint` :383-455 + `handleBurn` :457-466 | purpose gap | LIMITATIONS bullet 1 — accurate |
| one-shot `TxOutRef` parameter: decoded in spend but unused (:114), consumed only by the mint arm (:392-396) | no parameter rendered | header :24-26; LIMITATIONS bullet 15 — accurate (spend binds `oneShot` at :114 and never reads it again; my read of :107-160) |

**Time-fence reduction (the one non-trivial semantic claim), independently re-derived:**
vendored pin `ea3f939bdc3b`, v1 `Contexts.scala:253-259` (my `sed`): `isEntirelyAfter(t)` =
closed finite lower bound `from` → `t < from`; open finite → `t <= from`; non-finite → `false`.
LD-A3/ABA-14 fix `Ctx.ValidityStart` as: closed `t→t`, open `t→t+1 ms`, infinite/malformed → reject.
So closed arm: `t < from` ⟺ `ValidityStart > t`; open arm: `t <= from` ⟺ `from+1 > t` ⟺
`ValidityStart > t` (integer ms). Both finite arms reduce to the artifact's strict
`REQUIRE Ctx.ValidityStart > AuctionState.AuctionEndTime` — the ABA-21 helper-pinning method applied
to the scalus helper, grounded in the helper's own source (the same method CU-042 accepted used).
The infinite-lower-bound class is `false` in the source and rejects at `Ctx.ValidityStart` here —
the header's "the surface is stronger on that class" (:55-57) is accurate. Corroborated by the
source's own off-chain driver: `validFrom(auctionEndTime + 1000)` (Auction.scala:810).

**Branch order and labels:** source `spend` match order is Bid (:117), End (:142), Start (:159);
artifact order is Bid, Settle, Start, ELSE (`.abas:97,102,115,117`) — source order preserved. The
`End`→`Settle` rename is disclosed in place (`.abas:103-104`) and follows the accepted CU-005
precedent (CU-005 `.abas:37-41`, "Source action END, renamed: END collides with the case-insensitive
structural keywords"; verified against CU-005's current bytes, sha `ee5b3261…` = its coverage row).

**Net acceptance relation:** every artifact path terminates in `REJECT` or a failed `REQUIRE`
(`.abas:101,107,111,114,116,118`), so the artifact accepts no spends; the source accepts correctly
formed Bid and End transactions. The header (:69-72) and LIMITATIONS (bullet 16) state exactly this
("strictly stronger than the source") — accurate against the bytes, and ABA-22's mandatory
net-relation sentence is present.

**No silent simplification found.** Every dropped policy-bearing check, literal, and branch is in
LIMITATIONS with a correct capability ground; the two in-place renames/message-case deviations are
doubly disclosed (artifact comments + LIMITATIONS).

## 2. Surface legality (blocking) — PASS, zero findings

Complete operational inventory of the artifact body (`.abas:85-121`), each form with its sanction:

| `.abas` line(s) | Form | Sanction |
|---|---|---|
| :1-83 | apostrophe comment block (provenance + grounding) | LD-A3 ("AdaBasic comments start with apostrophe or REM"), ABA-02 |
| :85 | `CONTRACT FamilyAuction` / :121 `END CONTRACT` | locked fixture :1,15 (sha `964b9604…`, re-verified by me = style-guide pin); ABA-01/ABA-17 |
| :86 | `TARGET PlutusV3` | fixture :2; LD-A3 checked-meaning table ("The locked AdaBasic fixture is the normative spelling") — this is the form the pre-lock route rejects (§6) |
| :87 | `USES DatumV1` | fixture :3 pattern (one module per line, LD-A3); campaign datum-module stand-in disclosed in place (:78-83) and in LIMITATIONS — the CU-005 (`AuctionDatumV1`) / CU-042 (`ConfigV1`) accepted convention; no schema products resolve at base `2c2700dcc` |
| :89-90 | `VALIDATOR Auction` + `SPENDING CONTEXT Ctx` | fixture :5-6; LD-A3 |
| :94 | `DIM AuctionState AS Datum = Ctx.Datum` | fixture :7; ABA-07 |
| :96 | `SELECT CASE REDEEMER` | Phase 8 authority LD-A4 supplemental form (my extraction of the HTML: "SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT \"refund is unavailable\" CASE ELSE REJECT \"unsupported redeemer\" END SELECT") |
| :97,102,115 | bare constructor case labels `Bid` / `Settle` / `Start` | LD-A4's `Claim`/`Refund` shape |
| :101,114,116,118 | `REJECT "<message>"` | ABA-06; LD-A4 |
| :107 | `REQUIRE Ctx.ValidityStart > AuctionState.AuctionEndTime` | fixture :11 family; strict `>` spelling is ABA-21's pinned DO (`REQUIRE Ctx.ValidityStart > …`, CU-005 r1-accepted precedent) |
| :111 | `REQUIRE AuctionState.Seller IN Ctx.Signers` | fixture :10 verbatim shape; ABA-15 |
| :117-118 | `CASE ELSE` + `REJECT "unsupported redeemer"` | LD-A4 verbatim, including the message string |
| :119-121 | `END SELECT` / `END VALIDATOR` / `END CONTRACT` | fixture :14-15; LD-A4 |

No invented syntax, no pre-lock/locked mixing (ABA-19), no sibling-language leakage: no `*>`
comments, no `WITH`/`MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no `FOR EACH`/`SUM`, no `TYPE`
declarations, no value/crypto predicates, no numeric REJECT codes — I swept the file for each of
these pre-lock forms specifically. Every path terminates explicitly (ABA-05: `REJECT` or failed
`REQUIRE`; LD-A4 "the compiler never manufactures a branch" — none is needed). Datum field access
goes through the decoded local (ABA-09), fields PascalCase (ABA-17), 4-space indent per level with
keywords uppercase (ABA-18; the 8/12-space nesting under `CASE` matches accepted CU-005/CU-042).

Route behavior is evidence, not a defect (rubric §5): the route's rejection targets `TARGET
PlutusV3` at :86 — the fixture's normative spelling — see §6.

## 3. Idiomaticity (quality) — PASS, zero findings

Reads as the accepted campaign register, not merely as legal surface:

- **ABA-10** — one `REQUIRE` per condition, in source order, each with a rationale comment
  (`.abas:105-110`); no folded conditionals.
- **ABA-12** — `SELECT CASE` totality explicit with `CASE ELSE`; per-case comments carry the source
  grounding.
- **ABA-17/ABA-18** — `CONTRACT FamilyAuction` PascalCase, validator `Auction`, context `Ctx`,
  typed local `AuctionState`, datum fields `AuctionEndTime`/`Seller` PascalCased from the source's
  `auctionEndTime`/`seller` (:34-39), keywords uppercase, apostrophe comments, one statement per
  line, four-space indent.
- **ABA-02** — provenance key block immediately before the grounding essay and `CONTRACT`; the long
  essay matches the accepted CU-042 shape (keys :1-12, essay :14-65, `CONTRACT` :67 — same layout
  here: keys :1-12, essay :14-83, `CONTRACT` :85). Lowercase key spellings are the established
  accepted convention (pilot/W1 artifacts CU-005, CU-042 identical; ABA-02: keys are "campaign
  metadata convention … not language syntax"). Not findings.
- **ABA-22** — posture ladder rung (b) applied uniformly, one message per inexpressible leg, with
  the mandatory net-relation sentence in both the header and LIMITATIONS; the two kept `REQUIRE`s
  before the Settle `REJECT` follow the accepted CU-042 pattern (CU-042 `.abas:89-90`: `REQUIRE
  VestingConfig.Beneficiary IN Ctx.Signers` then `REJECT "withdrawal cannot be verified"`; W1
  accepted, ledger-pinned sha `00af191b…` = current bytes, my hash).

The fail-closed Settle (vs CU-005's fail-open-leaning `ACCEPT` after the same two REQUIREs) is a
justified rung choice, not a defect: ABA-22(b) applies precisely when "accepting would authorize
unverified state transitions" — the artifact's own words (:67-69) — and the net relation is honestly
stated for the choice made.

## 4. Honesty (blocking) — PASS, zero findings

Every testable companion claim audited against reality (controller-assembled docs credited as proof
of nothing):

| Claim (location) | My verification |
|---|---|
| Artifact sha `95bd2258…` (ask pin; coverage row) | my `shasum -a 256` — match |
| Source sha `425d6cfc…` (header :6; SOURCE.md:9) | my `shasum -a 256` of the corpus checkout — match |
| License MIT (header :7; SOURCE.md:10; corpus row CC-0006 per ask) | pinned checkout `LICENSE` reads "MIT License / Copyright (c) 2025 Cardano Foundation" (my read, sha `8e789817…`). Nuance checked: the source's *blueprint metadata* string says `license = Some("Apache-2.0")` (Auction.scala:489) — that labels the blueprint descriptor object, not the source file; the repo license and corpus row are MIT, which is what the header records. No conflict |
| Corpus row CC-0006 = "Cardano Foundation template — Auction (Scalus)", Auction | `catalogue/tables/contract_catalogue.jsonl:6` (my grep) — ID, title, use case match; row's script purpose "Spending" consistent with the rendered arm |
| Datum shape "five fields" (:34-41) vs CU-005's aiken six-field shape (schema note :78-83) | source `case class Datum` has exactly seller/highestBidder/highestBid/auctionEndTime/itemId (:34-41) — match |
| Action constructors and payloads (:57-93) | match my read: Start 4 fields, Bid 5 fields, End 3 fields |
| spend arm structure :107-160, mint arm :367-381, handleMint :383-455, handleBurn :457-466 | all line ranges match my full read |
| `isEntirelyAfter` v1 Contexts.scala:253-259; `isEntirelyBefore` :264-270 (header :51-56, :43-45) | byte-verified at vendored pin `ea3f939bdc3b` (my `sed -n '245,275p'`): def spans exactly :253-259 and :264-270; semantics as quoted ("closed arm time < from, open arm time <= from"; "reads self.to only") |
| `isSignedBy` = `signatories.contains`, v3 Contexts.scala:1092-1093 (header :58-60) | byte-verified at the pin (my `sed -n '1085,1100p'`): the def lands exactly at :1092-1093 |
| one-shot consumed only by mint (handleMint leg 1, :392-396); spend binds it unused (:109-114) | verified: :114 `val oneShot = oneShotData.to[TxOutRef]` never read again in spend; :393-396 `require(txInfo.inputs.exists(_.outRef === oneShot), …)` |
| CU-005 rename precedent; "CU-005 Settle posture" (always-seller-signature) | CU-005 `.abas:37-41` rename comment and :50 unconditional `REQUIRE AuctionState.Seller IN Ctx.Signers` — verified on current bytes |
| "CU-042 accepted pattern" (REQUIRE-then-REJECT), in LIMITATIONS lane notes | CU-042 `.abas:89-90`, W1 accepted, ledger sha = current bytes — verified |
| Net acceptance "accepts no spends … strictly stronger" (header :69-72; LIMITATIONS bullet 16) | artifact bytes: all four cases end in `REJECT` — accurate |
| "Provenance verified by lane: yes" (SOURCE.md:21) | consistent with the exact header sha/path/pin, all of which I re-verified independently |
| LIMITATIONS lane uncertainties (scalus pin taken from corpus dir name, not git-confirmed; parse route not run by lane) | honest disclosures: the cited pin lines exist and match (my reads above); the lane not running the route is consistent with VERIFICATION.md recording the controller-run W2 gate, which I reproduced (§6) |

No overstated fidelity (the artifact claims strictly *stronger*, and is), no missing limitations
(LIMITATIONS enumerates every dropped leg I could identify in the source), no fake verification data
(the parse record reproduces byte-for-byte, §6).

## 5. License/provenance (blocking) — PASS, with two non-blocking systemic observations

Header inventory (`.abas:1-12`) against the ask and reality: `unit-id` ✓, `corpus-row` CC-0006 ✓
(catalogue), `source-repo` ✓, `source-commit` `cbc86fc5…` ✓ (ask + checkout path), `source-path` ✓,
`source-sha256` ✓ (my hash), `license` MIT ✓ (pinned LICENSE), `purpose: spending` ✓ (expressible
arm; mint recorded), `base-commit` `2c2700dcc…` ✓, `reviewer: queued` ✓ (correct for a first review
round per the ask's reviewer-field law and ABA-24(1)). Header precedes `CONTRACT` as an apostrophe
block (ABA-02). A1 complete; A8 clean (MIT, no GPL/AGPL question).

**S-1 (systemic, controller-level — NOT a cell correction):** header `:11` reads
`lane: w2-cu-0006-adabasic`; the `coverage.jsonl` row for this exact artifact (sha-pinned to the
bytes I reviewed) records `"lane": "w2-cu-006-adabasic"` — a zero-padding-only difference in the
unit number; wave prefix, `cu` namespace, and language suffix all match ABA-24(2). The W2 wave is
internally uniform (sibling headers I read: CU-008 `w2-cu-0008-adabasic`, CU-012 `w2-cu-0012-…`,
CU-018 `w2-cu-0018-…`, CU-024 `w2-cu-0024-…`, all vs 3-digit ledger lanes), so no per-cell edit
could converge without desynchronizing the wave. This is strictly milder than the W1 defect class
(retired `cc` namespace): the accepted, ledger-pinned W1 bytes carry the identical padding drift —
CU-001 header `w1-cu-0001-adabasic` vs ledger `w1-cu-001-adabasic` (current bytes hash
`056602dc…` = ledger sha), CU-040 header `w1-cu-0040-adabasic` vs ledger `w1-cu-040-adabasic`
(current bytes `bc6798de…` = ledger sha) — and the W1-r2 CU-040 dossier ruled the analogous conflict
a carried, controller-level matter ("Recommendation unchanged: the controller reconciles
wave-wide", w1-r2 CU-040 REVIEW.md S-1). Same disposition here: record, reconcile wave-wide at the
controller, do not revise the cell.

**O-1 (systemic, controller-level):** header `:10` `date: 2026-09-24` vs SOURCE.md:12 "Translation
date: 2026-09-26", VERIFICATION.md:3 "date: 2026-09-26 (W2 authoring gate)", and the coverage row's
`"date": "2026-09-26"`. LIMITATIONS discloses the header tokens "were fixed by the ask and used
verbatim" — i.e. 2026-09-24 is the wave's ask-pinned label; the artifact was committed in the W2
authoring batch `908fdbacc` (2026-09-26 13:48:55 +0900, my `git log`). Identical drift was carried
as non-blocking in W1 (w1-r2 CU-040 REVIEW.md O-2: "a wave-wide convention question for the
controller; not a cell defect") and the accepted CU-001/CU-040 bytes carry header 2026-09-22 vs
ledger 2026-09-23. Same disposition.

## 6. Parse evidence (blocking) — PASS; **a6_confirmed = true**

VERIFICATION.md adabasic section (lines 9-14) records: command `dune exec adabasic -- parse
<artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…CU-006-cardano-foundation-template-auction-scal.abas:86:1: [ABAS-E2101] TARGET requires a dotted
target name`, date 2026-09-26, base pin `2c2700dcc…`. A5 data complete.

My reproduction (the ask's prescribed command, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.abas:86:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to VERIFICATION.md's recorded first diagnostic line; artifact line 86 is indeed
`TARGET PlutusV3` (the locked-fixture normative spelling, fixture :2). A6 determination per rubric
§5: (a) every locked-surface form the artifact uses is authority-sanctioned — the full 21-form
inventory in §2; the rejected construct is the fixture's own `TARGET PlutusV3`, rejected only
because the pre-lock route still wants the retired dotted spelling (ABA-03's DON'T) — and (b) the
parse failure is reproduced by me and logged in VERIFICATION.md. **a6_confirmed = true**; the
artifact qualifies as `accepted-pending-route`. No weakening of the artifact to satisfy the pre-lock
route is demanded or permitted.

## 7. Checks run this session (exact commands)

1. `shasum -a 256 <artifact>` → `95bd22588e5fc607b65b26a04ea1e13b8de36384d172315641fea326cf319aad` (matches ask pin + coverage row).
2. `shasum -a 256 <corpus Auction.scala>` → `425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc` (matches ask/header/SOURCE.md).
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1; diagnostic `…:86:1: [ABAS-E2101] TARGET requires a dotted target name` (byte-identical to VERIFICATION.md).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style guide's normative pin).
5. Read in full: artifact (121 lines); corpus source (863 lines); REVIEW-RUBRIC.md; sections/adabasic.md; locked fixture; FC05 `port.abas` (pre-lock contrast); CU-005/CU-042 `.abas` (precedents); SOURCE.md/LIMITATIONS.md/VERIFICATION.md (audited, not credited).
6. `sed -n '245,275p'` and `sed -n '1085,1100p'` on the vendored scalus pin `ea3f939bdc3b` v1/v3 `Contexts.scala` — helper line citations and semantics byte-verified.
7. `head -5 <pinned checkout>/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation".
8. `grep CC-0006 catalogue/tables/contract_catalogue.{csv,jsonl}` → row matches (title, Auction, Scalus, Spending).
9. Python text extraction of PHASE8-DESIGN-ACTIONS.html around `LD-A3`/`LD-A4`/`SELECT CASE`/`REJECT "` — LD-A4 supplemental `SELECT CASE REDEEMER … CASE ELSE … END SELECT` and quoted-message `REJECT` forms confirmed verbatim.
10. Header-convention sweeps (grep): W2 sibling `.abas` headers (CU-008/012/018/024: 4-digit `w2-cu-NNNN`, `date: 2026-09-24` uniform); W1/pilot accepted artifacts CU-001/CU-040/CU-042/CU-005 headers + their current shas vs the coverage rows.
11. `coverage.jsonl` (READ ONLY): this cell's row records `lane: w2-cu-006-adabasic`, `date: 2026-09-26`, artifact sha = the bytes under review; all-W2 adabasic rows uniform 3-digit/`2026-09-26`.
12. `git log` (read-only): W2 authoring commit `908fdbacc` 2026-09-26 13:48:55 +0900; repo HEAD at review `908fdbacc`.
13. Module-name uniqueness sweep across W2 scalus twins (`USES`/`DIM` grep): `DatumV1`/`Datum` unique to CU-006 among the twins checked (CU-008/012/018/024/026/030/038 use distinct module names); no same-name/different-shape collision involving this artifact.
14. w1-r2 CU-040-adabasic dossier read (the direct precedent for S-1/O-1 dispositions and for the accepted-pending-route recording).

## 8. What I did NOT check

- No `dune build` / `make` run (forbidden by the ask); the parse gate used the pre-existing
  `_build/install/default/bin/adabasic` binary only. If that binary were stale relative to base
  `2c2700dcc`, the gate evidence would need a controller re-run — I recorded what I ran; the binary
  produced the diagnostic VERIFICATION.md records, consistent with the pre-lock route behavior the
  style guide describes (sections/adabasic.md:29-33).
- Corpus code was never executed (read/hash only); the vendored scalus pin `ea3f939bdc3b` was
  verified as a *file at the cited path with the cited lines*, not as a git commit object (the
  corpus ships it as a directory snapshot; the lane's uncertainty note said the same).
- The corpus catalogue xlsx workbook was not opened; the `.jsonl`/`.csv` table rows were used.
- Sibling-language artifacts (`cabol`/`cardalog`/`karda`/`pascard`) and their LIMITATIONS/VERIFICATION
  sections are other reviewers' cells; I read SOURCE.md's per-language purpose lines only as claims
  about them and audited none.
- L-5 authorship-process provenance (which lane instance authored the bytes) is not recorded in the
  repo beyond the header token; not verifiable by me.
- The W2-selection document (`waves/W2-selection.md`) was not independently audited against the unit
  set; SOURCE.md's reference to it was treated as a pointer, not evidence.
- FC00-FC07 were used for pre-lock contrast only (FC05 read in full; FC01's pre-lock form cited via
  the style guide); per the style guide they are not locked-surface syntax sources, and no artifact
  form relied on them.

## 9. Reviewer identity

model **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (workspace instructions: "Dispatch
through the dynamic-workflow `subagent_model` (`moonshot-kimi/k3`)"); dossier date per the ask
2026-09-22; executed 2026-09-26; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W2 review round 1 (campaign plan T-21). Not the author of the artifact; no translator self-report
seen or sought.
