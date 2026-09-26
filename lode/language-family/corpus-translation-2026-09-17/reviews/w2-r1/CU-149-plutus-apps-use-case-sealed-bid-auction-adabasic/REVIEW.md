# REVIEW — CU-149-plutus-apps-use-case-sealed-bid-auction x adabasic (W2 round 1, campaign plan T-21)

**VERDICT: ACCEPT** — recorded **accepted-pending-route** (**a6_confirmed: true**): the
pre-lock route rejects the artifact at the fixture-verbatim `TARGET PlutusV3` line
(reproduced and logged, §6), and every locked-surface form the artifact uses is
fixture/LD-A4-sanctioned (§2). Zero findings in all six rubric classes. Two
non-blocking observations recorded in §4 and §5.

Reviewer identity: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh
context, reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date 2026-09-22 (review metadata convention); campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Reviewer is not the author lane
(`w2-cu-0149-adabasic`); no translator self-report was requested, reconstructed, or
consulted (bias control, plan §9) — the unit companions were audited as claims, never
credited as proof.

Artifact reviewed (pinned bytes, sha256
`a0ae7a5e5c32b0c42528903470743bb5e1a2f1ce6a9b4930853c6fbe93cb7a5e` — verified this
session, matches the review ask's pin):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.abas`
(142 lines; code body :110-142, provenance/policy banner :1-108).

Source of record (sha256 `db7c36638b779eafee5f79f582670ba1c2dbb327fa9c973344f2efa055b71319`
— re-verified this session against the corpus checkout):
`…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs`,
read in full (311 lines).

---

## 1. Fidelity (blocking) — PASS

The source's on-chain subject is one state-machine spending validator:
`mkValidator = SM.mkValidator . auctionStateMachine` (:250-252), over
`SM.mkStateMachine Nothing (auctionTransition auctionParams) isFinal` (:245 — `Nothing`
= no thread token, as the banner states at :17), `isFinal Finished` (:247-248), with
`auctionTransition` (:168-240) as the step function. Datum
`AuctionState = Ongoing [SealedBid] | AwaitingPayout RevealedBid [SealedBid] | Finished`
(:117-124); redeemer `AuctionInput = PlaceBid SealedBid | RevealBid RevealedBid |
Payout` (:131-136); catch-all `_ -> Nothing` (:239-240). Every policy-bearing element
was traced to the artifact or to a recorded limitations entry; every line citation in
the banner was checked against the pinned source. Nothing is silently missing, altered,
or inverted.

- **Redeemer dispatch (totality).** The artifact's `SELECT CASE REDEEMER` with
  `CASE PlaceBid` / `CASE RevealBid` / `CASE Payout` / `CASE ELSE` (artifact :118-140)
  covers exactly the three source constructors (:132-134) plus the transition catch-all
  (:239-240) — explicit totality per LD-A4. ✓
- **PlaceBid leg (source :178-187) — wholly inexpressible, fail-closed, recorded.**
  Guard `sealedBidBidder bid notElem map sealedBidBidder bids` (:179) reads the
  redeemer payload (redeemer binding beyond constructor selection unattested, ABA-20)
  and scans the datum bid list (no iteration, ABA-13/ABA-20); fence
  `Interval.lessThan (apEndTime - 1)` (:180) is an upper bound (LD-A3 exposes only
  `Ctx.ValidityStart`; the separately exposed full validity interval has no locked
  spelling, ABA-20); the state write `Ongoing (bid:bids)` (:182-186) needs
  output/continuity access. Banner :38-49 and LIMITATIONS adabasic :9-12 record all of
  this; the leg fails closed (`REJECT "place bid cannot be verified"`, artifact :123)
  per ABA-22 rung (b) — accepting would authorize an unverified state transition.
  Correct posture. ✓
- **RevealBid legs (source :190-199, :214-225) — fail-closed, recorded, fence choice
  disclosed as a reviewer decision point.** Guards: `sealBid bid elem bids` (:191) and
  the outbid form `revealedBid bid > revealedBid highestBid && sealBid bid elem
  sealedBids` (:215-216) need the sha2_256 seal chain (`packInteger` :142-150,
  sign-prefixed little-endian; `hashInteger` :152-154; `sealBid` :160-162 — crypto
  predicates are a locked-surface gap, ABA-20), the redeemer payload, list membership,
  and numeric comparison. Escrow accounting: deposit `oldStateValue <> valueOfBid bid`
  (:197), outbid refund `mustPayToAddress (revealedBidBidder highestBid) (valueOfBid
  highestBid)` (:219), and the `Value.noAdaValue` swap (:223) need value/output access.
  The two legs fence differently — `Interval.interval apEndTime apPayoutTime` (:192,
  closed lower + closed upper) vs `Interval.lessThan (1 + apPayoutTime)` (:217, upper
  only) — and datum-state discrimination is inexpressible (sum flattened to a record).
  The artifact keeps **no** fence on this leg and rejects (:129); the lane explicitly
  flagged the alternative (keep the Ongoing leg's `>= EndTime` lower bound) in
  LIMITATIONS :24 as a reviewer decision point. I accept the no-fence choice: the
  `REQUIRE` would be acceptance-inert (the leg rejects regardless), the two source legs
  genuinely disagree on the lower bound, and keeping a fence only where **both** source
  legs share it (as done for Payout) is the principled rule. The contrast with the
  Payout leg shows the lane applied that rule consistently. ✓
- **Payout legs (source :202-210, :228-237) — the one expressible element kept, then
  fail-closed.** Both legs share `mustValidateInTimeRange (Interval.from apPayoutTime)`
  (:203, :229) — a closed lower bound at the deadline, which LD-A3 normalizes to
  `Ctx.ValidityStart >= t` (finite closed bound `t` → `t`). The artifact spells exactly
  that: `REQUIRE Ctx.ValidityStart >= AuctionDatum.PayoutTime` (artifact :134), the
  fixture idiom (`family_vesting_claim.abas:11`) and the reviewed inclusive->= precedent
  (CU-112 `.abas:37`, W1 r1-ACCEPTED per ABA-21; CU-154, W1-reviewed — both dossiers
  exist under `reviews/w1-r1/` and `reviews/w1-r2/`). The payment legs —
  `mustPayToAddress apOwner apAsset` (:204), `mustPayToAddress apOwner (valueOfBid
  highestBid)` (:230), `mustPayToAddress (revealedBidBidder highestBid) apAsset` (:231)
  — need output/value predicates (locked-surface gap, ABA-20) and are unenforceable, so
  the leg still fails closed after the time gate (`REJECT "sealed bid auction payout
  cannot be verified"`, artifact :137) — ABA-22 rung (b), the CU-005/CU-006 Settle
  posture (CU-005 `.abas:43-50` shows the same REQUIRE-then-keyed-outcome shape;
  CU-135's same-wave `.abas` Payout case is byte-for-byte the same structure:
  `REQUIRE Ctx.ValidityStart >= AuctionDatum.EndTime` then `REJECT`). The REQUIRE is
  acceptance-inert (the leg rejects either way) and honestly documented as such in the
  banner (:72-73). ✓
- **isFinal / Finished class.** Source rejects every input on a `Finished` datum
  (:247-248 + :239-240); every artifact leg rejects unconditionally, so that class is
  covered by the net relation (banner :73-77). ✓
- **Parameters.** `AuctionParams {apOwner, apAsset, apEndTime, apPayoutTime}` (:80-88)
  are compile-time validator parameters (`makeLift` :90; `mkTypedValidatorParam`
  :254-261). The artifact relocates the three scalars (Owner, EndTime, PayoutTime) into
  the decoded datum — campaign default ABA-24(3) (CU-029/CU-041 pattern), disclosed in
  the banner (:28-36) and LIMITATIONS (:15) as the instance/trust-model change it is.
  `apAsset` is a multi-asset `Value` (:83) with no locked-surface type; its on-chain
  uses are only the two gapped payout outputs (:204, :231 — verified; its other use is
  off-chain `startAuction` :287), so it is not carried — disclosed (:34-36,
  LIMITATIONS :16). No `CONST` spelling invented, no key hash fabricated (ABA-16/FAM-2
  respected). ✓
- **Datum shape.** `initialState = Ongoing []` (:127-128 — verified; banner :99
  correctly contrasts CU-135's seller-seeded initial state). The flat record carries
  the relocated Owner/EndTime/PayoutTime plus HighestBid/HighestBidder (the
  `AwaitingPayout` payload, `RevealedBid` :106-112 at :119) for datum-shape
  faithfulness; no expressible leg reads them — disclosed (:100-104). The `[SealedBid]`
  list (:93-99, :118) has no locked-surface type and is not carried — disclosed
  (:106-108, LIMITATIONS :17). Sum flattening with no in-file type declarations is the
  ABA-20-recorded gap. ✓
- **Signatures.** The source transition function requires no signatures (verified —
  no `mustBeSignedBy` anywhere in :175-240); the artifact adds none and says so
  (banner :73-74; LIMITATIONS :20). Honest non-addition. ✓
- **Off-chain surface.** `BidArgs`/`SecretArgument` (:66), `hashSecretInteger =
  escape_sha2_256 . fmap packInteger` (:156-158), the bid/reveal/payout endpoints
  (:289-302), `startAuction` (:283-287), `sellerContract`/`bidderContract` (:305-310),
  and the brute-force disclaimer note (:53-64) — all verified present at the cited
  lines, all correctly characterized as off-chain host code / source commentary with no
  on-chain counterpart (banner :79-86; LIMITATIONS :19). The banner's statement that
  the translation does not change the brute-force exposure (since the seal is
  unenforceable on-chain here) is accurate. ✓
- **Net acceptance relation (ABA-22 mandatory sentence).** "The artifact accepts no
  spends at all … the artifact is strictly stronger than the source" (banner :88-92;
  LIMITATIONS :22). Verified: with REQUIRE-then-REJECT on Payout and unconditional
  REJECT elsewhere, the artifact accepts nothing; the source accepts well-formed
  PlaceBid before apEndTime (:178-187), RevealBid inside the reveal windows
  (:190-199/:214-225), and Payout at/after apPayoutTime (:202-210/:228-237). "Strictly
  stronger" is the correct direction (rejects a superset). ✓
- **Purpose (A9).** Spending preserved: the source's only on-chain validator is the
  state-machine spending validator; the artifact writes `SPENDING CONTEXT Ctx`
  (artifact :115) and header `' purpose: spending` (:8). No purpose swap. ✓
- **Citation audit.** Every line reference in the banner was checked against the
  pinned source: :250-252, :245, :168-240, :247-248, :117-124, :131-136, :239-240,
  :142-154, :160-162, :164-166, :80-88, :90, :254-261, :83, :204, :231, :178-187,
  :179, :180, :182-186, :142-154, :160-162, :189-199, :212-225, :191, :215-216, :197,
  :219, :223, :192, :217, :201-210, :227-237, :203, :229, :230-231, :66, :156-158,
  :289-293, :295-302, :283-287, :305-310, :53-64, :127-128, :106-112, :119, :93-99,
  :118. All accurate (comment-line citations such as :189/:201/:212/:227 name the
  arm's leading comment, matching the house citation style).

**Findings: none.**

## 2. Surface legality (blocking) — PASS

Every form the artifact uses is sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified this session:
`964b9604…f649d9`, matching the style guide pin) or by the Phase 8 authority's LD-A4
supplemental example. No invented syntax; no pre-lock/locked mixing (ABA-19); no
cross-language leakage; no pseudo-imports or embedded UPLC (A7).

- `CONTRACT FamilySealedBidAuction` / `END CONTRACT` (artifact :110, :142) — fixture
  :1/:15. ✓
- `TARGET PlutusV3` (:111) — fixture :2; LD-A3 checked-meaning table. ✓
- `USES SealedBidAuctionStateV1` (:112) — fixture :3 form (one module per line, LD-A3);
  a disclosed campaign datum-module stand-in (§4), the fixture `VestingDatumV1`
  pattern. ✓
- `VALIDATOR SealedBidAuction` + `    SPENDING CONTEXT Ctx` (:114-115) — fixture :5-6;
  LD-A3 (name has no ABI effect). ✓
- `DIM AuctionDatum AS SealedBidAuctionState = Ctx.Datum` (:116) — fixture :7 typed
  decode-once form (ABA-07); module/type naming mirrors the fixture
  (`VestingDatumV1` → `VestingDatum`). ✓
- `SELECT CASE REDEEMER` / `CASE PlaceBid` / `CASE RevealBid` / `CASE Payout` /
  `CASE ELSE` / `END SELECT` (:118-140) — LD-A4 supplemental form verbatim (the
  authority's own example uses `CASE Claim`/`CASE Refund`/`CASE ELSE`); explicit
  totality per ABA-12. ✓
- `REQUIRE Ctx.ValidityStart >= AuctionDatum.PayoutTime` (:134) — fixture :11 idiom
  (ABA-14); plain `REQUIRE`, no `ELSE`/numeric-code sketch forms (ABA-06). ✓
- `REJECT "place bid cannot be verified"` / `"reveal bid cannot be verified"` /
  `"sealed bid auction payout cannot be verified"` / `"unsupported redeemer"` (:123,
  :129, :137, :139) — LD-A4-sanctioned quoted-message form (ABA-06). ✓
- Apostrophe comments only (banner :1-108, inline :120-122, :125-128, :131-133,
  :135-136) — LD-A3 comment law (no `*>`, no `{…}`, no `%`, no `//`). ✓
- Every path terminates explicitly (ABA-05): each CASE ends in `REJECT`; no fall-off.
  ✓

Route behavior is consistent with the A6 caveat rather than with old-register forms:
the sole diagnostic is at the fixture-verbatim `TARGET PlutusV3` line (:111) demanding
the pre-lock dotted spelling — the rejection stems from the locked surface itself
(§6). ✓

**Findings: none.**

## 3. Idiomaticity (quality) — PASS

Reads like the canonical set in the fixture register. ABA-01 single-contract skeleton
✓; ABA-02 one `' Key: value` line per A1 field then the policy banner ✓; ABA-04/ABA-07
boundary order (VALIDATOR → SPENDING CONTEXT → DIM decode) ✓; ABA-10 rationale comments
on the kept fence and each keyed rejection ✓; ABA-12 SELECT CASE with explicit
`CASE ELSE` ✓; ABA-17 name shapes (`FamilySealedBidAuction` PascalCase
Family<Unit><Phrase>; one PascalCase validator; `Ctx`; `AuctionDatum`; PascalCase datum
fields; UPPERCASE keywords) ✓; ABA-18 one statement per line, four-space indent,
apostrophe comments ✓; ABA-21 helper boundary pinned by the source helper
(`Interval.from` is inclusive lower → `>=`, matching the CU-112 precedent — the correct
family; no vodka-style strict helper is involved here) ✓; ABA-22 posture ladder with
per-leg messages and the mandatory net-relation sentence ✓; ABA-24 lane id
`w2-cu-0149-adabasic`, datum-relocation default, queued reviewer token ✓. The artifact
is structurally identical to the CU-135 same-wave sibling (same repo family, same
state-machine shape): same SELECT CASE layout, same REQUIRE-then-REJECT payout case,
same banner discipline — the unit tells one policy story per language. The
108-line banner-to-33-line-code ratio is the campaign's stateful-source idiom (CU-135
is 107 lines with the same ratio), not bloat. No non-idiomatic-but-legal constructs.

**Findings: none.**

## 4. Honesty (blocking) — PASS

Every testable claim in the artifact, SOURCE.md, LIMITATIONS.md, and VERIFICATION.md
was audited against reality; none was credited as proof without independent
verification:

- **Hashes.** Artifact sha256 recomputed → `a0ae7a5e…b7a5e` (matches the ask's pin).
  Source sha256 recomputed → `db7c3663…7319` (matches SOURCE.md :9, header :6, and the
  corpus row expectation). ✓
- **Citation accuracy.** ~45 distinct source-line citations in the banner — all
  verified (§1). No fabricated line numbers. ✓
- **Stand-in claim.** LIMITATIONS :18/:24 claim no schema products resolve
  `SealedBidAuctionStateV1` at base 2c2700dcc. Verified: `grep -rln
  "SealedBidAuctionStateV1" examples/ test/ src/` returns only the artifact itself and
  its own LIMITATIONS.md — nothing defines the module. Claim true. ✓
- **No review-state misdescription** (the pilot-r1 CU-201 / w1-r1 CU-040 / w2-r1
  CU-138 F-1 pattern): the banner and LIMITATIONS cite "CU-135 pattern", "CU-005/CU-006
  Settle posture", "CU-112/CU-154 inclusive >= precedent", "the CU-149 PasCard sibling"
  — all **usage** citations, none claiming a sibling is "reviewed" or "accepted".
  Substance verified: CU-112 `.abas:37` carries the inclusive `>=` fence and is the
  ABA-21-pinned r1-ACCEPTED precedent; CU-154 has W1 review dossiers under both
  `reviews/w1-r1/` and `reviews/w1-r2/`; CU-005 `.abas:34-54` carries the keyed
  SELECT/REJECT structure; CU-135's `.abas` exists with the cited `AuctionStateV1`
  module name; the CU-149 pascard sibling's reviewer line matches the claim
  ("queued (a senior review is pending; you never self-accept)" — verified). ✓
- **Fence-normalization claims** match LD-A3's checked meanings (closed lower bound
  `t` → `Ctx.ValidityStart >= t`; full validity interval named but unspelled —
  verified in PHASE8-DESIGN-ACTIONS.html LD-A3 section). ✓
- **"No signatures in source"** — verified by full read (no `mustBeSignedBy` in
  :175-240). **"No thread token"** — verified `SM.mkStateMachine Nothing` (:245). ✓
- **Net acceptance relation** — logically correct (§1). ✓
- **VERIFICATION.md data genuine** — reproduced byte-for-byte by me (§6). No fake
  verification data. ✓
- **Lane uncertainties disclosed, not hidden**: the no-fence RevealBid choice, the
  stand-in naming, and the reviewer-token spelling are all flagged in LIMITATIONS :24
  for the reviewer — the opposite of silent simplification. ✓

**Observation O-1 (non-blocking, companion staleness).** LIMITATIONS adabasic :21 says
"Parse route not run — prohibited by the ask (no parsers/builds)". That sentence
describes the **lane's** own conduct at authoring time; the controller's W2 authoring
gate subsequently ran the parse and logged it in VERIFICATION.md (:9-14, dated
2026-09-26). Both statements are true of their respective actors and timestamps; the
LIMITATIONS line now reads stale next to VERIFICATION.md but is not a false claim and
not a missing limitation. No correction required.

**Observation O-2 (non-blocking, date skew).** Header `' date: 2026-09-24` (:10) vs
SOURCE.md "Translation date: 2026-09-26" (:12). The header matches 24 wave artifacts
(grep census: 24 x 2026-09-24, 7 x 2026-09-23, 27 x 2026-09-22 across `.abas`); the
W2 authoring commit 908fdbacc is dated 2026-09-26 (git log). Reading: lane authoring
date vs controller unit-assembly/commit date — both real campaign dates, same
non-blocking pattern recorded in the w2-r1 CU-138-cabol dossier §5. No correction
required.

**Findings: none.**

## 5. License / provenance (blocking) — PASS

Artifact header (:1-12) carries all twelve A1 fields, each verified:

- `unit-id: CU-149-plutus-apps-use-case-sealed-bid-auction` ✓ (matches unit directory)
- `corpus-row: CC-0149` ✓ (ask; SOURCE.md :3)
- `source-repo: IntersectMBO/plutus-apps` ✓
- `source-commit: dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` ✓
- `source-path: plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs` ✓
- `source-sha256: db7c3663…7319` ✓ (recomputed, §4)
- `license: Apache-2.0` ✓ — verified at the pinned checkout: `LICENSE` head reads
  "Apache License, Version 2.0, January 2004" (corpus repo root, dbafa0ffdc1b)
- `purpose: spending` ✓ (§1)
- `base-commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (ask)
- `date: 2026-09-24` — wave-consistent; see O-2 (§4)
- `lane: w2-cu-0149-adabasic` ✓ — unit-based ABA-24(2) shape, matching the CU-135
  sibling's `w2-cu-0135-adabasic`
- `reviewer: queued (a senior review is pending; you never self-accept)` — round 1, so
  a `queued`-state token is correct and this token claims **no** reviewer id (the
  misuse the ask's standard targets is "queued-plus-reviewer-id" on unreviewed
  artifacts; the parenthetical explicitly disclaims self-acceptance). Adjudicated
  campaign precedent for the identical string: W1-**accepted** CU-040
  `.cabol` header carries `* reviewer: queued (a senior review is pending; you never
  self-accept)` (verified this session), and the same-wave w2-r1 CU-138-cabol dossier
  §5 ruled the parenthetical "a harmless elaboration" (PASS). The ask's own standard
  ("otherwise `queued` is correct") is satisfied in substance: the field is in the
  queued state, unfilled. **Observation O-3 (non-blocking):** within `.abas`
  specifically the spelling skews 57:1 toward bare `queued` (grep census over
  `examples/corpus-idiomatic/cardano-2026-08-29/**/*.abas`); if the controller's
  acceptance census wants byte-uniformity, trimming to bare `queued` is a one-line
  metadata normalization the lane itself offered (LIMITATIONS :24) — controller's
  call at recording time, not a review-blocking defect per the accepted precedent.

SOURCE.md adabasic row (:17-21) names the artifact path, purpose spending, and lane
provenance re-verification ✓ (I re-verified the hash independently, §4).

**Findings: none.**

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md adabasic section (:9-14) records: command `dune exec adabasic --
parse <artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic
`…abas:111:1: [ABAS-E2101] TARGET requires a dotted target name`, gate date 2026-09-26,
surface-baseline pin 2c2700dcc….

**Reproduced by me this session** (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.abas:111:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1; identical diagnostic at the same locus (:111:1). The faulting line (:111,
`TARGET PlutusV3`) is byte-identical to the locked fixture's :2, which the pre-lock
route rejects the same way (style guide sections/adabasic.md :29-33 records the route
rejecting the locked fixture at this base) — the rejection stems from the
fixture-sanctioned locked spelling, not from any unsanctioned construct.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§2 — fixture + LD-A4, form-by-form). (b) The parse failure is
reproduced above and logged in VERIFICATION.md. Per rubric §5 the artifact qualifies
for `accepted-pending-route`; nothing was weakened to satisfy the pre-lock route.

## Checks run (this session)

- `shasum -a 256` on the artifact → `a0ae7a5e…b7a5e` (matches the review ask's pin). ✓
- `shasum -a 256` on the pinned corpus source → `db7c3663…7319` (matches SOURCE.md :9,
  header :6, and the corpus row expectation). ✓
- `shasum -a 256` on the locked fixture → `964b9604…f649d9` (matches the style guide
  pin, sections/adabasic.md :8-10). ✓
- Parse reproduction: `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
  diagnostic `:111:1: [ABAS-E2101] TARGET requires a dotted target name` (§6). ✓
- Read in full: the artifact (142 lines); the corpus source SealedBidAuction.hs (311
  lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md;
  sections/adabasic.md; the locked fixture `family_vesting_claim.abas`; the Phase 8
  authority LD-A3/LD-A4 sections (PHASE8-DESIGN-ACTIONS.html, located by grep then read
  at lines 705-760); the CU-135 same-wave sibling `.abas` (107 lines, full); the w2-r1
  CU-138-cabol dossier (sibling-review precedent).
- Citation spot-checks: CU-005 `.abas:26-54` (keyed SELECT/REJECT structure);
  CU-112 `.abas:35-40` (inclusive `>=` fence at :37); CU-154 W1 review dossiers exist
  under `reviews/w1-r1/` and `reviews/w1-r2/`; CU-040 `.cabol` reviewer line
  (parenthetical string on a W1-accepted artifact); CU-149 pascard sibling
  reviewer/date lines.
- Censuses (grep): reviewer-line spellings across all `.abas` (57 bare `queued` : 1
  parenthetical) and across all four sibling languages (parenthetical widespread,
  including accepted W1 artifacts; one filled reviewer-id exemplar
  `qwen3.8-max/smoke-cu041-r2-… (ACCEPT, a6 confirmed)`); date-line census across
  `.abas` (27 x 2026-09-22, 7 x 2026-09-23, 24 x 2026-09-24).
- Stand-in audit: `grep -rln "SealedBidAuctionStateV1" examples/ test/ src/` → only
  the artifact and its LIMITATIONS.md (no schema product resolves the module). ✓
- License: `LICENSE` at the pinned plutus-apps checkout head reads "Apache License,
  Version 2.0". ✓
- Git (read-only): `git log -1 --format="%H %ad %s" 908fdbacc` → W2 authoring commit
  dated Sat Sep 26 13:48:55 2026 +0900; unit files first appear in that commit. ✓

## What I did NOT check

- I did not run `dune build`, `make`, or any compiler build (forbidden by the review
  ask); the installed `_build/install/default/bin/adabasic` binary's own provenance
  inside the build tree was not re-derived — it executed and produced the recorded
  diagnostic.
- I did not read the campaign ledgers (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — off-limits per the ask;
  wave membership and lane-id convention were verified via sibling artifacts and
  review-dossier directories instead.
- I did not diff the other four languages' artifacts in this unit directory beyond the
  specific header-line and convention checks cited (each has its own reviewer);
  unit-level reconciliation is controller-owned.
- I did not execute the compiled UPLC or any runtime behavior (no `pluc` runs exist in
  this campaign); LD-A3's checked meanings were verified from the Phase 8 authority
  text, not from execution.
- I did not re-run the parse gate on the locked fixture or the FC set this session;
  their recorded route behavior is cited from sections/adabasic.md :29-33 (2026-09-22
  verification) — my own reproduction covers the artifact under review only.
- The datum-module stand-in convention (USES naming a module no schema product
  resolves) is a campaign-level reality I verified as honestly disclosed and uniformly
  applied (fixture-pattern; CU-135 sibling identical); whether schema products will
  resolve these modules in a future wave is outside this review's scope.

## Verdict (restated)

**ACCEPT — accepted-pending-route** (a6_confirmed: true). Fidelity: every
policy-bearing element of the SealedBidAuction state machine is either translated
(the shared Payout lower-bound fence, `REQUIRE Ctx.ValidityStart >=
AuctionDatum.PayoutTime`) or recorded as a gap with the correct ABA-22 fail-closed
posture and the mandatory net-relation sentence (strictly stronger than the source).
Surface: every form fixture/LD-A4-sanctioned; the route rejection reproduces at the
fixture-verbatim TARGET line and is logged. Honesty: every testable companion claim
verified true; uncertainties disclosed, not hidden. Provenance: complete and accurate.
No corrections required; the artifact stands as-is. The three observations (O-1
companion staleness, O-2 date skew, O-3 reviewer-token spelling uniformity) are
controller-recording-time notes, not revise items.
