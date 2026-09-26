# REVIEW — CU-149-plutus-apps-use-case-sealed-bid-auction × pascard

**VERDICT: ACCEPT** (W2 review round 1 of ≤2; zero blocking findings in all six
rubric classes; the artifact may be recorded **accepted** — clean parse, so
coverage is plain `accepted`, not `accepted-pending-route`).
**a6_confirmed: true** — limb (a): every form the artifact uses is
authority-sanctioned (§2 form-by-form table, each cited to a register precedent
and PAS rule); limb (b) vacuous: there is no parse failure to reproduce or log —
the gate exits 0 both in the controller's recorded run (VERIFICATION.md:39-42)
and in my independent reproduction (§6). Convention follows the dominant w1/w2
sibling rulings for clean-parse sanctioned artifacts (w2-r1
CU-135-plutus-apps-use-case-auction-pascard; w2-r1 CU-006/CU-011/CU-023/CU-024/
CU-033/CU-047/CU-094/CU-097/CU-105 as surveyed there). The
accepted-pending-route caveat (rubric §5) is not invoked because the route
accepts.
**parse_clean_confirmed: true** — reproduced in this session: EXIT=0, first
diagnostic line `name: PlutusAppsUseCaseSealedBidAuction` (exact match to the
ask's named expectation and to VERIFICATION.md).

## 0. Reviewer identity (independent — not the author lane)

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review provider per the user's 2026-09-24 third review-provider
  substitution (CLAUDE.md). Reviewer identity date per the ask: 2026-09-22;
  executed 2026-09-26. W2 review round 1 (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  ancestor of HEAD (`git merge-base --is-ancestor 2c2700dcc… HEAD` →
  ANCESTOR_OK; HEAD `908fdbacc72c54f25a4438a6d71754546eabaf98`).
- Parse-gate binary ↔ baseline pin: `git diff --stat 2c2700dcc…HEAD --
  src/pascard` is **empty** (0 lines); `src/pascard` last changed in
  `2a52e488c` (2026-09-13 23:49:28 +0900); the gate binary
  `_build/default/src/pascard/pascard_main.exe` (target of the
  `_build/install/default/bin/pascard` symlink) is dated Sep 14 08:44 —
  post-dates the last source change, so the gate binary matches the pinned
  source (inferred from mtimes + empty diff; `dune build`/`make` forbidden by
  the ask and none was run).
- Bias control honored: translator self-report not in repo, not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited as
  claims; none credited as proof. Disclosure: I formed my full class-by-class
  analysis (fidelity trace, form-sanction audit, parse reproduction, honesty
  audit) from the artifact, the pinned source, and the authorities first; I
  then read the w2-r1 sibling dossier
  `CU-135-plutus-apps-use-case-auction-pascard/REVIEW.md` (same repo, same
  framework family, same language, accepted) to align cross-reviewer dossier
  conventions (a6_confirmed phrasing for clean-parse artifacts, the PAS-14
  snake_case adjudication, and the `ValuePaidToAtLeast(·,0)` observation). The
  CU-005 and CU-135 *artifacts* were read as style/posture precedents — both
  are cited by the lane's own header/LIMITATIONS and by PAS-16..PAS-19 as
  accepted-wave ground.
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.pascard`
  sha256 `e46a7bf0cf8d898951b0a3f77f440abbc2a44195afdde37826f9e686d4b0ab12` —
  **verified** (`shasum -a 256`, matches the ask).
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs`
  sha256 `db7c36638b779eafee5f79f582670ba1c2dbb327fa9c973344f2efa055b71319` —
  **verified** (`shasum -a 256`, matches the ask's expected value), read IN
  FULL (310 lines).
- License: Apache-2.0 — verified in the pinned checkout
  (`…/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` head: "Apache License /
  Version 2.0, January 2004").

## 1. Fidelity (blocking) — CLEAN

Source policy core is `auctionTransition` (SealedBidAuction.hs:175-240; five
explicit arms plus the `:240` catch-all `_ -> Nothing`) plus the state-machine
wrapper (`mkStateMachine Nothing` :245 — no thread token, `isFinal` :247-248,
`mkValidator` :250-252). Element-by-element trace (source line → artifact
disposition; every citation re-checked against the pinned source in this
session):

| Source element | Artifact disposition | Evidence |
|---|---|---|
| :117-121 `AuctionState` sum (`Ongoing [SealedBid]` / `AwaitingPayout RevealedBid [SealedBid]` / `Finished`) | Flattened to one record datum; state discrimination unrepresentable; recorded | artifact :82-88; LIMITATIONS.md:77 (PAS-15(3)); header :22-27 — "the Finished arm produces no continuing output, so the flattening is unobservable there" is accurate against :205-208/:232-235 (`stateData = Finished`, `stateValue = mempty`) and :247-248 (`isFinal Finished`) |
| :93-97 `SealedBid` (hash+bidder) and the `[SealedBid]` state list | NOT expressed; recorded gap | LIMITATIONS.md:78 (PAS-15(9) — no list field types; verified: field types in both registers are `PaymentKeyHash`/`Integer` only, PAS-04/PAS-15(10)) |
| :142-154 `packInteger`/`hashInteger` (sha2_256 over sign-byte little-endian packing), :160-162 `sealBid` | NOT expressed; recorded gap | LIMITATIONS.md:79 (PAS-04/PAS-13); header :18-21 — citation :142-154 verified exact (packInteger :142-150, hashInteger :152-154) |
| :179 PlaceBid per-bidder uniqueness (`notElem` over bidder list) | NOT expressed; recorded gap, fail-open direction stated | LIMITATIONS.md:81 (PAS-15(6)) |
| :180-181 PlaceBid bid window `lessThan $ apEndTime - 1` | NOT expressed; recorded gap | LIMITATIONS.md:82 (PAS-10 no upper-bound predicate — verified by grep: registers evidence only `StartsAtOrAfter`/`StartsAfter`, §8 check 7; PAS-15(11) `+/-1` arithmetic unevidenced — verified: only comparison in registers is `>=` at FC03 port.pascard:6, §8 check 8). `lessThan` semantics confirmed `[-∞,a)` exclusive upper at ValidityInterval.hs:78-82 in the pinned checkout |
| :182-187 PlaceBid state-list prepend + unchanged-value relock | NOT expressed; subsumed by the recorded relock gap | LIMITATIONS.md:91; header :66-69 |
| PlaceBid branch residual | Bare `accept` — documented fail-open, CU-005 Bid posture | artifact :92-94; LIMITATIONS.md:80 (PAS-19(c)); CU-005 `.pascard:48-50` is the r1-ACCEPT precedent for a source leg whose every condition lives in the inexpressible continuing-output/upper-fence/value space |
| :191 reveal seal membership (`sealBid bid `elem` bids`) | NOT expressed; recorded gap | LIMITATIONS.md:83 (PAS-13 — the revealed integer has no redeemer payload binding; verified against PAS-13: redeemer operands flow only through `Sha256`/`Message` method predicates, FC06:18/FC02:5) |
| :192 reveal window `Interval.interval apEndTime apPayoutTime` | Lower half expressed with correct strictness; upper half dropped, recorded | artifact :96 `require Context.Validity.StartsAtOrAfter(Datum.end_time);`; `interval a b` = `[a,b)` inclusive lower (ValidityInterval.hs:67-70, pinned checkout) ⇒ `StartsAtOrAfter` strictness-preserving per PAS-10/PAS-16; LIMITATIONS.md:85 records the flatten consequence (over-requires the re-reveal arm — fail-closed there) |
| :196-198 first-reveal continuation (`AwaitingPayout bid (filter …)`, value relock `oldStateValue <> valueOfBid bid`) | NOT expressed; recorded gap | LIMITATIONS.md:87,91 (PAS-15(12) Value ops; continuing-output datum/value inexpressible) |
| :203-204 Payout-from-Ongoing: `from apPayoutTime` + `mustPayToAddress apOwner apAsset` | Fence expressed with correct strictness; asset leg dropped, recorded fail-open | artifact :101 `StartsAtOrAfter(Datum.payout_time)`; `from a` = `[a,+∞]` inclusive lower (ValidityInterval.hs:72-76) ⇒ strictness-preserving; asset leg: LIMITATIONS.md:89 (PAS-15(12)); header :60-62 |
| :214-216 re-reveal gate (`revealedBid bid > revealedBid highestBid` && seal membership) | NOT expressed; recorded gap | LIMITATIONS.md:84 (strict `>` unevidenced PAS-15(11) + PAS-13 payload gap) — both prongs verified by grep (§8 checks 7-8) |
| :217-218 re-reveal fence `lessThan $ 1 + apPayoutTime` (upper-bounded only, **no lower bound**) | NOT expressed; recorded; the flattened `StartsAtOrAfter(end_time)` over-requires this arm → fail-closed there, and the net-relation sentence carves out exactly this exception | LIMITATIONS.md:85,88,96; header :45-47,:74-77 — verified: :217 is `lessThan $ 1 + apPayoutTime`, no lower bound anywhere in the :214-225 arm |
| :219 re-reveal payback `mustPayToAddress (revealedBidBidder highestBid) (valueOfBid highestBid)` | Expressed, weakened exact→at-least, on old-state datum fields; vacuous on first reveal under the 0/owner sentinel; recorded | artifact :97 `require Context.Tx.ValuePaidToAtLeast(Datum.highest_bidder, Datum.highest_bid);`; LIMITATIONS.md:86 (PAS-15(5) no if/else); CU-135 `.pascard:58` is the same-wave accepted precedent (identical flatten of the same repo's Auction payback); `valueOfBid = Ada.lovelaceValueOf . revealedBid` (:164-166) confirms the source payment is exact-lovelace |
| :222-224 re-reveal continuation (filter + three-way value rebalance :223) | NOT expressed; recorded gap | LIMITATIONS.md:87,91 — citation :223 verified exact |
| :229-231 Payout-from-AwaitingPayout: `from apPayoutTime` + owner paid `valueOfBid highestBid` + winner paid `apAsset` | Fence + owner payment expressed (owner payment weakened exact→AtLeast, vacuous under 0 sentinel on the no-reveal path); winner asset leg dropped, recorded fail-open | artifact :101-102; LIMITATIONS.md:89-90; header :56-62. See observation O-5 on the header's "shared by both source arms" phrasing |
| :240 catch-all `_ -> Nothing` (rejects Finished+input, stale/seal-less reveals, early payouts) | Subsumed by recorded flatten + relock gaps | LIMITATIONS.md:91; header :66-69 |
| :242-252 state-machine wrapper (`SM.mkStateMachine Nothing` :245 — **no thread token**, `isFinal` :247-248, `SM.mkValidator` :250-252) | NOT expressed (continuing-output datum/value relock and state-UTxO authentication inexpressible); recorded; "flat datum ABI is advisory" stated | LIMITATIONS.md:91; header :66-69 — `Nothing` at :245 verified |
| :80-86 `AuctionParams` (apOwner Address, apAsset Value, apEndTime/apPayoutTime POSIXTime) as validator parameters | apOwner/apEndTime/apPayoutTime relocated to datum fields (PAS-21(3), trust-model change disclosed); apAsset dropped with the Value legs it gates; POSIXTime→Integer (PAS-15(10)); Address→PaymentKeyHash (nominal coarsening, CU-012 precedent) — all recorded | artifact :82-88 (`owner`/`end_time`/`payout_time` fields); LIMITATIONS.md:89,92-94; header :29-34 |
| Datum-provisioned initial state (highest_bid = 0, highest_bidder = owner) | Disclosed convention, explicitly **not** source-derived (source :127-128 is `Ongoing []`, no sentinels) | header :32-34; LIMITATIONS.md:98 lane uncertainty — honest disclosure |
| :131-135 redeemer enum order `PlaceBid`/`RevealBid`/`Payout` | Preserved exactly: `type AuctionInput = (PlaceBid, RevealBid, Payout);` (:89) → Constr 0/1/2 | PAS-18 satisfied — declaration order verified at :131-135 (`PlaceBid SealedBid` :132, `RevealBid RevealedBid` :133, `Payout` :134); enum named after the source type `AuctionInput` |
| :53-64 brute-force/salt disclaimer note | Correctly classified as documentation, not policy; not translated | header :72-73; LIMITATIONS.md:95 |
| :66-77 (BidArgs/RevealArgs/schemas), :156-158 `hashSecretInteger`/`escape_sha2_256`, :263-310 (errors, client, endpoints, seller/bidder drivers) | Off-chain Contract-monad machinery; out of scope, no host-language code (A7); recorded | header :71-72; LIMITATIONS.md:95 — the :263-281 error/client boilerplate is the same host-language category, no on-chain policy carried |
| Purpose: state-machine **spending** validator (`SM.mkValidator` :250-252 via `V2.mkTypedValidatorParam` :256-261) | `purpose: spending` (header :9); no purpose swap; no other script purpose exists in the module | A9 satisfied |
| Signature checks: **none** in the source validator (authorization is the state-machine relock itself) | **None** added — no invented `SignedBy` leg | verified by full read of :175-240 (no `mustBeSignedBy`); header :62-64; LIMITATIONS.md (adabasic :20 records the same non-addition) |

No silent simplification found: every policy-bearing literal, branch, operator,
and state transition is either traceable in the artifact or has a LIMITATIONS
entry with source-line citations that I re-verified as accurate
(:117-121/:142-154/:179/:180/:191/:192/:197/:203/:204/:214-217/:219/:223/:229-231/:245
all checked against the pinned source).

## 2. Surface legality (blocking) — CLEAN (A3 judged by sanction, not route acceptance)

Form-by-form sanction audit of the whole artifact body (:80-106):

| Form | Sanction |
|---|---|
| `program PlutusAppsUseCaseSealedBidAuction;` (:80) | PAS-01; PascalCase derived from the unit slug per PAS-14 |
| `params Context` (:81, no semicolon) | PAS-17 shell 1; FC01-claim:2; CU-005 :38, CU-135 :47 (identical shape) |
| `type AuctionDatum record … end;` (:82-88), fields `PaymentKeyHash`/`Integer` only | PAS-04; FC01-claim:3-6; PAS-15(10) respected (no `PosixTime`) |
| `type AuctionInput = (PlaceBid, RevealBid, Payout);` (:89) — three-constructor enum | PAS-04; FC05 vault:13/FC06:14 two-constructor form; three-constructor extension sanctioned by CU-005 :45 (`(Bid, Withdraw, Settle)`, r1 ACCEPT) |
| `case Context.Redeemer of` + bare labels + `begin…end` branches (:91-105) | PAS-06; FC05 vault:15-26. Exhaustive over the declared enum (3/3); no `otherwise`; punctuation exactly: non-final `end;` (:94,:99), final branch `end` (:104), case `end` (:105), program `end.` (:106) |
| `require Context.Validity.StartsAtOrAfter(Datum.end_time);` / `(Datum.payout_time);` (:96,:101) | PAS-10; FC01-claim:9, FC05 vault:18; strictness correct per §1 (`interval`/`from` inclusive lowers) |
| `require Context.Tx.ValuePaidToAtLeast(Datum.highest_bidder, Datum.highest_bid);` / `(Datum.owner, Datum.highest_bid);` (:97,:102) | PAS-12; FC05 vault:19 — recipient and minimum from the datum; AtLeast semantics not silently tightened (weakening direction recorded) |
| `Datum.field` route-register implicit-datum access (:96-97,:101-102) | PAS-05 route register; FC01-claim:8 |
| Final bare `accept` per branch, no semicolon (:93,:98,:103) | PAS-07; FC01-claim:10 |
| `(** … *)` provenance header with A1 fields (:1-78) | PAS-02; FC05/FC06 header convention |
| No era clause, no purpose clause, no `uses`; purpose only in header (:9) | PAS-17 shell 1 exact (clause order program → params → type decls → begin…end.) — the lane's "shell 1 (CU-005/CU-135 sibling shape)" claim (header :16-17) verified against both siblings |
| No `reject`, no `if/then/else`, no loops, no `and`/`or` compounds, no infix arithmetic, no invented modules, no foreign forms | PAS-07/PAS-15; verified by reading the full artifact |

No cross-language leakage, no pseudo-imports, no embedded UPLC (A7 clean).

## 3. Idiomaticity (quality) — CLEAN, one observation

- Reads exactly like the accepted same-wave sibling CU-135 extended with a
  third branch: datum record + action enum in source order + exhaustive case +
  require-guard sequences + bare accepts; header records posture, per-leg
  provenance, and the net acceptance relation per PAS-19. Naming follows
  PAS-14 (PascalCase program/type/constructors, lowercase fields, lowercase
  keywords).
- **O-1 (non-blocking):** datum field names are snake_case multiword
  (`end_time`, `payout_time`, `highest_bid`, `highest_bidder`, :84-87). PAS-14's
  DO list shows single-word lowercase fields; its DON'T lists snake_case
  identifiers (exemplified by a program name). The accepted-wave precedent
  governs: CU-005 (r1 ACCEPT, style-guide-cited ground for PAS-16/PAS-18)
  carries `highest_bid`/`highest_bidder`; CU-135 (w2-r1 ACCEPT, same repo)
  carries `end_time`/`highest_bid`/`highest_bidder`; the w2-r1
  CU-123-pascard sibling review (as cited in the w2-r1 CU-135 dossier, line
  202) adjudicated PAS-14's snake_case DON'T as targeting program/type names.
  Adjudicated identically here: consistent with accepted-wave precedent — not
  a finding; record-only.

## 4. Honesty (blocking) — CLEAN

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md:

- SOURCE.md provenance fields (:3-12): row CC-0149, repo, pinned commit
  `dbafa0ff…`, path, source sha256 `db7c3663…`, license Apache-2.0, base
  commit `2c2700dcc…` — all verified independently (§0). pascard section
  (:41-45): artifact path correct, "Purpose (source): spending" correct,
  "Provenance verified by lane: yes" consistent with my own verification.
- LIMITATIONS.md pascard section (:77-96): every entry audited in the §1
  trace; all 20+ source-line citations re-checked against the pinned source
  and found accurate; all PAS rule citations match the style-guide text
  (PAS-10 no-upper-bound — grep-verified; PAS-15(11) no strict `>` — grep-
  verified; PAS-13 redeemer-payload restriction — matches the guide;
  PAS-15(3)/(5)/(6)/(9)/(10)/(12), PAS-16, PAS-18, PAS-19(c), PAS-21(3) all
  applied as written).
- Net acceptance relation stated with its one fail-closed exception
  (LIMITATIONS.md:96; header :73-77) — PAS-19's mandatory net-relation
  sentence present, and my independent verification of the source fences
  (:192 closed lower vs :217 upper-only) confirms the exception is real and
  correctly characterized.
- Lane uncertainties (:98) are disclosed, not hidden: the 0/owner sentinel is
  flagged as "CU-135-inherited convention, not source-derived"; the payback
  keep-vs-drop choice is flagged for reviewer adjudication (adjudicated §1:
  keeping preserves the expressible arm-4 leg under the CU-135 accepted
  precedent — correct); the inclusive `StartsAtOrAfter` spelling is grounded
  in PAS-16 and verified against `ValidityInterval.hs` in the pinned checkout;
  the source's own hashing asymmetry (`escape_sha2_256` :156-158 vs
  `sha2_256` :152-154) is observed and left unresolved with the membership
  check gapped either way — verified the asymmetry exists in the source.
- VERIFICATION.md pascard entry (:37-42) reproduced exactly (§6) — no fake
  verification data.
- **O-2 (non-blocking, disclosed tension, inherited from the CU-135 shape):**
  the artifact asserts `ValuePaidToAtLeast(·, 0)` is "vacuous … under the
  0/owner sentinel" (header :49-50,:59-60; LIMITATIONS.md:86,90). The on-chain
  semantics of an AtLeast check at amount 0 are not exercised by anything I
  can run on this surface. Under the vacuous reading the recorded net
  relation ("strictly weaker … except the RevealBid lower fence") holds
  exactly; under a requires-an-output reading the RevealBid/Payout branches
  would additionally fail closed on zero-state data. The same tension was
  disclosed by the CU-135 lane and recorded as observation O-2 in its w2-r1
  dossier; here the lane states the vacuous reading as governing and the
  keep/drop alternative is on the record (:98). Honest disclosure, not an
  overstated claim. Suggestion to the controller (record-only): pin
  `ValuePaidToAtLeast(·, 0)` semantics when the route lands, as the CU-135
  dossier already recommended.

## 5. License/provenance (blocking) — CLEAN

- Header A1 block complete (:2-13): unit-id, corpus-row, source-repo,
  source-commit, source-path, source-sha256, license, purpose, base-commit,
  date, lane, reviewer — all present and each verified (§0).
- `reviewer: queued (a senior review is pending; you never self-accept)`
  (:13) — correct pre-review state: this artifact has seen **no** earlier
  review round (the w2-r1 dossier set contains only the CU-149 adabasic
  sibling; no pascard dossier before this one — verified by directory
  listing), so `queued` is the right token per the ask and PAS-21(1) (lane
  never self-fills). The parenthetical annotation is a campaign-wide variant:
  my survey of all corpus-idiomatic pascard headers found 13 bare `queued`,
  9 with this exact parenthetical, 3 inline-at-comment-end. Not a defect;
  recorded as **O-4** for the controller's census (trim to bare `queued` at
  integration if required — the unit's adabasic lane uncertainty flags the
  same).
- `lane: w2-cu-0149-pascard` (:12) — unit-based per PAS-21(2); matches the
  same-wave sibling pattern (`w2-cu-0135-pascard`).
- License Apache-2.0 matches the pinned checkout LICENSE (§0); no GPL/AGPL
  issue (A8).
- **O-3 (non-blocking):** header `date: 2026-09-24` (:11) vs SOURCE.md
  "Translation date: 2026-09-26" (:12). Wave-wide pattern — CU-135 pascard
  header also reads 2026-09-24 with SOURCE.md 2026-09-26 (verified); header =
  lane authoring day, SOURCE.md = unit-doc assembly day (commit 908fdbacc).
  Both fields exist and the convention is consistent across the wave. Noted;
  not a defect.
- **O-5 (non-blocking, wording):** header :56-58 "Payout keeps the two legs
  shared by both source arms" — literally only the `from apPayoutTime` fence
  is shared (:203,:229); the owner payment `valueOfBid highestBid` (:230) is
  arm-5-only and is "shared" with arm 3's path solely via vacuity under the 0
  sentinel. The same sentence discloses exactly that vacuity, so the
  substantive provenance (:230 cited) and semantics are accurate; the
  collective phrase is loose. Record-only; no change required.

## 6. Parse evidence (blocking) — CLEAN (reproduced)

VERIFICATION.md:37-42 records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
parsed-clean, diagnostic `name: PlutusAppsUseCaseSealedBidAuction |
params: [Context] | body: [case]`.

My reproduction (the exact check the ask names), run from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.pascard
name: PlutusAppsUseCaseSealedBidAuction
params: [Context]
body: [case]
EXIT=0
```

Exit 0; first diagnostic line `name: PlutusAppsUseCaseSealedBidAuction` —
exact match to the ask's named expectation and to VERIFICATION.md. Gate
binary matches the baseline pin (§0: empty `src/pascard` diff since base;
binary mtime post-dates last source change). A5/A6 satisfied;
a6_confirmed = true per the header of this dossier.

## 7. What I did NOT check

- The other four languages' artifacts/gates for this unit (out of scope — this
  review covers the pascard artifact only); their VERIFICATION.md entries were
  read but not reproduced, and their LIMITATIONS sections were audited only
  for source-line-citation accuracy where they touch shared source facts
  (spot-checks: adabasic :142-162, cardalog :191-223/:204/:230-231, karda
  :127-128/:146-154, cabol :179 — all accurate).
- `ValuePaidToAtLeast` on-chain semantics at amount 0 (no execution
  environment; see O-2).
- Corpus code was never executed (forbidden); the corpus tree was read-only.
- `dune build`/`make` never run (forbidden); gate-binary freshness inferred
  from git diff + mtimes (§0).
- The Phase 8 authority HTML was confirmed present
  (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
  98184 bytes) but not re-derived rule-by-rule: the artifact uses only
  route-register forms, for which the style guide (itself grep-verified
  2026-09-22 against the registers) and the FC00–FC07 examples are the
  operative sanction; the locked register the Phase 8 authority grounds is not
  exercised by this artifact.
- Translator self-report: not in the repo, not requested, not reconstructed
  (bias control, plan §9).
- Sibling w2-r1 review dossiers (other than the disclosed CU-135-pascard
  read, §0) were not read before the verdict.

## 8. Checks run (this session)

1. `shasum -a 256 <artifact>` → `e46a7bf0…ab12` (matches ask) ✓
2. `shasum -a 256 <corpus SealedBidAuction.hs>` → `db7c3663…1319` (matches
   ask's expected value); `wc -l` → 310 lines ✓
3. Read in full: artifact (106 lines); SealedBidAuction.hs (310 lines);
   SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md;
   `sections/pascard.md` (PAS-01..PAS-21); locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`;
   FC05-vault-claim-cancel/pascard/vault.pascard; CU-005 and CU-135 pascard
   artifacts (precedents).
4. `_build/install/default/bin/pascard parse <artifact>` (from
   `/Users/angerman/Projects/zw3rk/cabol`) → EXIT=0,
   `name: PlutusAppsUseCaseSealedBidAuction` / `params: [Context]` /
   `body: [case]` ✓
5. `git merge-base --is-ancestor 2c2700dcc… HEAD` → ANCESTOR_OK; `git diff
   --stat 2c2700dcc…HEAD -- src/pascard` → 0 lines; `git log -1 --
   src/pascard` → 2a52e488c 2026-09-13 23:49:28 +0900; binary
   `pascard_main.exe` mtime Sep 14 08:44 ✓
6. `head -3 …/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → Apache License
   Version 2.0 ✓
7. `grep -rn "StartsAtOrAfter|StartsAfter|EndsBefore|EndsAtOrBefore|EndsAt|
   Validity\."` over all 12 FC pascard examples + locked fixture → only
   `StartsAtOrAfter` (FC01 claim:9/port:9, FC05 claim:5/vault:18, fixture:18)
   and `StartsAfter` (FC06:23); no upper-bound validity predicate evidenced ✓
8. `grep -rn " >= \| > \| < \| <= "` over the same registers → only `>=` at
   FC03 port.pascard:6; no strict `>` evidenced ✓
9. `grep -n -A8 …` on `…/plutus-tx-constraints/src/Ledger/Tx/Constraints/
   ValidityInterval.hs` (pinned corpus checkout) → `interval a b` = `[a,b)`
   (:67-70), `from a` = `[a,+∞]` inclusive (:72-76), `lessThan a` = `[-∞,a)`
   exclusive (:78-82) ✓
10. Reviewer-line survey across corpus-idiomatic pascard headers → 13 bare
    `queued` / 9 parenthetical / 3 inline (O-4) ✓
11. w2-r1 dossier listing → CU-149 has only the adabasic sibling dossier; no
    earlier pascard review round ✓
12. Header-date cross-check CU-149 vs CU-135 (both header 2026-09-24 /
    SOURCE.md 2026-09-26) → wave-wide convention (O-3) ✓

## 9. Verdict

**ACCEPT** — zero blocking findings in classes 1-6; five non-blocking
observations (O-1 snake_case fields vs PAS-14, adjudicated by accepted-wave
precedent; O-2 `ValuePaidToAtLeast(·,0)` semantics unpinned, disclosed by the
lane and inherited from the CU-135 shape; O-3 header/SOURCE.md date
convention, wave-wide; O-4 reviewer-token parenthetical variant,
campaign-wide; O-5 "shared by both source arms" collective phrasing,
self-qualified in the same sentence) — all record-only, routed to the
controller, none requiring a change to this artifact as a condition of
acceptance. Recordable coverage state: plain **`accepted`** (route parses
clean, exit 0). Revise rounds consumed: 0 of 2.
