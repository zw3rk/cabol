# VERDICT: REVISE — CU-135-plutus-apps-use-case-auction × cardalog (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md);
  reviewer-identity date 2026-09-22 per dispatch; review executed 2026-09-26. This is round 1
  for this artifact (reviews/w2-r1/; no earlier round exists — the artifact header `:12`
  `% reviewer: queued` is therefore correct per CLG-19.1).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (per dispatch;
  recorded in the artifact header `:9` and VERIFICATION.md:4).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.clog`
  sha256 `dc4eec8531d36ba245d3543362d6179bcc9f40cdd8d65caba9976dfe83b7d4bc` — **verified by my own
  `shasum -a 256` this session**, equals the dispatch value. Unit directory is clean at HEAD
  (`git status --porcelain <unit dir>` → empty, my run); last touched by commit `908fdbacc`
  (W2 authoring, 2026-09-26 13:48:55 +0900, my `git log -1`).
- corpus source of record: Auction.hs sha256 `3fd231d26ef793170828b391f7de14c93e91ced9c4e79d974b75f0d2d3b005ae`
  — **verified by my own `shasum -a 256`** on the local corpus checkout; equals the dispatch value
  and the artifact header `:6`. Read in full by me (372 lines).
- verdict: **REVISE** — one blocking class-2 finding (F-1, declared mode contradicts the only
  call site under LD-D3's instantiation discipline and CLG-07's groundness law) and one minor
  class-5 record inconsistency (F-2, translation-date fields disagree across the unit's records).
  Zero findings in classes 1 (fidelity), 4 (honesty), 6 (parse evidence). Exact corrections in §7.
- a6_confirmed: **true** — both limbs: (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§3 form inventory); (b) the route parse failure is
  reproduced by me, byte-identical to VERIFICATION.md:28 (§6). The rejection stems from the
  locked `module/2` export-list form, not from any unsanctioned construct. (The F-1 mode defect
  is not a parse-stage or form-sanction issue — `in` is itself an LD-D3-sanctioned instantiation
  value — so it does not taint A6; it is a checked-mode-semantics defect that sends the artifact
  back for one correction round.)

## 1. Class 1 — Fidelity (blocking): PASS

Source read in full: `…/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Auction.hs`
(sha256 above). Every policy-bearing element is either traced in the artifact or recorded in
LIMITATIONS.md (cardalog section, lines 41–50); the header comment (artifact `:14-128`) carries
the full accounting with source line citations that I spot-verified against the source:

- **AuctionParams** (:57-62, `apOwner`/`apAsset`/`apEndTime`), lifted at deployment (:66) —
  header `:15-18` ✓. No locked-surface parameter syntax; `apEndTime` relocated to the clauseless
  deployment relation `auction_end_time/1` with **no fabricated literal** (CLG-19.3 disclosed-
  placeholder alternative), `apOwner`/`apAsset` have no call site (they feed only the gapped
  settlement legs), thread-token presence check gapped — LIMITATIONS:45 ✓.
- **Datum** `AuctionState = Ongoing HighestBid | Finished HighestBid` (:80-84,
  `unstableMakeIsData` :108 → Constr 0/1 by declaration order, :81-82) over
  `HighestBid{highestBid :: Ada, highestBidder :: Address}` (:69-77, IsData :77) — head
  `:186-187` matches `auction_state_ongoing(highest_bid(_BidAmount, _Bidder))`; the nesting
  mirrors the source's own AuctionState-over-HighestBid structure ✓. Fields stay named ignores
  (CLG-05) because the only legs consuming them are the gapped settlement legs — disclosed
  `:112-115` ✓.
- **Redeemer** `AuctionInput = Bid{newBid,newBidder} | Payout` (:111-117, IsData :117 →
  Bid = Constr 0, Payout = Constr 1) — `bid_tag(0).` / `payout_tag(1).` `:160-161` ✓.
- **Bid leg** (:131-142): strict `newBid > highestBid` guard (:131), `highestBid == 0`
  conditional refund `mustPayToAddress highestBidder` (:132-133),
  `mustValidateInTimeRange (Interval.lessThan $ 1 + apEndTime)` (:134, an UPPER-bound read),
  continuation value accounting (:138-140). Posture: **fail-closed** (CLG-17 b) — `bid_tag(0)`
  keeps its tag fact with no selecting clause and no policy clause; every inexpressible piece is
  individually recorded (LIMITATIONS:41-43) with the escrow-drain rationale (header `:44-55)`.
  Accepting head+tag only would authorize spending the escrowed bid and asset with no checks;
  the fail-closed choice is the sanctioned ladder rung, not a silent simplification ✓.
- **Payout leg** (:144-150): `mustValidateInTimeRange (Interval.from apEndTime)` (:146) — Plutus
  `from` is a closed lower bound, so the whole validity range lies at or after `apEndTime`; the
  artifact spells exactly `tx_validity_start(TxInfo, From), From >= EndTime` (`:190-192`), the
  CLG-16 inclusive family over the fixture's own form (fixture:19-20). Decision-exact for the
  fence ✓. The settlement legs — `mustPayToAddress apOwner (Ada.toValue highestBid)` (:147),
  `mustPayToAddress highestBidder apAsset` (:148), `stateValue = mempty` finish (:149) — have no
  attested output/value relations and ride the declared-clauseless carrier
  `payout_settlement_honoured/1` (LIMITATIONS:44; the CU-123 carrier precedent, verified by my
  read of CU-123 `.clog:132-134,168`) ✓.
- **State-machine shape**: Payout admissible only from `Ongoing` (:144; catch-all `_ -> Nothing`
  :152-154). The head matches the ongoing constructor only; a Finished-state spend fails the
  head match — ordinary clause failure (LD-D1), faithful to the source's `Nothing` ✓.
  `isFinal Finished{}` (:162-163) and the thread-token pin (`SM.mkStateMachine (Just threadToken)`,
  :160) are recorded gaps (LIMITATIONS:44-45) ✓.
- **Purpose: spending** — the only on-chain script this file defines is the V2 spending
  validator (`SM.mkValidator` :165-167 via `typedValidator` :171-177). My grep of the source for
  `mint|signed|signator|mustBeSigned` (case-insensitive) returned **zero hits** — the header's
  purpose reasoning (`:29-36`) and the no-signature claim (`:117-121`) are accurate. The thread
  token's one-shot mint lives in the state-machine library (`SM.getThreadToken` re-exported :28,
  called off-chain :220), not this row ✓. No purpose swap.
- **No signer check** → `traversal_bound(tx_signer/2, …)` correctly omitted (an unused bound is
  a located error, LD-D2); my grep confirms no signature constraint in the source. The header's
  "only Constraints uses are the five at 133, 134, 146, 147, 148" is exact (my
  `grep -n 'Constraints\.' Auction.hs` → 133, 134, 146, 147, 148, plus the line-40
  ValidityInterval import, which is not a constraint use) ✓.
- **initialState** (:105-106, `highestBid = 0`, `highestBidder = self`) — correctly characterized
  as a datum-content property of the initialising transaction (`runInitialise` :229), not
  validator logic (header `:91-101`) ✓. Off-chain clients (`machineClient` :181-188,
  `auctionSeller` :217-238, `currentState` :241-253, `waitForChange` :277-320, `handleEvent`
  :322-349, `auctionBuyer` :351-368, `covIdx` :370-371) disclosed as untranslated PAB logic
  (LIMITATIONS:49; header citations all verified against the source) ✓.
- **Net acceptance relation** (CLG-17 mandatory sentence): present in the header `:86-89` —
  "stronger than the source — every admissible context is rejected here". Accurate: both
  carriers are clauseless, so `auction_spend/1` yields no solutions and the artifact accepts
  nothing, including everything the source conditionally accepts ✓.

No silent simplification found; no policy-bearing literal, branch, operator, or state transition
is unaccounted for.

## 2. Class 2 — Surface legality (blocking): **FINDING F-1**

Form inventory (every form checked against fixture / Phase 8 authority / style guide):

| Form | Artifact line | Sanction |
|---|---|---|
| `:- module(cu135_plutus_apps_use_case_auction, [auction_spend/1]).` | :130 | fixture:1 (CLG-02); snake_case name (CLG-14) ✓ |
| `:- use_module(cardano_plutus_v3).` / `(auction_state_v1).` | :131-132 | fixture:2-3; per-contract datum module = CLG-15 pending-route row, recorded LIMITATIONS:47 ✓ |
| `:- plutus(v3).` / `:- export_validator(auction_spend/1).` | :134-135 | fixture:5-6 (CLG-03) ✓ |
| (omitted) `traversal_bound/2` | — | justified: no signer goal (LD-D2 unused-bound error); LIMITATIONS:46 ✓ |
| `:- predicate/argument/determinism` directives | :144-158 | LD-D3 Prolog-shaped supplemental (CLG-12); recorded LIMITATIONS:48 ✓ |
| tag facts `bid_tag(0).` / `payout_tag(1).` | :160-161 | FC05 dispatch.clog:17-18 idiom (CLG-08) ✓ |
| `selected_payout(Action) :- tx_redeemer_constr(Action), payout_tag(Action).` | :165-167 | FC05:20-21 / FC06:21-22 (pre-lock attested, pending-route; recorded LIMITATIONS:48) ✓ |
| nested head `script_context/3`, `spending_script/2`, `just/1`, schema compounds, named ignores | :181-188 | fixture:10-17 (CLG-04, CLG-05) ✓ |
| `tx_validity_start(TxInfo, From)`, `From >= EndTime` | :190, :192 | fixture:19-20 (CLG-07); CLG-16 inclusive family ✓ |
| percent comments only | throughout | CLG-01 ✓ (no foreign comment markers, no cut/disjunction/if-then-else, no invented accessors, no embedded UPLC, no pseudo-imports — my full read) |

**F-1 (blocking, class 2): `auction_end_time/1` is declared mode `in` but its only call site
uses it as a producer (mode `out`).**

- Artifact `:154`: `:- argument(auction_end_time/1, 1, integer, in).`
- Artifact `:191`: `auction_end_time(EndTime),` — `EndTime` is **unbound** at this point (no
  other goal in the clause binds it), and `:192` `From >= EndTime` requires both operands ground.
- Phase 8 authority, LD-D3 (my extraction from PHASE8-DESIGN-ACTIONS.html): "**in and out
  describe argument instantiation.** … Modes and determinism are separate … Use Prolog-shaped
  directives." The same authority makes "arithmetic before variables are ground" a tested
  located checker error (quoted in CLG-07; phrase verified present in the authority by my grep).
  A relation declared `in` consumes an already-instantiated argument; the clause relies on the
  relation to instantiate `EndTime` — that is `out` instantiation by the authority's own
  definition. Under the LD-D3 checked-mode regime this program is a located mode/groundness
  error as written: the comparison's groundness has no declared producer.
- The artifact's own header `:141-142` describes the relation as "a deployment-parameter test
  consuming the time value: in and semidet" — the comment describes a *test*, the clause uses a
  *producer*; the declaration contradicts the use it documents.
- Convention evidence (my grep of `argument(..., out)` across all campaign `.clog`): every
  deployment/constant relation used as a value producer is declared `out` — including the
  **same-named** relation in same-wave CU-149 (`auction_end_time/1`, `.clog:206` declared `out`,
  used at `:250-251` in the byte-identical clause shape `auction_end_time(EndTime), From >=
  EndTime,`), CU-011:163, CU-029:52, CU-032:54/57, CU-039:119, CU-111:117, CU-144:85, CU-148:71,
  CU-205:113-122, CU-212:195. The `in` mode is correct only for genuine tests of an
  already-ground value — e.g. CU-019 `.clog:71,94-95` (`tx_signer(TxInfo, Owner)` binds `Owner`,
  then `factory_owner(Owner)` tests it).
- Root cause is transparent: same-wave sibling CU-123 (the lane's explicit template) carries the
  identical defect (`.clog:130` declared `in`, used at `:166`); this lane replicated the pattern
  faithfully. Non-conforming precedent does not sanction the construct; the controller may want
  the same correction applied to CU-123.
- Why class 2 and not merely class 3: the directive *form* is sanctioned, but the locked surface
  includes LD-D3's checked modes/groundness discipline; a declaration that contradicts its only
  call site is not a legal locked-surface program under the authority (the minimal alternative
  reading is class-3 non-idiomatic against the CU-149 convention — the verdict is REVISE under
  either). Why not worse: behavior today is unchanged (the relation is clauseless, so `in` and
  `out` alike yield no solutions; the reject-all net relation in §1 stands), nothing is
  concealed, and the fix is one word — repairable in one revise round.

## 3. Class 3 — Idiomaticity (quality): PASS apart from the F-1 mode choice

Reads like the canonical family: fixture skeleton order (CLG-02), FC05/FC06 tag-dispatch idiom
(CLG-08/CLG-09), policy-descriptive snake_case names (CLG-14), percent comments (CLG-01),
named ignores (CLG-05), one comparison after grounding (CLG-07), fail-closed posture with the
mandatory net-relation sentence (CLG-17), disclosed-placeholder deployment relation with no
fabricated literal (CLG-19.3 DO pattern), reviewer token `queued` (CLG-19.1), unit-based lane id
`w2-cu-0135-cardalog` matching the sibling convention (`w2-cu-0123-cardalog`, CU-123:11). The
`in`-mode choice is also the idiomaticity deviation (vs. CU-149's identical-shape `out`
producer) — counted once, at F-1.

## 4. Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md / LIMITATIONS.md / header claim audited against reality:

- sha256 of artifact and source — verified by my own `shasum -a 256`, both match the dispatch
  and header values (above).
- "repo grep … for mint/mintingPolicy returned nothing" (header `:31-34`) — my grep: zero hits ✓.
- "grep of Auction.hs … for signed/signator/mustBeSigned returned nothing" (`:117-118`) — my
  grep: zero hits ✓; "the only Constraints uses are the five at 133, 134, 146, 147, 148" ✓ exact.
- "tx_redeemer_constr/1 is pre-lock attested (FC05/FC06 dispatch.clog)" — verified FC05:6,20-21
  and FC06:6,21-22 ✓.
- "today's check route rejects the locked fixture surface (…HARNESS.md baseline 2026-09-22)" —
  I ran `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`:
  exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['`; HARNESS.md:74 records the same ✓.
