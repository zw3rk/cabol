# Senior review (W2 round 1) — CU-149-plutus-apps-use-case-sealed-bid-auction × cardalog

**VERDICT: ACCEPT** — zero blocking findings in any of the six rubric classes; the
artifact stands as-is. **a6_confirmed: true** (both limbs of rubric §5): every
locked-surface form the artifact uses is authority-sanctioned (fixture / LD-D3 /
CLG-08 / CLG-17 / CLG-19.3), and the route rejection is reproduced byte-for-byte by
my own run and logged in `VERIFICATION.md`. Because the pre-lock route rejects the
locked surface, the correct coverage state for the controller is
**accepted-pending-route** (A6), not plain `accepted`; `parse_clean_confirmed: false`.
Advisory observations O-1…O-4 below are non-blocking; none rises to a scored finding.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.clog`
  — 291 lines, sha256 `62a03fe1f1403f6d49bed0955ed61a7153d6b8b261b55acd55bf51faf43d490a`
  (my `shasum -a 256` run, this session) = the hash the ask records = the CU-149/cardalog
  `artifact_sha256` in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only grep).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs`
  — read **in full** this session (311 lines); sha256
  `db7c36638b779eafee5f79f582670ba1c2dbb327fa9c973344f2efa055b71319` (my run) = artifact
  header :6 = `SOURCE.md`:9 = the hash the ask records.
- **Companions audited as claims, credited as none:** `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` (all three read in full; every testable claim re-derived below).
  Bias control (plan §9): the translator's self-report is not in the repo and was not
  requested or reconstructed.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
- Review date pin per the ask: 2026-09-22; session executed 2026-09-26.
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1
  (campaign plan T-21). Reviewer is not the author lane (`w2-cu-0149-cardalog`).

## Class 1 — Fidelity (blocking): PASS

Full transition-by-transition trace of `auctionTransition` (source :170-240) against the
artifact and `LIMITATIONS.md` (cardalog section). Every policy-bearing element is either
translated in the artifact or recorded as a gap; no silent simplification found.

| Source element (line) | Disposition | Recorded at |
|---|---|---|
| PlaceBid once-per-bidder guard `notElem` (:179) | inexpressible; leg fail-closed, no clause | artifact :40-53, :178-180; LIMIT cardalog bullet 1 |
| PlaceBid fence `Interval.lessThan (apEndTime - 1)` (:180) | upper bound inexpressible | artifact :48-50; LIMIT bullet 1 |
| PlaceBid unchanged-value continuation (:182-186) | inexpressible | artifact :51-53; LIMIT bullet 1 |
| Reveal-from-Ongoing seal proof `sealBid bid \`elem\` bids` (:191) | inexpressible; clauseless carrier `reveal_seal_proven/1` | artifact :64-72, :252; LIMIT bullet 2 |
| Reveal fence `Interval.interval apEndTime apPayoutTime` (:192) | closed lower half spelled `From >= EndTime` (artifact :249-251); upper half gapped | artifact :55-63; LIMIT bullet 4 |
| Reveal deposit `stateValue <> valueOfBid bid` (:197) + AwaitingPayout continuation (:196) | inexpressible; same carrier | artifact :68-72; LIMIT bullet 3 |
| Payout-from-Ongoing fence `Interval.from apPayoutTime` (:203) | spelled `From >= PayoutTime` (artifact :267-269) | artifact :88-91 |
| Payout-from-Ongoing `mustPayToAddress apOwner apAsset` (:204) | inexpressible; carrier `owner_asset_refund_honoured/1` | artifact :92-96, :270; LIMIT bullet 6 |
| Reveal-from-Awaiting strictly-higher (:215), seal membership (:216), fence (:217), refund (:219), 3-way rebalance (:223) | all inexpressible; leg fail-closed, no clause | artifact :74-86; LIMIT bullet 5 |
| Payout-from-Awaiting fence (:229) | spelled `From >= PayoutTime` (artifact :287-289) | artifact :98-99 |
| Payout-from-Awaiting owner-paid-winning-bid (:230), winner-paid-asset (:231) | inexpressible; carrier `winner_settlement_honoured/1` | artifact :99-101, :290; LIMIT bullet 7 |
| `Finished` + `stateValue = mempty` (:207-208, :234-235), `isFinal` (:247-248) | recorded; `auction_state_finished/0` declared, never head-matched (verified: occurs only in comments) | artifact :101-103, :134-135 |
| `_ -> Nothing` fallthrough (:240) | ordinary clause failure (LD-D1): no PlaceBid clause, no reveal-from-awaiting clause, no Finished head | artifact :38, :84-86, :275-276 |
| `mkStateMachine Nothing` (:245) — no thread token in this contract | state-thread integrity untranslated, recorded | LIMIT bullet 8 ("Thread-token state-thread integrity (mkStateMachine 245) untranslated") |
| `AuctionParams` (:80-88, makeLift :90) | `auction_end_time/1` + `auction_payout_time/1` clauseless deployment relations; `apOwner`/`apAsset` no call site | artifact :105-116, :205-210; LIMIT bullet "Validator parameters (CLG-19.3)" |
| Datum/redeemer types + Constr order (SealedBid :93-99; RevealedBid :106-112; AuctionState :117-121 + :124; AuctionInput :131-136 + :138) | tags 0/1/2 in declaration order (artifact :221-223); datum constructors mirrored in imported module | artifact :19-25, :127-141, :175-180 |
| Off-chain surface (disclaimer :53-64; SecretArgument :66/:156-158/:289-293; endpoints/clients :277-310) | out of scope, recorded | artifact :143-148; LIMIT off-chain bullet |

