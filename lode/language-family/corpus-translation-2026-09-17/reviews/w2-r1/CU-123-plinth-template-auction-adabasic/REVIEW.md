# VERDICT: ACCEPT — CU-123-plinth-template-auction × adabasic (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (workspace instructions); review-round
  label per the ask: W2-r1, dossier date token 2026-09-22 per the ask (campaign plan T-21); checks
  executed and dossier written 2026-09-26.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review: `908fdbacc` ("corpus-idiomatic: W2 authoring (T-19/T-12) — 120 artifacts across
  24 units, unit docs assembled, mechanical gates run (120/120 A1 OK)"), branch
  `integration/corpus-idiomatic-translation-20260917`; base pin is an ancestor of HEAD (my
  `git merge-base --is-ancestor`); no branch switch, git read-only only.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.abas`
  sha256 `e890d8dc2b545e652b8adda19a1100c4759531d4d09956f79e77b331473b1b05` — **verified by my own
  `shasum -a 256` this session; matches the ask's pin and the `coverage.jsonl` row for this cell
  (read-only grep).**
- **a6_confirmed: true** (§6); recommended controller recording: **accepted-pending-route** (a6 true +
  the pre-lock route rejects with a reproduced, logged diagnostic).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w2-r1/CU-123-plinth-template-auction-adabasic/`, created with `mkdir -p`). No campaign
  ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`) was modified — `coverage.jsonl`/`units.jsonl` were read-only
  greps to test header/ledger consistency (W1/W2 dossier precedent). No `src/`, `test/`, `Makefile`,
  `examples/` (beyond reading), `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or
  locked-surface-migration file was created, modified, or staged. The artifact and its unit
  companions were not modified. No corpus code was executed (corpus files read and hashed only). No
  `dune build` / `make` was run; the parse check used the pre-existing
  `_build/install/default/bin/adabasic` exactly as the ask prescribed.
- bias control: the translator's self-report was not requested, not reconstructed, and is not in the
  repo. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as controller-assembled claims to
  audit; **none was credited as proof** — every claim below was re-derived this session from the
  artifact bytes, the corpus source (read in full, 257 lines), the Phase 8 authority, the locked
  fixture, the style guide, the catalogue, or the ledgers.

## 0. Verdict in one paragraph

**Zero blocking findings in all six classes.** The artifact is a fully sanctioned locked-surface
fail-closed translation (ABA-22 rung b; the CU-006/CU-017 accepted patterns) of the IntersectMBO
plinth-template auction spending validator: every source leg of `auctionTypedValidator`
(AuctionValidator.hs:89-214) is either traceable in the body or recorded in LIMITATIONS with an
accurate surface-capability ground, every source line citation I tested is accurate, the one kept
fence (`from endTime `contains` range` → `REQUIRE Ctx.ValidityStart >= …`) is the ABA-21 inclusive
family and matches the source's closed-bound reading exactly, the net acceptance relation
(strictly stronger — the artifact accepts no spends) is stated in both the header and LIMITATIONS
and is correct against the bytes, the header's substantive provenance is exact against the corpus
checkout and catalogue, and the parse gate reproduces byte-for-byte. Four non-blocking observations
(§5): the wave-wide lane-token zero-padding (S-1) and header-date (O-1) conventions carried exactly
as the accepted W1/W2 record treats them (w1-r2 CU-040 dossier S-1/O-2; w2-r1 CU-006 dossier S-1/O-1),
the `AuctionMintingPolicy.hs` sibling script recorded as unit scope at selection level (O-2), and the
disclosed `AuctionDatumV1` module-name reuse (O-3). One reviewer precision note on the kept fence's
open-bound corner is recorded in §1 (moot under the fail-closed arm; no correction demanded).

## 1. Fidelity (blocking) — PASS, zero findings