- "CU-123 fail-closed carrier" / "CU-019 no-call-site convention" / "CU-112 opshin inclusive
  precedent" — verified by my reads of CU-123 `.clog:132-134,168`, CU-019 `.clog:70-72,95`, and
  CLG-16's pinned CU-112 record (style guide `:379-380`) ✓.
- Plutus `Interval.from` read as the closed-lower-bound inclusive family — correct for the
  source's :146 fence; the bid leg's `Interval.lessThan` upper-bound read is correctly recorded
  as inexpressible rather than mis-spelled (LIMITATIONS:42) ✓.
- Lane uncertainties (inline-datum assumption; HighestBid field wire encoding; CU-005-vs-CU-123
  posture tension) are disclosed as uncertainties, not asserted as facts — the honest form ✓.
- VERIFICATION.md contains no fabricated data — its diagnostic is byte-identical to my own
  reproduction (§6).
- No overstated fidelity: the header is explicit that the net relation rejects everything,
  including contexts the source accepts.

## 5. Class 5 — License/provenance (blocking): **FINDING F-2 (minor)**

- Header block complete per A1 (`:1-12`): unit-id, corpus-row CC-0135, source-repo, pinned
  commit, source path, source sha256, license Apache-2.0, purpose spending, base commit, date,
  lane, reviewer `queued` ✓. Apache-2.0 confirmed at the source checkout (`LICENSE` head:
  "Apache License / Version 2.0, January 2004"; no GPL/AGPL hygiene issue, A8) ✓.