Spelled-fence correctness: plutus `Interval.interval a b` is closed at both ends and
`Interval.from a` is closed-below, so the inclusive `From >= …` family is the right
spelling (CLG-16 inclusive chain; CU-112 `.clog:92-93` r1-ACCEPT precedent — I re-read
those lines this session: `tx_validity_start(TxInfo, From),` / `From >= Deadline.`).
Mode/grounding order is CLG-07-correct in all three clauses (`From` produced by
`tx_validity_start/2`, the bound produced by the deployment relation, then one `>=`).
Structural acceptance analysis of the shipped text: clause 1 (artifact :241-252) always
fails at clauseless `auction_end_time/1`/`reveal_seal_proven/1`; clause 2 (:259-270) and
clause 3 (:277-290) likewise at clauseless `auction_payout_time/1` + their carriers;
PlaceBid and reveal-from-AwaitingPayout match no clause at all. Net acceptance = reject-all,
strictly stronger than the source — exactly as the header (:150-154) and LIMITATIONS
(net-relation sentence) claim. CLG-17 rung-(b) posture with spelled rung-(a) prefixes is
the sanctioned composition (CU-123's accepted `payout_settlement_honoured/1` carrier —
verified at CU-123 `.clog:60-62,147-150` — is the same pattern).

Purpose: spending only, never swapped. Verified against the source: the module defines
exactly one on-chain script, the state-machine spending validator (`SM.mkValidator` :252,
`V2.ValidatorType AuctionMachine` :251, `mkTypedValidatorParam` :256-259). My greps of the
source this session: `grep -in 'mint'` → no matches; `grep -in 'sign\|mustBeSigned'` → only
:144 (`-- sign byte in little-endian order`, the packInteger comment). The header's two
grep claims (:33-35, :118-120) are exactly true.

## Class 2 — Surface legality (blocking): PASS

Complete form inventory of the artifact body (:168-290), each form checked against
sanction:

- `:- module(cu149_plutus_apps_use_case_sealed_bid_auction, [sealed_bid_auction_spend/1]).`
  (:168), `:- use_module(cardano_plutus_v3).` (:169), `:- use_module(sealed_bid_auction_state_v1).`
  (:170), `:- plutus(v3).` (:172), `:- export_validator(sealed_bid_auction_spend/1).` (:173)
  — the locked fixture skeleton (`test/family/locked_fc01/family_vesting_claim.clog:1-6`;
  CLG-02). Module name lowercase snake (CLG-14).
