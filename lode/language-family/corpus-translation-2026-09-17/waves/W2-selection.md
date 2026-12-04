# W2 wave selection (T-19)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Date: 2026-09-26. Branch context: controller main worktree
`/Users/angerman/Projects/zw3rk/cabol`; selection-only ask — no git commands,
no builds; the sole write is this file.

Selected from `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (158 selected
units). Every pick was cross-checked against `catalogue-map.jsonl`: each of the
24 contract_ids below maps to exactly one `selected` catalogue row (row
contract_ids CC-0006, CC-0007, CC-0008, CC-0011, CC-0012, CC-0018, CC-0023,
CC-0024, CC-0033, CC-0047, CC-0094, CC-0097, CC-0105, CC-0106, CC-0123,
CC-0135, CC-0136, CC-0138, CC-0139, CC-0149, CC-0152, CC-0205, CC-0210,
CC-0212). CC-0215's `excluded-duplicate-of-CC-0211` map row does not touch any
pick.

Law applied:

- Plan §4 selection gates (complete-source; license recorded; on-chain;
  expressible) + plan §4.5 wave ladder: **W2 = stateful spending — escrow,
  auctions (bid/withdraw/settle), crowdfunding (contribution/refund),
  marketplaces (list/purchase), payment channels, vaults with
  deposit/withdraw state machines, HTLC-adjacent stateful contracts**;
  Stage 2 T-19 records the wave in `waves/W2-selection.md` (this file).
- Prior-wave exclusion: the 10 W0 pilot units (`CU-005-`, `CU-017-`,
  `CU-019-`, `CU-029-`, `CU-032-`, `CU-041-`, `CU-084-`, `CU-112-`,
  `CU-148-`, `CU-201-`) and the 24 W1 units (`CU-001-`, `CU-021-`, `CU-022-`,
  `CU-025-`, `CU-026-`, `CU-030-`, `CU-031-`, `CU-037-`, `CU-038-`, `CU-039-`,
  `CU-040-`, `CU-042-`, `CU-061-`, `CU-086-`, `CU-089-`, `CU-111-`, `CU-117-`,
  `CU-144-`, `CU-154-`, `CU-164-`, `CU-204-`, `CU-207-`, `CU-208-`, `CU-211-`)
  are already translated and are excluded. CU-005 (pilot auction, Aiken) is
  the one W2-tagged row lost this way; its Scalus twin CU-006 carries the
  auction family.
- Hard bias: non-empty `source_sha256` (24/24; the three no-hash rows
  CC-0081, CC-0165, CC-0237 are excluded as always); `completeness:
  complete-source` (24/24); license recorded — MIT ×12, Apache-2.0 ×11,
  BSD-3-Clause ×1. No `unknown`-license rows were needed.
- Wave-field preference: rows tagged `W2` (22/24). Two picks are
  `W0-candidate` rows whose category is the named W2 ladder category and are
  justified per-unit below (CU-018, CU-139 — both escrow; W1 precedent kept
  eight such category-clear rows). CU-005 aside, no pilot/W1-excluded row was
  reused.
- Core-target preference: multi-redeemer state machines over single-arm
  validators — 24/24 picks have ≥2 redeemer/action arms, and 14 carry a datum
  that provably changes between arms (see ladder table).
- Spread floors: ≥6 escrow/conditional-payment (6 primary); ≥4 auction (4);
  ≥3 crowdfunding (4); ≥3 marketplace/payment-split-with-state (3 primary,
  plus CU-205 as a 90/10 payment-split-with-state overlap).

## Selected units

Source paths are `repo :: path` at the pinned commits in `units.jsonl`
(`cardano-foundation/cardano-templates` @ `cbc86fc5…`, `IntersectMBO/plutus-apps`
@ `dbafa0ff…`, `IntersectMBO/plinth-template` @ `af68a89b…`, `OpShin/opshin` @
`87081774…`, `MeshJS/mesh` @ `bb18f613…`, `jpg-store/contracts-v3` @
`de7365cb…`, `lley154/helios-examples` @ `186166e1…`,
`PiotrNap/escrow-smart-contract` @ `e037ac7e…`, `HarmonicLabs/pebble` @
`9f1ee2ed…`). Work orders must pin `repo@commit + path + source_sha256` per
`units.jsonl`. Multi-script rows marked "split at wave selection" in their
notes name their canonical main source here; the split directive is carried
into the work order.

| # | unit_id | title | category | license | source | rationale | complexity |
|---|---------|-------|----------|---------|--------|-----------|------------|
| 1 | `CU-006-cardano-foundation-template-auction-scal` | Cardano Foundation template — Auction (Scalus) | Auction | MIT | cardano-foundation/cardano-templates :: auction/fullstack/scalus/Auction.scala | Scalus auction with BID/WITHDRAW/END arms and highest-bidder datum transition — the wave's canonical bid/withdraw/settle machine; twin of pilot-excluded CU-005. Work order picks the onchain/scalus AuctionValidator as canonical and records Auction.scala/UnfixedAuction.scala as variants. | medium |
| 2 | `CU-007-cardano-foundation-template-bet-aiken` | Cardano Foundation template — Bet (Aiken) | Bet / wager | MIT | cardano-foundation/cardano-templates :: bet/onchain/aiken/validators/bet.ak | Two-player create/join/settle wager with a minted bet token travelling with the UTxO; the "oracle" is a named signer announcing the winner — stateful spending, not W5. | medium |
| 3 | `CU-008-cardano-foundation-template-bet-scalus` | Cardano Foundation template — Bet (Scalus) | Bet / wager | MIT | cardano-foundation/cardano-templates :: bet/fullstack/scalus/BettingValidator.scala | Scalus twin of #2 — deliberate same-state-machine/cross-language pair (W0/W1 precedent): identical create/join/settle lifecycle from a second source language. | medium |
| 4 | `CU-011-cardano-foundation-template-crowdfund-ai` | Cardano Foundation template — Crowdfund (Aiken) | Crowdfunding | MIT | cardano-foundation/cardano-templates :: crowdfund/onchain/aiken/validators/crowdfund.ak | All-or-nothing crowdfund: donate/withdraw/reclaim arms over a per-donor contribution ledger in datum (Pairs<pkh,Int>) — the contribution/refund rung with real ledger mutation. | medium |
| 5 | `CU-012-cardano-foundation-template-crowdfund-sc` | Cardano Foundation template — Crowdfund (Scalus) | Crowdfunding | MIT | cardano-foundation/cardano-templates :: crowdfund/fullstack/scalus/Crowdfunding.scala | Scalus twin of #4 (4 @Compile validator blocks); same-policy/cross-language pair on the contribution-ledger machine. Off-chain CrowdfundingEndpoints.scala is not translated. | medium |
| 6 | `CU-018-cardano-foundation-template-escrow-scalu` | Cardano Foundation template — Escrow (Scalus) | Escrow | MIT | cardano-foundation/cardano-templates :: escrow/fullstack/scalus/EscrowValidator.scala | Minimal lovelace escrow: Config datum with deposit/claim/refund arms — the clean deposit/claim/refund rung at minimum size, and the calibration candidate. Non-W2 tag justified: escrow is the named W2 ladder category; row note is "pilot-suitable" only in size, not in policy family. | simple |
| 7 | `CU-023-cardano-foundation-template-lottery-aike` | Cardano Foundation template — Lottery (Aiken) | Lottery | MIT | cardano-foundation/cardano-templates :: lottery/onchain/aiken/validators/lottery.ak | Commit-reveal lottery (Reveal1/Reveal2/Settle/Timeout) — the HTLC-adjacent hash-commit state machine of the wave; multi-script split names lottery.ak as main, lottery_creator.ak policy recorded as variant. | medium |
| 8 | `CU-024-cardano-foundation-template-lottery-scal` | Cardano Foundation template — Lottery (Scalus) | Lottery | MIT | cardano-foundation/cardano-templates :: lottery/fullstack/scalus/LotteryValidator.scala | Scalus twin of #7: single @Compile validator with a LotteryState enum state machine (commit/reveal/settle/timeout) — cross-language contrast of state-enum modeling vs Aiken's datum/redeemer arms. | medium |
| 9 | `CU-033-cardano-foundation-template-storage-aike` | Cardano Foundation template — Storage (Aiken) | Data / state | MIT | cardano-foundation/cardano-templates :: storage/onchain/aiken/validators/storage.ak | Linked-list on-chain storage: spend validator (18 lines) + beacon mint policy (77 lines) + lib — datum-linked state threading across arms; multi-script split names storage.ak as main. | medium |
| 10 | `CU-047-jpg-store-contracts-v3` | JPG Store contracts v3 | Marketplace / NFT | Apache-2.0 | jpg-store/contracts-v3 :: validators/ask.ak | Production-grade marketplace ask/bid escrow (19KB lib/jpg/utils.ak) — the wave's hard real-world list/purchase anchor; NFT-mint aspects secondary per row note. | hard |
| 11 | `CU-094-mesh-marketplace` | Mesh marketplace | Marketplace | Apache-2.0 | MeshJS/mesh :: packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak | Seller/price listing with Buy/Close redeemers and a fee_percentage_basis_point parameter — the list/purchase rung with fee accounting; vodka_* helpers absent from snapshot (gap-recorded at work-order time). | simple |
| 12 | `CU-097-mesh-swap` | Mesh swap | Peer-to-peer swap | Apache-2.0 | MeshJS/mesh :: packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak | SwapDatum{initiator, to_provide, to_receive} with Cancel/Swap arms — conditional-payment escrow rung; v2 chosen over v1/double-satisfaction variants. | simple |
| 13 | `CU-105-opshin-example-marketplace` | OpShin example — Marketplace | Marketplace | MIT | OpShin/opshin :: examples/smart_contracts/marketplace.py | Listing{price, vendor, owner} datum with Buy/Unlist arms; check_paid scans outputs for vendor payment — Python-source list/purchase with explicit output-matching. | simple |
| 14 | `CU-106-opshin-example-micropayments` | OpShin example — Micropayments | Micropayment channel / repeated payment | MIT | OpShin/opshin :: examples/smart_contracts/micropayments.py | PaymentChannel{balance_alice, balance_bob, nonces} with off-chain signed settlement — the wave's payment-channel rung (balance state + signature settlement); educational-only caveat carried to fidelity notes. | medium |
| 15 | `CU-123-plinth-template-auction` | Plinth template auction | Auction | Apache-2.0 | IntersectMBO/plinth-template :: template/src/AuctionValidator.hs | Plinth V3 auction (seller pkh, min bid, close deadline, highest-bid payout) + AuctionMintingPolicy.hs — Haskell-language bid/settle machine on a current PlutusTx target; multi-script split names AuctionValidator.hs as main. | medium |
| 16 | `CU-135-plutus-apps-use-case-auction` | plutus-apps use case — Auction | Auction | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/Auction.hs | Thread-token auction state machine (Bidding → payout to seller/high bidder) — datum+thread-token continuity between arms; historical PAB-era status treated as model reference, not deployment target. | medium |
| 17 | `CU-136-plutus-apps-use-case-crowdfunding` | plutus-apps use case — Crowdfunding | Crowdfunding | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs | Campaign (deadline, target, collection window) with Track/Collect/Refund actions over a contribution Map<pkh,Integer> — Haskell-source contribution/refund with map/list iteration demands. | medium |
| 18 | `CU-138-plutus-apps-use-case-escrow` | plutus-apps use case — Escrow | Escrow | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/Escrow.hs | Pay targets list atomically before escrowDeadline / contributor Claim / Refund — the richest Haskell escrow (list-of-targets value accounting); pairs with #19 for the simple/full escrow contrast. | medium |
| 19 | `CU-139-plutus-apps-use-case-simple-escrow` | plutus-apps use case — Simple escrow | Escrow | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs | Pay(amount, payee, deadline) → Claim (before deadline) / Refund (after) with sig + time-range checks — minimal Haskell escrow; cross-stack comparison twin of #6 (Scalus), per its row note. Non-W2 tag justified as #6. | simple |
| 20 | `CU-149-plutus-apps-use-case-sealed-bid-auction` | plutus-apps use case — Sealed-bid auction | Auction | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs | Bid (sha-hashed sealed bid + deposit) → Reveal (hash check, highest wins) → Payout — the wave's hardest auction: three phases, bidding/deadline windows, hash-commit state; HTLC-adjacent. | hard |
| 21 | `CU-152-plutus-apps-use-case-token-account` | plutus-apps use case — Token account | Token account / custody | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs | Script-managed account: deposit/withdraw gated by account state + thread token — the vault-with-deposit/withdraw-state-machine rung; W2 stateful custody per row note (not W1). | medium |
| 22 | `CU-205-donation` | Donation | Donation / crowdfunding | MIT | lley154/helios-examples :: donation/contracts/donation.hl | 77-line Helios donation-split (Spend/Refund arms, merchant/donor 90/10) — crowdfunding/conditional-payment rung in a fifth source language; hardcoded pkh constants and fragile head-of-output checks carried to fidelity notes. | simple |
| 23 | `CU-210-helios-escrow` | Helios escrow | Escrow | BSD-3-Clause | PiotrNap/escrow-smart-contract :: src/Escrow/helios/EscrowContract.hl | Helios escrow with Cancel/Complete/Recycle arms and treasury fee logic — the multi-arm escrow rung in Helios; multi-language row split names the Helios implementation as canonical main source per catalogue. Hardcoded treasury/MPH constants flagged. | medium |
| 24 | `CU-212-pebble-two-party-escrow` | Pebble two-party escrow | Escrow | Apache-2.0 | HarmonicLabs/pebble :: examples/two-party-escrow/src/index.pebble | Parameterized buyer/seller two-party escrow in Pebble — sixth source language; row note "simple and complete, near pilot-suitable, kept at W2 because escrow is the named W2 ladder category". | simple |

## Ladder coverage (W2 = stateful spending)

| W2 rung | Floor | Satisfied by (primary) | Also touched by |
|---|---|---|---|
| Escrow / conditional-payment | ≥6 | **CU-018** (deposit/claim/refund), **CU-138** (multi-target atomic pay/claim/refund), **CU-139** (single-target claim/refund), **CU-210** (cancel/complete/recycle), **CU-212** (two-party approve/abort), **CU-097** (swap/cancel escrow) | CU-047 (ask/bid escrow), CU-205 (donation split/refund), CU-056-family swap shape represented via CU-097/CU-151 contrast |
| Auction (bid/withdraw/settle) | ≥4 | **CU-006** (BID/WITHDRAW/END), **CU-123** (bid/close + payout), **CU-135** (thread-token Bidding→payout), **CU-149** (sealed Bid→Reveal→Payout) | — |
| Crowdfunding (contribution/refund) | ≥3 | **CU-011**, **CU-012** (donate/withdraw/reclaim over per-donor ledger), **CU-136** (Track/Collect/Refund over contribution Map), **CU-205** (donate/refund split) | — |
| Marketplace / payment-split-with-state | ≥3 | **CU-047** (ask/bid escrow), **CU-094** (Buy/Close + fee), **CU-105** (Buy/Unlist + paid-check); **CU-205** doubles as a 90/10 payment-split-with-state | CU-097 (P2P swap listing) |
| Payment channel | judgment | **CU-106** (signed dual-balance channel + nonce settlement) | — |
| Vault with deposit/withdraw state machine | judgment | **CU-152** (account state + thread-token deposit/withdraw) | — |
| HTLC-adjacent stateful (hash-commit) | judgment | **CU-023**, **CU-024** (commit-reveal Reveal/Settle/Timeout), **CU-149** (sealed-bid hash + reveal) | — |
| Datum-transition state (remainder) | judgment | **CU-033** (linked-list datum threading), **CU-007**, **CU-008** (create→join→settle token+datum lifecycle) | — |

State-transition accounting: 14/24 picks carry a datum that changes between
arms — CU-006 (highest bidder), CU-011/CU-012 (contribution ledger), CU-023/
CU-024 (lottery state), CU-033 (list linkage), CU-007/CU-008 (bet stage),
CU-106 (balances + nonce), CU-135 (thread token + bid), CU-136 (contribution
map + window), CU-149 (sealed → revealed → payout), CU-152 (account balance +
thread token). The remainder enforce multi-arm conditional payment over a
fixed datum (CU-018, CU-094, CU-097, CU-105, CU-138, CU-139, CU-205, CU-210,
CU-212, CU-047, CU-123) — still multi-redeemer, per the core-target rule.

## Calibration candidate (SMOKE-like, first dispatched lane set)

**`CU-018-cardano-foundation-template-escrow-scalu`** — Cardano Foundation
template — Escrow (Scalus).

Why: the simplest unit of the 24 — a minimal lovelace escrow with one Config
datum and the three canonical stateful-spending arms (deposit / claim /
refund), i.e. the same policy family the wave exists to teach, at minimum
size, from a clean parameterized source (no hardcoded constants). It is
`complete-source` with a non-empty `source_sha256` and a recorded MIT license.
Runner-ups rejected: CU-205 is smaller in spirit but embeds hardcoded pkh
constants (every language translation must copy opaque constants — a bad
calibration variable); CU-212 is equally simple but its Pebble source is an
exotic sixth-language probe, wrong for baseline calibration; CU-105/CU-094
add output-scan/fee accounting beyond the minimal shape.

## Excluded notables

- **Pilot/W1 exclusions (law, 34):** CU-005, CU-017, CU-019, CU-029, CU-032,
  CU-041, CU-084, CU-112, CU-148, CU-201 (pilot); CU-001, CU-021, CU-022,
  CU-025, CU-026, CU-030, CU-031, CU-037, CU-038, CU-039, CU-040, CU-042,
  CU-061, CU-086, CU-089, CU-111, CU-117, CU-144, CU-154, CU-164, CU-204,
  CU-207, CU-208, CU-211 (W1). CU-005 is the only W2-tagged loss (pilot
  auction); its Scalus twin CU-006 is picked. The W1 payment-splitter twins
  (CU-025/CU-026) were static-payout W1, not payment-split-with-state.
- **W2-tagged rows not picked (10):**
  - CU-034 (storage Scalus): third twin of an already-picked pair family;
    CU-033 carries the linked-list mechanism — keep as a later top-up twin.
  - CU-054 (masumi payment service): genuine vested-payment escrow, but the
    payment-v2 main path is ~82KB — heavier than the wave's hard budget once
    CU-047 (19KB lib) is already the production anchor; strong W2 top-up or
    W4 candidate.
  - CU-056 (cardano-swaps): row note itself says "borderline W4"; two-way
    swap escrow mechanics largely covered by CU-097 + CU-138 shapes here.
  - CU-091 (mesh content ownership): registry state is W2-fitting, but the
    validators import vodka_*/content_ownership libs absent from the whole
    snapshot — helper semantics would have to be inferred at scale; deferred.
  - CU-107 (opshin NFT marketplace): Buy/Cancel semantics near-duplicate the
    picked CU-105 in the same repo/language; row note itself allows sliding
    to W3 (NFT-denominated value).
  - CU-132 (cardano-options-catalyst): W2 tag but options/derivatives policy
    with mint-side token-name derivation — W3/W4 flavor; keep for a later
    wave.
  - CU-140 (plutus-apps Future): row note: "W2 chosen, W4 adjacency
    (financial state machine) noted" — outranked by the four named families;
    W4 candidate.
  - CU-151 (plutus-apps Swap): historical/archived legacy Plinth; swap
    escrow shape already carried by CU-097 (Aiken) + CU-138 (Haskell);
    eighth-IntersectMBO redundancy not worth a slot.
  - CU-158 (plutarch crowdfunding): real contribution/refund machine, but
    2,439-line monolithic validator ("expect the heaviest W2 translation in
    this wave" per row note) — too heavy for the 24; prime W2 top-up or W4
    anchor.
  - CU-209 (cardano-property-marketplace): ≥8 embedded Helios validators in
    JS files with duplicate vendored web assets — a carve-out project, not a
    unit.
- **Promoted-2026-09-23 rows whose row notes name W2 (2):** CU-062
  (payment-subscription — multi-validator + registry mint policy; registry
  mint is W3-adjacent; qualified but outranked), CU-163 (plinth-plutarch
  crowdfund — BSD-3-Clause recorded via the promotion; a fourth Plutarch/
  Plinth crowdfund would duplicate CU-136's rung; keep as twin option for a
  later top-up).
- **W4-tagged state-machine rows left to their wave (5):** CU-087 (UTxO
  indexer, W2-adjacent per note but indexed-state bookkeeping is the W4
  rung), CU-141/CU-142 (game state machines), CU-145 (multisig state
  machine), CU-146 (ping-pong) — the Plutus `StateMachine`-framework rows
  stay with W4 per the ladder, despite being multi-redeemer.

## Selection properties

- Units: 24 exactly. `complete-source`: 24/24. Non-empty `source_sha256`:
  24/24 (CC-0081, CC-0165, CC-0237 excluded as always).
- Licenses: MIT ×12, Apache-2.0 ×11, BSD-3-Clause ×1. No unknown-license
  rows; no promotion-record dependencies.
- Wave field: `W2` ×22; `W0-candidate` ×2 (CU-018, CU-139 — both escrow, the
  named W2 ladder category, justified per-unit). Pilot/W1-excluded rows: 0
  (CU-005 excluded; not picked).
- Family floors: escrow/conditional-payment 6 (floor 6); auction 4 (floor 4);
  crowdfunding 4 (floor 3); marketplace/payment-split-with-state 3 + CU-205
  overlap (floor 3); remainder: payment channel ×1, vault ×1, HTLC-adjacent
  ×3, datum-state ×3, wager ×2.
- Complexity guess: simple ×7, medium ×15, hard ×2 (CU-047, CU-149 — one
  production marketplace anchor, one three-phase hash-commit auction).
- Origin spread: 8 pinned repos / 6 source languages —
  `cardano-foundation/cardano-templates` ×9 (Aiken ×4 / Scalus ×5 — twin
  pairs are deliberate same-state-machine cross-language probes, W0/W1
  precedent), `IntersectMBO/plutus-apps` ×6 + `IntersectMBO/plinth-template`
  ×1, `MeshJS/mesh` ×2, `OpShin/opshin` ×2, `jpg-store/contracts-v3` ×1,
  `lley154/helios-examples` ×1, `PiotrNap/escrow-smart-contract` ×1,
  `HarmonicLabs/pebble` ×1. Source languages: Aiken ×7, Scalus ×5,
  Haskell/Plinth ×7, Python/OpShin ×2, Helios ×2, Pebble ×1. Every unit is
  translated into all five family languages regardless of origin.
- Multi-script rows needing a split directive at work-order time: CU-006
  (canonical: onchain/scalus AuctionValidator per row note), CU-023
  (lottery.ak main), CU-033 (storage.ak main), CU-123 (AuctionValidator.hs
  main), CU-210 (Helios main per catalogue).
- Provenance caveat (as W0/W1): unit facts are taken from `units.jsonl` /
  `catalogue-map.jsonl` as recorded at T-07; source bytes were not re-hashed
  in this ask. Artifact work orders must pin `repo@commit + path +
  source_sha256` per `units.jsonl`.