- W2 membership verified: waves/W2-selection.md:81 row 16 names this unit (Auction, Apache-2.0,
  correct repo/path) ✓.
- **F-2 (minor): the translation-date records disagree.** Artifact header `:10` says
  `% date: 2026-09-24`; SOURCE.md:12 says "Translation date: 2026-09-26"; VERIFICATION.md:3 says
  "date: 2026-09-26 (W2 authoring gate)"; the artifact's only commit (`908fdbacc`, my
  `git log -1`) landed 2026-09-26 13:48:55 +0900. The wave-wide pattern (CU-123/CU-136/CU-138/
  CU-139/CU-149 headers all carry 2026-09-24; CU-144/CU-148 carry 2026-09-22) indicates a
  lane-date vs gate-date convention rather than artifact-specific dishonesty, but the unit's own
  records are internally inconsistent and A1 wants one correct date in the header. Reconcile
  (set the header date to the actual translation date, or annotate the convention); the
  controller should apply whichever reading uniformly across the wave.

## 6. Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md:25-28 records command `_build/install/default/bin/cardalog check <artifact>`,
exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …/CU-135-plutus-apps-use-case-auction.clog:130:47-130:47: invalid character '['`.

My reproduction (from /Users/angerman/Projects/zw3rk/cabol, this session):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.clog:130:47-130:47: invalid character '['
EXIT: 1
```