- No `:- traversal_bound/2` — correctly omitted: the artifact calls no `tx_signer/2`
  (the source has no signature check; verified above), and an unused bound is a located
  error (LD-D2: "Unknown, duplicate, unused, or contradictory bounds are located errors" —
  re-read in the authority this session). Recorded at artifact :118-125.
- LD-D3 directive declarations `:- predicate/1`, `:- argument/4`, `:- determinism/2`
  (:190-219) — authority-sanctioned supplemental forms (LD-D3 body re-read this session:
  "Use Prolog-shaped directives. Do not import Mercury declaration syntax"; CLG-12).
  Modes/determinism match LD-D3's own examples: tag tests `in`/`semidet`, selectors and
  producers `out`/`semidet`; the exported entry and imported relations are not re-declared
  (LD-D3: "A contract does not repeat them"). `tx_info`/`integer` type atoms are the LD-D3 /
  pre-lock FC05 vocabulary (same as accepted CU-019).
- Tag facts + dispatch clauses over `tx_redeemer_constr/1` (:221-231) — the FC05 idiom
  verbatim (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`;
  CLG-08 DO). Redeemer-payload heads are NOT used (CLG-15 gap respected); the policy heads
  ignore the redeemer via `_Redeemer` exactly like the fixture (:13).
- Nested schema-checked heads `script_context/3` / `spending_script/2` / `just/1` /
  `auction_state_ongoing/1` / `auction_state_awaiting_payout/2` with nested
  `revealed_bid/2` (:241-247, :259-265, :277-285) — fixture shape (:10-17; CLG-04);
  field order mirrors the source declarations (:118-119, :107-110). Named ignores
  `_TxOutRef`, `_Redeemer`, `_SealedBids`, `_WinningBid`, `_Winner` each occur once per
  head — no rebinding (CLG-05/LD-D1).
- `tx_validity_start/2` + single `>=` after grounding (:249-251, :267-269, :287-289) —
  fixture :19-20; CLG-07.
- Clauseless deployment relations (`auction_end_time/1`, `auction_payout_time/1`) and
  clauseless carriers (`reveal_seal_proven/1`, `owner_asset_refund_honoured/1`,
  `winner_settlement_honoured/1`) — CLG-19.3 disclosed-placeholder DO (CU-019 cardalog,
  accepted; verified: CU-019 `.clog:70-72` declares `factory_owner/1` clauseless) and
  CLG-17(b) fail-closed carriers (CU-123, accepted; verified `.clog:60-62`). No fabricated
  `pkh/1` literal, no unbound free atom — LD-D4's rejected forms absent.
- No cut, `->`, `;`, `once/1`, `findall/3`, negation, assert/retract, aggregates,
  comprehensions, dossier draft forms, or foreign-language spellings anywhere in the file
  (full read; CLG-08/CLG-11/CLG-15 DON'Ts). Percent comments only (CLG-01).
- The imported datum module `sealed_bid_auction_state_v1` exists nowhere as a product —
  exactly like the fixture's own `vesting_datum_v1` and `cardano_plutus_v3` (my `find`
  over the repo returned none of the three). This is the CLG-15 named-but-unbuilt schema
  row → A6 pending-route, disclosed at artifact :136-138 and LIMITATIONS. No pseudo-import:
  `use_module/1` of a named datum module is the fixture's own sanctioned pattern.

Route behavior is not the legality test (rubric §5): the route rejects the byte-locked
fixture itself with the same error class (my run below), so the artifact's rejection is
evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS (advisory O-2)

Reads like the canonical idiom: fixture skeleton (CLG-02), provenance block first
(CLG-01/A1), FC05 tag-dispatch (CLG-08), fixture-shaped heads with named ignores
(CLG-04/05), snake_case policy-descriptive names (CLG-14), CU-011 producer spelling
`out`/`semidet` for deployment relations (verified at CU-011 `.clog:141-146`; the
LIMITATIONS lane-uncertainty item 2 honestly flags the divergence from queued sibling
CU-135's `in`/`semidet`). Clause-body singleton `Action` in the policy clauses matches
the FC05 canonical shape (`dispatch.clog:22` has the same). No non-idiomatic-but-legal
construct found that a rewrite would improve; see O-2 for the one placement variance.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the artifact header, `SOURCE.md`, and `LIMITATIONS.md` was
re-derived this session:

- Both sha256s match the ask's recorded values (my `shasum -a 256` runs — artifact and
  source, above).
- Header grep claims: `mint` — nothing (my run); `sign/mustBeSigned` — only :144 (my run);
  constraint inventory "exactly mustValidateInTimeRange (181/193/203/218/229) plus
  mustPayToAddress (204/219/230/231)" — my greps returned exactly those five and four
  lines, nothing else.
- Line citations: spot-verified correct for AuctionParams :80-88/:82-85, makeLift :90,
  SealedBid :93-99, RevealedBid :106-112, AuctionState :117-121/:124, AuctionInput
  :131-136/:138, packInteger :145-150, hashInteger :152-154, sealBid :160-162, the five
  transition legs (:178-187, :190-199, :202-210, :214-225, :228-237), `_ -> Nothing` :240,
  isFinal :247-248, mkValidator :250-252, mkStateMachine :245, typedValidator :256-259,
  disclaimer :53-64, SecretArgument :66/:156-158/:289-293, endpoints :283-302, clients
  :277-310. One off-by-one: "empty continuation value, 209/235" (artifact :103) — the
  first `stateValue = mempty` is at source :208 (:209 is the closing brace); :235 is
  exact. Comment-citation slip only, not policy-bearing; recorded as O-1.
- Precedent citations: CU-112 `.clog:92-93` re-read — exact (`From >= Deadline.`);
  CU-019 clauseless `factory_owner/1` re-read (`.clog:70-72` + its LIMITATIONS LD-D3 note);
  CU-011 producer spelling re-read (`.clog:141-146`); CU-123 carrier re-read
  (`.clog:60-62,147-150`); CU-017 tag-fact-no-clause posture is the CLG-17 model in the
  style guide. CU-135 is a queued W2 sibling (its header says `lane: w2-cu-0135-cardalog`,
  `reviewer: queued`), and the LIMITATIONS flags the one divergence from it (in/out modes)
  as an uncertainty rather than asserting it — honest.
- No overstated fidelity: the artifact claims the strongest possible restriction
  (rejects everything the source accepts) and the claim is structurally true (class-1
  analysis). `LIMITATIONS.md` exists with 13 cardalog entries + 4 lane uncertainties (A10).
- `VERIFICATION.md` contains no fake data: its cardalog row reproduces exactly (class 6).

## Class 5 — License/provenance (blocking): PASS (advisories O-3, O-4)

A1 block complete and verified: unit-id (:1), corpus-row CC-0149 (:2), source-repo (:3),
pinned commit `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` (:4 = ask), source-path (:5 =
ask), source-sha256 (:6, my verification), license Apache-2.0 (:7 = ask's corpus row;
`LICENSE` at the pinned tree reads "Apache License / Version 2.0, January 2004" — my read;
no GPL/AGPL, A8 clean), purpose spending (:8, verified), base-commit (:9 = ask), date (:10),
lane (:11), reviewer (:12). `SOURCE.md` carries the same fields plus per-language sections.

Advisory, not findings (evidence in O-3/O-4): the header lane id `w2-cu-0149-cardalog`
vs `coverage.jsonl` `w2-cu-149-cardalog`, and header date `2026-09-24` vs `SOURCE.md`
`2026-09-26` — both are uniform conventions of this lane across the wave (see O-3);
the reviewer field's explanatory parenthetical after `queued` (see O-4). None fabricates
or misstates provenance; all substantive fields verify.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed TRUE

`VERIFICATION.md` cardalog section records command (`dune exec cardalog -- check <artifact>`,
executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. My own reproduction from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.clog:168:58-168:58: invalid character '['
EXIT=1
```

Byte-identical to `VERIFICATION.md`'s diagnostic and to `coverage.jsonl`'s recorded
diagnostic for this artifact. The span :168:58 is exactly the `module/2` export-list `[`
in the artifact (my count of line 168: `:- module(` = cols 1-10, the 45-char module name =
cols 11-55, `,` 56, ` ` 57, `[` 58) — i.e. the rejection is caused by the locked module
form, the HARNESS.md baseline scenario. Control run against the byte-locked fixture:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

Same error class, exit 1 — the pre-lock route rejects the locked surface itself, so the
artifact's rejection is A6 evidence, not a defect. Fixture integrity re-verified:
`shasum -a 256` → `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` =
`test/family/locked_fc01/manifest.json` entry.

**A6 determination (rubric §5):** (a) every locked-surface form used is sanctioned
(class-2 inventory: fixture skeleton, LD-D3 directives, FC05 dispatch, CLG-19.3
clauseless deployment relations, CLG-17(b) carriers, CLG-15 named-but-unbuilt schema
imports — all disclosed); (b) the parse failure is reproduced above and logged in
`VERIFICATION.md`. **a6_confirmed: true** → accepted-pending-route.

## Advisory observations (non-blocking; none a scored finding)

- **O-1 (comment citation slip):** artifact :103 cites "(empty continuation value,
  209/235)"; the first `stateValue = mempty` is at source :208 (:209 is the block's
  closing brace); :235 is exact. One line off in a header comment; the policy element
  itself is correctly recorded. If a future revise round touches this unit for any other
  reason, fix the citation to `208/235`.