Source read **in full** (257 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plinth-template/af68a89b968f/template/src/AuctionValidator.hs`,
sha256 `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` — matches the ask's
expected value, the artifact header `:6`, and SOURCE.md:9 (my `shasum -a 256`).

The on-chain subject of the pinned file is `auctionTypedValidator` (:89-93): one parameterized
**spending** validator (SpendingScript datum match :104-109). Single purpose; artifact renders
spending (`.abas:84`) — no purpose swap, nothing to record under the dual-purpose clause.

Traceability (source → artifact line / LIMITATIONS entry; all line numbers verified against my own
read of the source):

| Source leg (AuctionValidator.hs) | Disposition in artifact | Evidence |
|---|---|---|
| `AuctionParams` record :20-33, applied as lifted Data :228-233 | apEndTime relocated into the datum as `EndTime` (ABA-24(3)); apSeller/apCurrencySymbol/apTokenName/apMinBid consumed only by inexpressible legs, relocate nowhere | header :17-20, :57-61; LIMITATIONS bullets 2, 11, 13 — accurate (:194/:205 use apSeller; :178/:210 use symbol/token; :135 uses apMinBid) |
| `Bid` record :40-47 | flattened into the stand-in schema as `HighestBidder`/`HighestBidAmount`; `bAddr` (:41) dropped | header :66-71; LIMITATIONS bullet 11 — verified: `bAddr` is read nowhere in the validator; the source's own `Eq Bid` (:54-60) compares only `bPkh`/`bAmount` |
| `Eq Bid` compares pkh+amount only, :54-60 | cited as the datum-equality ground for the schema flattening | header :22-24 — accurate (:56-60 `bPkh == bPkh' && bAmount == bAmount'`) |
| datum `AuctionDatum {adHighestBid :: Maybe Bid}` :62-65 | `Maybe` unrepresentable; flattened to always-present fields; the no-bid `Nothing` state inexpressible | header :63-69; LIMITATIONS bullet 10 — accurate (no sum/option spelling on the locked surface; ABA-20 type-declaration row) |
| redeemer `NewBid Bid | Payout` :74-82 (schema index NewBid=0, Payout=1 :82) | `SELECT CASE REDEEMER` with `CASE NewBid` :91, `CASE Payout` :98, `CASE ELSE` :107 — constructor names and order preserved | `.abas:90-111` |
| redeemer decode failure "Failed to parse AuctionRedeemer" :96-100 | `CASE ELSE` → `REJECT "unsupported redeemer"` | `.abas:107-110`; header :75-77; LIMITATIONS bullet 15 — accurate; unreachable for the source's two constructors, as stated |
| datum decode :102-109 (SpendingScript match :105; decode failures :108-109) | `DIM AuctionState AS AuctionDatum = Ctx.Datum` :88 — LD-A3: nothing/malformed/unresolved rejects at the DIM before policy | `.abas:85-88`; header :71-73 — accurate. Decode order (source: redeemer :97 then datum :103; artifact: datum DIM then redeemer SELECT) is acceptance-neutral: both are fail-fast preconditions and the source's `List.and conditions` (:94, :111-131) evaluates only after both decode — verified, not policy-bearing |
| NewBid arm :113-123 → `sufficientBid` :132-135 (strict `>` over standing bid :134; `>= apMinBid` first bid :135) | inexpressible (new bid amount is redeemer payload; bare constructor selection is the only sanctioned redeemer access, ABA-20); `CASE NewBid` fails closed | `.abas:91-97`; header :26-29; LIMITATIONS bullets 1-2 — accurate |
| `validBidTime` :136-137 (`to endTime `contains` range` — the range's **upper** bound ≤ endTime) | inexpressible: locked surface exposes only the lower-bound projection `Ctx.ValidityStart` (LD-A3; ABA-20 full-interval row) | header :30-33; LIMITATIONS bullet 4 — accurate (LD-A3: "Code that handles unbounded ranges uses the separately exposed full validity interval" — no locked spelling) |
| `refundsPreviousHighestBid` :138-149 (output scan, pkh+exact-lovelace match, trace :149) | inexpressible (no loop ABA-13; no output/value access ABA-08/ABA-20) | header :33-37; LIMITATIONS bullet 5 — accurate |
| `correctOutput` :156-184 (`getContinuingOutputs` :157; exactly-one; inline-datum decode + `bid == bid'` :159-172; lovelace == amount and token qty == 1 :176-178; length-error :180-184) | inexpressible | header :34-37; LIMITATIONS bullet 6 — accurate |
| Payout arm :124-131 → `validPayoutTime` :185-186 (`from endTime `contains` range`) | **kept**: `REQUIRE Ctx.ValidityStart >= AuctionState.EndTime` | `.abas:98-102`; header :39-43; reduction below |
| `sellerGetsHighestBid` :188-199 (Nothing → True :190; output to seller, exact lovelace :192-199) | inexpressible; arm then fails closed | header :44-50; LIMITATIONS bullet 7 — accurate |
| `highestBidderGetsAsset` :201-214 (Nothing → seller fallback :203-206; output to winner with token qty == 1 :207-214) | inexpressible; ditto | header :45-50; LIMITATIONS bullet 8 — accurate (the fallback needs the unrepresentable `Maybe` state, as recorded) |
| untyped wrapper :216-226, script application :228-233, `PlutusTx.asData` demo block `Bid'`/`AuctionRedeemer'` :235-256 | scaffolding/demo, no policy content; untranslated | LIMITATIONS bullet 16 — accurate (no validator code references `:235-256`; my full read) |

**Kept-fence reduction (the one non-trivial semantic claim), independently re-derived** (the lane's
uncertainty 1 explicitly invited reviewer re-derivation): source `from endTime `contains` r`
(:185-186). In `PlutusLedgerApi.V1.Interval`, `from t` is closed-below `[t, +∞)`; `contains outer
inner` requires `lowerBound outer <= lowerBound inner`, whose equal-value case is closed ≤ anything
— so containment holds iff the range's raw lower-bound value `v >= endTime`, for both closures.
LD-A3 fixes `Ctx.ValidityStart`: closed `v → v`, open `v → v+1 ms`, infinite/malformed → reject.
Closed arm: `F >= endTime` ⟺ `v >= endTime` — **exact**. Open arm: `F = v+1 >= endTime` ⟺
`v >= endTime-1` — one tick wider than the source's raw-bound arithmetic at the single corner
`v = endTime-1` open (artifact matches the point-set reading there; Plutus' LowerBound order is
conservative). **Disposition: moot** — the Payout arm ends in unconditional `REJECT`
(`.abas:106`), so the fence gates entry into a reject-only arm and the corner changes no acceptance;
the open-bound class is also the one real ledgers do not emit (ABA-21's own scoping). The header's
parenthetical "both reduce to the source's raw-bound reading" (:42-43) is imprecise for the open arm
only; every load-bearing claim (net relation, expressibility, the `>=` family choice per ABA-21's
inclusive pin, CU-112 precedent) is exact. No correction demanded — recorded as reviewer precision
note P-1. `REQUIRE … >= …` is the right spelling: the alternative `>` would diverge on the closed
class (the one ledgers emit), wrongly tightening the fence at `v == endTime`.

**Branch order and labels:** source conditions order NewBid (:113) then Payout (:124); artifact
order NewBid, Payout, ELSE (`.abas:91,98,107`) — preserved; no rename needed (neither constructor
collides with case-insensitive structural keywords, unlike CU-005/CU-006's `End`→`Settle`).

**Net acceptance relation:** every artifact path terminates in `REJECT` or a failed `REQUIRE`
(`.abas:97,102,106,110`), so the artifact accepts no spends; the source accepts well-formed bids
before the end time and payouts at/after it (:111-131). Header :52-55 and LIMITATIONS bullet 1 state
exactly this ("strictly stronger on every (datum, redeemer, transaction) triple") — accurate against
the bytes; ABA-22's mandatory net-relation sentence is present in both places. The fail-closed
posture rationale (a post-deadline spend could pocket the escrowed bid and asset unchallenged,
header :44-50) is sound: with the seller-payment and asset legs unenforceable, the kept fence alone
bounds no payout.

**No silent simplification found.** Every dropped policy-bearing check, literal, and branch is in
LIMITATIONS with a correct capability ground; the two intentional schema decisions (Maybe-flattening,
bAddr drop) are doubly disclosed (header + LIMITATIONS) and justified against the source itself.

## 2. Surface legality (blocking) — PASS, zero findings

Complete operational inventory of the artifact body (`.abas:79-113`), each form with its sanction:

| `.abas` line(s) | Form | Sanction |
|---|---|---|
| :1-77 | apostrophe comment block (provenance keys :1-12 + grounding essay :14-77) | LD-A3 ("AdaBasic comments start with apostrophe or REM"); ABA-02; the long-essay layout matches accepted CU-005/CU-006/CU-017 bytes |
| :79 | `CONTRACT FamilyPlinthAuction` / :113 `END CONTRACT` | locked fixture :1,15 (sha `964b9604…`, re-verified by me = style-guide pin); ABA-01/ABA-17 (`Family<Unit><Phrase>` PascalCase) |
| :80 | `TARGET PlutusV3` | fixture :2; LD-A3 checked-meaning table — the form the pre-lock route rejects (§6) |
| :81 | `USES AuctionDatumV1` | fixture :3 pattern (one module per line, LD-A3); campaign datum-module stand-in disclosed in place (:63-69) and in LIMITATIONS bullet 14 — the CU-005 accepted convention; no schema products resolve at base `2c2700dcc` (see O-3) |
| :83-84 | `VALIDATOR Auction` + `SPENDING CONTEXT Ctx` | fixture :5-6; LD-A3; CU-005 uses the identical validator name |
| :88 | `DIM AuctionState AS AuctionDatum = Ctx.Datum` | fixture :7 (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); ABA-07; module/type split mirrors the fixture (AuctionDatumV1 → AuctionDatum as VestingDatumV1 → VestingDatum) |
| :90 | `SELECT CASE REDEEMER` | Phase 8 authority LD-A4 supplemental form (my extraction of the HTML: `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`) |
| :91,98 | bare constructor labels `NewBid` / `Payout` | LD-A4's bare `Claim`/`Refund` label shape; source constructor names (:78) preserved |
| :97,106,110 | `REJECT "<message>"` | ABA-06; LD-A4; CU-017 accepted ladder (`.abas:48,57,63,65` per ABA-22's DO) |
| :102 | `REQUIRE Ctx.ValidityStart >= AuctionState.EndTime` | fixture :11 verbatim shape (`REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline`); ABA-09 field access via the decoded local; ABA-21 inclusive-contains `>=` family (opshin pin CU-112 r1-accepted; §1 reduction) |
| :102→:106 | `REQUIRE` then unconditional `REJECT` in one arm | CU-006 accepted precedent (`.abas:107`→`:114`, `REQUIRE … > AuctionState.AuctionEndTime` then `REJECT "auction end cannot be verified"`; current bytes sha `95bd2258…` = its coverage row, my hash) |
| :107-110 | `CASE ELSE` + `REJECT "unsupported redeemer"` | LD-A4 verbatim, including the message string |
| :111-113 | `END SELECT` / `END VALIDATOR` / `END CONTRACT` | fixture :14-15; LD-A4 |

No invented syntax, no pre-lock/locked mixing (ABA-19), no sibling-language leakage: no `*>`
comments, no `WITH`/`MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no `FOR EACH`/`SUM`, no `TYPE`
declarations, no value/crypto predicates, no numeric REJECT codes, no `_` continuation — I swept the
file for each of these pre-lock forms specifically. Every path terminates explicitly (ABA-05;
LD-A4 "the compiler never manufactures a branch" — none is needed). Datum field access goes through
the decoded local (ABA-09), names PascalCase (ABA-17), 4-space indent per level with keywords
uppercase (ABA-18; the 8/12-space nesting under `CASE` matches accepted CU-005/CU-017 bytes).

Route behavior is evidence, not a defect (rubric §5): the route's rejection targets `TARGET
PlutusV3` at :80 — the fixture's normative spelling — see §6.

## 3. Idiomaticity (quality) — PASS, zero findings

Reads as the accepted campaign register, not merely as legal surface:

- **ABA-10** — one `REQUIRE` per condition, with rationale comments (`.abas:99-102`); no folded
  conditionals.
- **ABA-12** — `SELECT CASE` totality explicit with `CASE ELSE`; per-case comments carry the source
  grounding with line citations.
- **ABA-17/ABA-18** — `CONTRACT FamilyPlinthAuction`, validator `Auction`, context `Ctx`, typed
  local `AuctionState`, datum field `EndTime` PascalCase, keywords uppercase, apostrophe comments,
  one statement per line, four-space indent.
- **ABA-02** — provenance key block (:1-12) immediately before the grounding essay and `CONTRACT`;
  lowercase key spellings are the established accepted convention (pilot/W1/W2 artifacts CU-005,
  CU-006, CU-017, CU-164 identical; ABA-02: keys are "campaign metadata convention … not language
  syntax"). Not findings.
- **ABA-21** — the fence uses the pinned inclusive `>=` family for the Plinth `from … contains`
  helper, with the mapping grounded in the artifact's records (header :40-43 cites ABA-21 + LD-A3);
  my independent re-derivation in §1 confirms the closed class exactly (P-1 records the moot
  open-arm corner).
- **ABA-22** — rung (b) applied uniformly, one message per inexpressible leg, the mandatory
  net-relation sentence in both header and LIMITATIONS, and the kept fence before the Payout
  `REJECT` follows the accepted CU-006 shape; the reject-all outcome is the ABA-22-sanctioned
  posture when the expressible leg bounds no state transition (CU-017 DO: one `REJECT` ladder per
  inexpressible leg).
- **ABA-24(3)** — parameter relocation disclosed as an instance/trust-model change in both the
  header (:57-61) and LIMITATIONS (bullet 13); non-relocation of the four dead parameters reasoned
  (consumed only by inexpressible legs; no sanctioned literal spelling exists — FAM-2 open
  decision, verified against the authority HTML: "The exact AdaBasic and Karda constant-literal
  spellings remain open decisions outside the locked FC01 fixtures").

## 4. Honesty (blocking) — PASS, zero findings

Every testable companion claim audited against reality (controller-assembled docs credited as proof
of nothing):

| Claim (location) | My verification |
|---|---|
| Artifact sha `e890d8dc…` (ask pin; coverage row) | my `shasum -a 256` — match |
| Source sha `c5a113cb…` (header :6; SOURCE.md:9; units.jsonl `source_sha256`) | my `shasum -a 256` of the corpus checkout — match |
| License Apache-2.0 (header :7; SOURCE.md:10; corpus row CC-0123) | pinned checkout `LICENSE.md` reads "Apache License / Version 2.0, January 2004" (my read; sha `43070e2d…`); catalogue jsonl :123 license field matches |
| Corpus row CC-0123 = "Plinth template auction", category Auction, purpose Spending | `catalogue/tables/contract_catalogue.jsonl:123` + `units.jsonl` row (my greps) — ID, title, use case, script purpose all match |
| Pin `af68a89b…`, path `template/src/AuctionValidator.hs` (header :4-5) | `units.jsonl` `source.commit`/`source.path` match; the checkout path itself encodes the pin |
| All source line citations (header :15-24, :27-37, :40-46, :75-77; LIMITATIONS bullets 2-8, 10-11, 15-16) | every one re-checked against my full read: params :20-33, end-time comment :31-33, Bid :40-47, Eq :54-60, datum :62-65, redeemer :74-82, validator :89-93, redeemer decode :96-100, datum decode :104-109, sufficientBid :132-135, validBidTime :136-137, refunds :138-149, correctOutput :156-184, validPayoutTime :185-186, sellerGets :188-199, asset :201-214, asData demo :235-256 — all accurate |
| "bare constructor selection is the only sanctioned redeemer access (ABA-20)" (header :28-29) | ABA-20 table row 2: "Selection sanctioned (LD-A4); type declaration/other access unattested" — accurate |
| "no upper-bound spelling on the locked surface (ABA-20 full-interval row)" (LIMITATIONS bullet 4) | ABA-20 row: "Full validity interval access — LD-A3 names it but fixes no spelling — Gap until spelled"; LD-A3 text confirms — accurate |
| "CU-006 settle posture" (header :50; LIMITATIONS bullet 9) | CU-006 `.abas:107-114` REQUIRE-then-REJECT verified on current bytes (sha matches its ledger row) |
| "fixture VestingDatumV1 pattern … no schema product resolves at this base" (LIMITATIONS bullet 14) | fixture :3/:7 use an equally unresolved module/type pair; accurate |
| "no sanctioned key-hash or token-identifier literal spelling (FAM-2 open decision)" (LIMITATIONS bullet 12) | FAM-2 authority text verified verbatim (§3 above) — accurate |
| "Ctx.ValidityStart rejects infinite/malformed lower bounds (LD-A3)" (LIMITATIONS bullet 17) | LD-A3: "Infinite and malformed lower bounds reject when the property is evaluated" — accurate; the "same non-acceptance outcome, different mechanism; moot under the fail-closed payout" framing is correct |
| Net acceptance "accepts no spends … strictly stronger" (header :52-55; LIMITATIONS bullet 1) | artifact bytes: no `ACCEPT` anywhere; all four terminal statements are `REJECT` or the fence — accurate |
| Lane uncertainties 1-5 (LIMITATIONS final paragraph) | each re-derived this session: (1) from/to/contains reading — my §1 reduction confirms `>=`, with the moot open-arm corner recorded as P-1; (2) bare CASE labels per LD-A4 — confirmed verbatim in the authority HTML; (3) `AuctionDatumV1` reuses CU-005's module name with a different shape — confirmed by grep (`USES AuctionDatumV1` occurs in exactly CU-005 and this artifact; W2 auction siblings CU-135/CU-149 use `AuctionStateV1`/`SealedBidAuctionStateV1`); shapes differ as stated (CU-005's schema carries `Expiration`/`Seller`, `.abas:43,50`); (4) field typings exist only in the future schema — same as the fixture's own stand-in; (5) parse gate not run by the lane — consistent with VERIFICATION.md recording the controller-run W2 gate, which I reproduced (§6) |
| "Provenance verified by lane: yes" (SOURCE.md:21) | consistent with the exact header sha/path/pin, all of which I re-verified independently |
| Header `purpose: spending` | catalogue row purpose Spending; the pinned file declares exactly one spending validator (`auctionTypedValidator` :89-93) and no minting policy — accurate (see O-2 for the repo-level sibling) |

No overstated fidelity (the artifact claims strictly *stronger*, and is), no missing limitations
(LIMITATIONS enumerates every dropped leg I could identify in the source — I found none unrecorded),
no fake verification data (the parse record reproduces byte-for-byte, §6).

## 5. License/provenance (blocking) — PASS, with four non-blocking observations

Header inventory (`.abas:1-12`) against the ask and reality: `unit-id` ✓, `corpus-row` CC-0123 ✓
(catalogue), `source-repo` ✓, `source-commit` `af68a89b…` ✓ (units.jsonl + checkout path),
`source-path` ✓, `source-sha256` ✓ (my hash), `license` Apache-2.0 ✓ (pinned LICENSE.md),
`purpose: spending` ✓ (catalogue + source), `base-commit` `2c2700dcc…` ✓ (ask + coverage row),
`date` ✓ (see O-1), `lane` ✓ (see S-1), `reviewer: queued` ✓ (correct for a first review round per
the ask's reviewer-field law and ABA-24(1): "written `queued` by lanes and filled ONLY by the
controller"). Header precedes `CONTRACT` as an apostrophe block (ABA-02). A1 complete; A8 clean
(Apache-2.0, no GPL/AGPL decision needed).

**S-1 (systemic, controller-level — NOT a cell correction):** header `:11` reads
`lane: w2-cu-0123-adabasic`; the `coverage.jsonl` row for this exact artifact (sha-pinned to the
bytes I reviewed) records `"lane": "w2-cu-123-adabasic"` — a zero-padding-only difference in the
unit number; wave prefix, `cu` namespace, and language suffix all match ABA-24(2). The wave is
internally uniform (sibling headers I read: CU-135 `w2-cu-0135-adabasic`, CU-149 `w2-cu-0149-…`;
W1 accepted bytes identical: CU-164 header `w1-cu-0164-adabasic` — ACCEPT W1 round 1 per its
coverage row — vs ledger `w1-cu-164-adabasic`), so no per-cell edit could converge without
desynchronizing the wave. The w1-r2 CU-040 dossier ruled the analogous conflict a carried,
controller-level matter (S-1: "the wave is internally inconsistent and no cell can fix it alone";
disposition: wave-wide controller reconciliation), and the w2-r1 CU-006 dossier carried the
identical padding drift as S-1 on an ACCEPT. Same disposition here.

**O-1 (systemic, controller-level):** header `:10` `date: 2026-09-24` vs SOURCE.md:12 "Translation
date: 2026-09-26", VERIFICATION.md:3 "date: 2026-09-26 (W2 authoring gate)", and the coverage row's
`"date": "2026-09-26"`. 2026-09-24 is the wave's ask-pinned label (the karda sibling's LIMITATIONS
states the date token was "taken verbatim from the ask"); the artifact was committed in the W2
authoring batch `908fdbacc` (2026-09-26). Identical drift was carried as non-blocking in W1 (w1-r2
CU-040 REVIEW.md O-2: "a wave-wide convention question for the controller; not a cell defect"; the
accepted CU-164 bytes carry header 2026-09-22 vs SOURCE.md 2026-09-23) and in w2-r1 CU-006 (O-1).
Same disposition.

**O-2 (scope, recorded at selection level — NOT a cell defect):** the pinned repo carries a second
script, `template/src/AuctionMintingPolicy.hs` (seller-pkh signature + exactly-one own-token minted;
my read of its head). The unit's source of record is `AuctionValidator.hs` alone (ask;
units.jsonl `source.path`; W2-selection.md:80 "multi-script split names AuctionValidator.hs as
main"; units.jsonl notes record the split and the blueprint generators). The artifact header's
`purpose: spending` matches the pinned file exactly, and every policy element of the pinned file is
translated or recorded — so fidelity over the source of record is complete. The artifact's
provenance comments do not mention the sibling minting file (the karda sibling notes the file has
"no minting policy"); since the exclusion is a controller-recorded unit-scoping decision rather
than a translation limitation, and the whole-unit record carries it, no cell correction is demanded.
Recorded so the wave reviewer can see the consideration was made.

**O-3 (disclosed stand-in collision — controller reconciliation):** `USES AuctionDatumV1` reuses
CU-005's accepted stand-in module name for a different datum shape (CU-005 aiken fields incl.
`Expiration`/`Seller`; this unit's plinth Maybe-flattened shape `HighestBidder`/`HighestBidAmount`/
`EndTime`). Disclosed by the lane (LIMITATIONS bullet 14 + uncertainty 3) and verified by my sweep
(only CU-005 and CU-123 use the name among campaign artifacts). No schema products resolve at base
`2c2700dcc`, so neither module resolves regardless; shapes are recorded per unit; reconciliation is
controller-owned when schema products land. Not a legality defect (the `USES` form itself is
fixture-sanctioned).

## 6. Parse evidence (blocking) — PASS; **a6_confirmed = true**

VERIFICATION.md adabasic section (lines 9-14) records: command `dune exec adabasic -- parse
<artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…CU-123-plinth-template-auction.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name`,
date 2026-09-26, base pin `2c2700dcc…`. A5 data complete.

My reproduction (the ask's prescribed command, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Byte-identical to VERIFICATION.md's recorded diagnostic; artifact line 80 is indeed `TARGET
PlutusV3` (the locked-fixture normative spelling, fixture :2). A6 determination per rubric §5:
(a) every locked-surface form the artifact uses is authority-sanctioned — the full 13-form
inventory in §2; the rejected construct is the fixture's own `TARGET PlutusV3`, rejected only
because the pre-lock route still wants the retired dotted spelling (ABA-03's DON'T, FC00
`port.abas:2` `TARGET Cardano.PlutusV3`) — and (b) the parse failure is reproduced by me and logged
in VERIFICATION.md. **a6_confirmed = true**; the artifact qualifies as `accepted-pending-route`.
No weakening of the artifact to satisfy the pre-lock route is demanded or permitted.

## 7. Checks run this session (exact commands)

1. `shasum -a 256 <artifact>` → `e890d8dc2b545e652b8adda19a1100c4759531d4d09956f79e77b331473b1b05` (matches ask pin + coverage row).
2. `shasum -a 256 <corpus AuctionValidator.hs>` → `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` (matches ask/header/SOURCE.md/units.jsonl).
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1; diagnostic `…:80:1: [ABAS-E2101] TARGET requires a dotted target name` (byte-identical to VERIFICATION.md).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style guide's normative pin).
5. Read in full: artifact (113 lines); corpus source (257 lines); REVIEW-RUBRIC.md; sections/adabasic.md; locked fixture; FC00/FC05 `port.abas` (pre-lock contrast); CU-005/CU-006/CU-017 `.abas` (precedents); SOURCE.md/LIMITATIONS.md/VERIFICATION.md (audited, not credited); w2-r1 CU-006-adabasic dossier (format + S-1/O-1 precedent).
6. `sed -n '162,200p'` + `sed -n '713,800p'` on PHASE8-DESIGN-ACTIONS.html — FAM-1/FAM-2/LD-A3/LD-A4 read at source; LD-A4 supplemental `SELECT CASE REDEEMER … CASE ELSE … END SELECT` and quoted-message `REJECT` forms confirmed verbatim; FAM-2 "exact AdaBasic … constant-literal spellings remain open decisions" confirmed verbatim.
7. `head -5` + `grep -c Apache` on the pinned checkout `LICENSE.md` → Apache License 2.0 header, 4 Apache mentions.
8. `grep CC-0123 catalogue/tables/contract_catalogue.{csv,jsonl}` → row matches (title, Auction, Spending, Apache-2.0 via units.jsonl); `grep CU-123 units.jsonl` → source commit/path/sha256 match; notes record the multi-script split (O-2).
9. `coverage.jsonl` (READ ONLY): this cell's row records `lane: w2-cu-123-adabasic`, `date: 2026-09-26`, artifact sha = the bytes under review, `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `review: queued (W2 round 1)`; all-W2 adabasic lane rows uniform unpadded.
10. Header-convention sweeps (grep): W2 sibling `.abas` headers (CU-135 `w2-cu-0135`, CU-149 `w2-cu-0149`, uniform `date: 2026-09-24`); W1 accepted CU-164 header `w1-cu-0164-adabasic` + `date: 2026-09-22` vs its ledger row `w1-cu-164-adabasic` / ACCEPT W1 round 1 (the S-1/O-1 carried-precedent evidence).
11. `grep -rn "USES AuctionDatumV1"` across campaign artifacts → exactly CU-005 and CU-123 (O-3); W2 auction siblings CU-135/CU-149 use distinct module names (my grep of their `USES`/`DIM` lines).
12. `git rev-parse HEAD` → `908fdbacc…`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (read-only).
13. w1-r2 CU-040-adabasic dossier read (the direct precedent for the S-1/O-1 dispositions: "no cell can fix it alone" / "not a cell defect").
14. Corpus repo directory listing (`ls` of the pinned `template/src/`) + head of `AuctionMintingPolicy.hs` — sibling minting script confirmed and scoped to selection-level records (O-2). Corpus code never executed.

## 8. What I did NOT check

- No `dune build` / `make` run (forbidden by the ask); the parse gate used the pre-existing
  `_build/install/default/bin/adabasic` binary only (a symlink into `_build/default/src/adabasic/`,
  present since 2026-09-13 per `ls -la`). If that binary were stale relative to base `2c2700dcc`,
  the gate evidence would need a controller re-run — I recorded what I ran; the binary produced the
  diagnostic VERIFICATION.md records, consistent with the pre-lock route behavior the style guide
  describes (sections/adabasic.md:29-33).
- Corpus code was never executed (read/hash only). The vendored `PlutusLedgerApi.V1.Interval`
  implementation is not in the corpus checkout (the lane's uncertainty 1 said the same), so the
  `contains`/`from` semantics in §1 are my re-derivation from the standard Plutus interval
  definitions (LowerBound ordering: equal values, closed ≤ open), corroborated by ABA-21's pinned
  inclusive-contains mapping and the source's own comments (:32, :125); the one corner where my
  derivation diverges from the header's parenthetical is recorded as P-1 and is moot.
- The corpus catalogue xlsx workbook was not opened; the `.jsonl`/`.csv` table rows were used.
- Sibling-language artifacts (`cabol`/`cardalog`/`karda`/`pascard`) and their LIMITATIONS/VERIFICATION
  sections are other reviewers' cells; I read the karda sibling's header scope line and the
  lane-uncertainty cross-references only as claims, and audited none of them.
- L-5 authorship-process provenance (which lane instance authored the bytes) is not recorded in the
  repo beyond the header token; not verifiable by me.
- The W2-selection document was read only at the CU-123 rows (:80, :96, :111, :207), not audited in
  full; SOURCE.md's reference to it was treated as a pointer, not evidence.
- FC00-FC07 were used for pre-lock contrast only (FC00/FC05 read); per the style guide they are not
  locked-surface syntax sources, and no artifact form relied on them.

## 9. Reviewer identity

model **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (workspace instructions: "Dispatch
through the dynamic-workflow `subagent_model` (`moonshot-kimi/k3`)"); dossier date token 2026-09-22
per the ask; executed 2026-09-26; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W2 review round 1 (campaign plan T-21). Not the author of the artifact; no translator self-report
seen or sought.