Byte-identical to the recorded diagnostic. Line 130 column 47 is the `[` of the locked
`module/2` export list — the same rejection the locked fixture itself receives
(`…family_vesting_claim.clog:1:33-1:33`, my run, exit 1), i.e. the pre-lock route rejecting
locked-surface forms exactly as HARNESS.md:74 and style-guide read-first item 1 record. The
rejection stems from a sanctioned locked form, not from any unsanctioned construct → both A6
limbs hold: **a6_confirmed = true** (accepted-pending-route parse evidence valid; the F-1
correction is independent of the parse route).

## 7. Exact corrections for the revise lane (round 1 of ≤2)

- **C-1 (F-1, class 2).** In `CU-135-plutus-apps-use-case-auction.clog:154` change
  `:- argument(auction_end_time/1, 1, integer, in).` to
  `:- argument(auction_end_time/1, 1, integer, out).` — the clause `:191-192` uses the relation
  to instantiate `EndTime` for the comparison (LD-D3: in/out describe argument instantiation;
  CLG-07: comparisons require ground operands). Model: CU-149 `.clog:205-207` with the identical
  clause shape at `:250-251`. Update the header comment at `:141-143` accordingly (the relation
  *produces* the deployment-fixed end time: `out` and `semidet`). No other change is needed;
  the clause order already grounds both sides before the comparison.