- **O-2 (CLG-12 note placement):** CLG-12 asks that use of the LD-D3 directive forms be
  noted in `LIMITATIONS.md`. CU-149's `LIMITATIONS.md` does not carry the explicit note;
  the artifact header :159-160 carries exactly the CLG-12 substance ("LD-D3 Prolog-shaped
  directive forms (CLG-12: authority-sanctioned supplemental, not fixture-attested)").
  Accepted-sibling practice diverges both ways: CU-019/CU-135/CU-136/CU-138 carry the note
  in LIMITATIONS, while W1-accepted CU-006, CU-011, CU-012, CU-018, CU-023, CU-024, CU-037,
  CU-038, CU-047, CU-094, CU-097, CU-105, CU-111, CU-139, CU-148, CU-210 do not (my survey
  of all 45 `.clog` units using `:- predicate(` vs their LIMITATIONS text: 29 present /
  16 absent). The reviewer-disclosure purpose is served by the header; not blocking.
- **O-3 (lane-id padding + date stamp):** header `% lane: w2-cu-0149-cardalog` zero-pads
  where `coverage.jsonl` records `w2-cu-149-cardalog`; identical padding appears in
  W1-accepted CU-112 (`pilot-cu-0112-` vs `pilot-cu-112-`), CU-019, CU-011, CU-123 — the
  cardalog lane's campaign-long convention, accepted in every W1 review, normalized
  controller-side. Header `% date: 2026-09-24` is uniform across the W2 cardalog artifacts
  I checked (CU-149, CU-135, CU-136, CU-123, CU-011) while `SOURCE.md` and the coverage
  gate record 2026-09-26 (the W2 selection commit 45887376e and authoring commit 908fdbacc
  are both dated 2026-09-26; the lane stamp likely predates controller assembly). Bookkeeping
  for the controller to reconcile at integration; every substantive provenance field verifies.
- **O-4 (reviewer field):** `:12` reads `queued (a senior review is pending; you never
  self-accept)` rather than bare `queued` (CLG-19.1; sibling CU-135 carries bare `queued`).
  The value remains `queued` with an explanatory parenthetical — honest, no reviewer id
  fabricated, correct for an artifact not yet through a review round. Cosmetic.

## Checks run (all in this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → `62a03fe1…490a` = ask = coverage.jsonl.
2. `shasum -a 256 <corpus SealedBidAuction.hs>` → `db7c3663…1319` = ask = header :6 = SOURCE.md :9.
3. Read in full: the artifact (291 lines); the corpus source (311 lines); SOURCE.md;
   LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; sections/cardalog.md;
   test/family/locked_fc01/family_vesting_claim.clog; FC01 `claim.clog`; FC05
   `dispatch.clog`; FC06 `dispatch.clog`.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic
   `CLOG-LC2-E-PARSE … :168:58-168:58: invalid character '['` (byte-identical to
   VERIFICATION.md and coverage.jsonl).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…:1:33-1:33: invalid character '['` (route rejects the locked fixture itself).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…22ff5` =
   manifest.json entry.
7. Greps on the corpus source: `-i 'mint'` (no matches); `-i 'sign\|mustBeSigned'` (only
   :144); `mustValidateInTimeRange` (exactly :181,:193,:203,:218,:229); `mustPayToAddress`
   (exactly :204,:219,:230,:231).
8. Phase 8 authority (PHASE8-DESIGN-ACTIONS.html) text extraction: LD-D1/LD-D2/LD-D3/LD-D4
   bodies and the FC01 boundary/coverage statements re-read (LD-D2 unused-bound located
   error; LD-D3 directive sanction and "do not repeat imported relations").
9. Precedent spot-checks (read): CU-112 `.clog:88-96` (`From >= Deadline.` at :92-93);
   CU-019 `.clog:63-72` + its LIMITATIONS cardalog section; CU-011 `.clog:31-36,141-146`;
   CU-123 `.clog:60-62,147-150`; CU-135 `.clog` header (queued sibling, lane/date
   conventions).
10. Read-only ledger greps: coverage.jsonl CU-149/CU-135 cardalog rows (lane ids, recorded
    diagnostic, artifact sha) and lane-id comparison for CU-112/CU-019/CU-123/CU-011.
11. Directive-note survey across all 45 units whose `.clog` uses `:- predicate(`:
    29 LIMITATIONS-present / 16 absent (CU-149 absent; header :159-160 discloses).
12. `find` for `sealed_bid_auction_state_v1`, `vesting_datum_v1`, `cardano_plutus_v3`
    product files: none exist (CLG-15 named-but-unbuilt row confirmed).
13. License: read `LICENSE` at the pinned corpus tree — Apache License 2.0.
14. `git log` on the artifact path and wave commits (read-only): artifact first committed in
    908fdbacc (2026-09-26, W2 authoring); W2 selection 45887376e (2026-09-26).

## What I did NOT check

- I did not execute or compile any corpus code (hard law; the Haskell source was read only).
- I did not run `dune build`/`make` (prohibited); the prebuilt `_build/install/default/bin/cardalog`
  (symlink dated Sep 13) was used as-is.
- I did not verify plutus `unstableMakeIsData` constructor numbering by compiling the source;
  the declaration-order tags (PlaceBid/RevealBid/Payout = 0/1/2; Ongoing/AwaitingPayout/Finished
  = 0/1/2) rest on the standard convention, disclosed as lane uncertainty 4 in LIMITATIONS —
  consistent with the accepted-sibling convention (CU-135/136/138 per its text).
- I did not review the four sibling-language artifacts of this unit (out of scope: one
  artifact, cardalog only).
- I did not run any route other than `cardalog check` (the named gate), and did not test
  `cardalog plan`/`compile` (not the ask's check; pre-lock route).
- The true wall-clock authoring date (header 2026-09-24 vs controller docs 2026-09-26) is
  not resolvable from repo evidence alone; recorded as O-3 for controller reconciliation.