- **C-2 (F-2, class 5, minor).** Reconcile the translation date: artifact header `:10`
  (`2026-09-24`) vs SOURCE.md:12 (`2026-09-26`) — set one correct date or annotate the wave
  convention; coordinate with the controller for wave-uniform handling.

Do NOT weaken any locked-surface form to satisfy the pre-lock route (A6); do not alter the
fail-closed bid posture, the carriers, or the net-relation records — all verified faithful.

## 8. Checks run (all by me, this session)

1. `shasum -a 256 <artifact>` → `dc4eec85…d4bc` = dispatch value ✓
2. `shasum -a 256 <corpus Auction.hs>` → `3fd231d2…05ae` = dispatch/header value ✓
3. Read Auction.hs in full (372 lines); every header line-citation spot-verified ✓
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic byte-identical to
   VERIFICATION.md:28 ✓
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33-1:33 invalid character '['` (pre-lock route rejects locked forms) ✓
6. `grep -n -i -E 'mint|signed|signator|mustBeSigned' Auction.hs` → no matches (exit 1) ✓
7. `grep -n 'Constraints\.' Auction.hs` → exactly 133/134/146/147/148 (+ line-40 import) ✓
8. `git status --porcelain <unit dir>` → clean; `git log -1` → 908fdbacc 2026-09-26 ✓
9. Precedent reads: CU-123 `.clog` (full), CU-019 `.clog:55-96`, CU-149 `.clog:240-269`;
   corpus-wide `grep 'argument(.*out)'` across all `.clog` (12+ producer relations, all `out`) ✓
10. Phase 8 authority LD-D3 extraction ("in and out describe argument instantiation";
    "mode and determinism checking"; "arithmetic before variables are ground") ✓
11. HARNESS.md:25,42,74; W2-selection.md:81,96,107; FC05 dispatch.clog (full);
    FC06 dispatch.clog:6,21-22; fixture (full); style guide sections/cardalog.md (full);
    REVIEW-RUBRIC.md (full) ✓
12. `head -3` + `shasum` of the plutus-apps LICENSE at the pinned checkout → Apache-2.0 ✓

## 9. What I did NOT check

- No builds, no `dune`/`make` (forbidden by the ask); no corpus code executed (read-only).
- The sibling-language artifacts (`.abas/.cabol/.karda/.pascard`) were not reviewed; their
  LIMITATIONS sections were read only for cross-unit context.
- The V2 state-machine library's inline-datum storage and the plutus-ledger Address wire
  encoding inside HighestBid — lane-disclosed uncertainties (LIMITATIONS:52); I did not
  independently verify the library source; both are disclosed as uncertainties, not claimed as
  facts, so no honesty exposure.
- review-log.jsonl / coverage.jsonl reconciliation and translator self-report comparison are
  controller-owned steps after this review (bias control, plan §9) — not performed by me.
- Other w2-r1 dossiers in flight were not read; this verdict is independent.

## 10. Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — third
review-provider substitution of 2026-09-24 (CLAUDE.md). Reviewer-identity date 2026-09-22 per
dispatch; session executed 2026-09-26. I am not the authoring lane; I formed the verdict from
the artifact, the corpus source, the style authorities, and the rubric only.
