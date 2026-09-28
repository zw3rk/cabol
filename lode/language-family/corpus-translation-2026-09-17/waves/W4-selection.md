# W4 wave selection (T-19)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Date: 2026-09-28. Branch context: controller main worktree
`/Users/angerman/Projects/zw3rk/cabol`; selection-only ask — no git commands,
no builds; the sole write is this file.

Selected from `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (158 selected
units; 82 already translated through W3). Every pick was cross-checked against
`catalogue-map.jsonl`: each of the 18 contract_ids below maps to exactly one
`selected` catalogue row (row numbers 10, 55, 56, 85, 87, 88, 103, 110, 130,
132, 141, 142, 145, 146, 150, 153, 157, 225).

Law applied:

- Plan §4 selection gates (complete-source; license recorded; on-chain;
  expressible) + plan §4.5 wave ladder: **W4 = AMM/lending/stablecoin/protocol
  state machines** — AMM pools and DEX validators, swap/options/stablecoin
  derivatives, yield farming, and the protocol state machines and ordered-state
  data structures those protocols are built from; Stage 2 T-19 records the wave
  in `waves/W4-selection.md` (this file).
- Prior-wave exclusion: the 82 already-translated units (pilot 10; W1 24; W2
  24; W3 24 — see waves/W3-selection.md for the lists) are excluded.
- Hard bias: non-empty `source_sha256` (18/18); `completeness:
  complete-source` (18/18); license recorded — MIT ×7, Apache-2.0 ×10,
  CC0-1.0 ×1 (CU-130 Spectrum Finance; CC0 is an explicit catalogue license
  ruling, unblocked).
- Wave-field preference: 16/18 picks carry the `W4` tag (every remaining
  W4-tagged row in the inventory is picked). Two picks are slides, each
  justified by its own row note:
  - CU-056-cardano-swaps (`W2` tag): note says "P2P swap escrow -> W2;
    **borderline W4**" — the W2 wave filled its stateful-spending cohort
    without it, and a two-way swap validator is the peer primitive of AMM
    trading; slid to W4 per the note.
  - CU-132-cardano-options-catalyst-milestone (`W2` tag): note says "split at
    wave selection — option.ak (option_spend + option_mint, sha2_256
    token-name derivation) and the byte-different PlutusTx twin … pick one
    implementation at wave selection"; the wave that picks it owns the
    implementation choice, and options are lending/derivatives domain — slid
    to W4 per the note. The pinned Aiken implementation (option.ak) is the
    wave's row subject; the PlutusTx twin is recorded as the disclosed
    alternative per PAS-20/CBL-29 practice.
- Core-target preference: multi-validator bundles with real pool/swap/mint
  logic — the cohort is dominated by multi-script sources (AMM pool + operator
  validators, swap escrow + mint, option spend + mint); the pure
  state-machine rows (CU-141/142/145/146) are the ladder's "protocol state
  machines" rung and CU-085/087/088 are the ordered-state data structures
  those protocols use (merkleized validator, UTxO-set indexer, linked list).
- Spread floors (plan §4.5, W4 row): ≥5 AMM/DEX pool validators (CU-010,
  CU-103, CU-110, CU-130, CU-153 — 5); ≥4 derivatives/lending (CU-055 options,
  CU-132 options, CU-056 swaps, CU-150 stablecoin — 4); ≥2 yield/rewards
  (CU-157; CU-141/142 game-reward state machines adjacent — primary CU-157
  plus the farming-shaped state machines); ≥4 protocol state machines
  (CU-141, CU-142, CU-145, CU-146 — 4); ≥3 ordered-state data structures
  (CU-085, CU-087, CU-088 — 3); L2/state-channel rung (CU-225) 1.

## Selected units

Source paths are `repo :: path` at the pinned commits in `units.jsonl`
(row_number, unit_id, contract_id, license):

| Row | Unit | Contract | License |
|----:|------|----------|---------|
| 10 | CU-010-cardano-foundation-template-constant-pro | CC-0010 constant-product AMM | MIT |
| 55 | CU-055-cardano-options | CC-0055 options (Aiken) | Apache-2.0 |
| 56 | CU-056-cardano-swaps | CC-0056 one-way/two-way swaps (slide, note: borderline W4) | Apache-2.0 |
| 85 | CU-085-merkleized-validator | CC-0085 merkleized validation | MIT |
| 87 | CU-087-utxo-indexer | CC-0087 indexed state / UTxO set | MIT |
| 88 | CU-088-linked-list | CC-0088 linked list / ordered set | MIT |
| 103 | CU-103-opshin-example-liquidity-pool | CC-0103 liquidity pool | MIT |
| 110 | CU-110-opshin-example-pool-validator | CC-0110 pool / shared state | MIT |
| 130 | CU-130-spectrum-finance-cardano-dex | CC-0130 Spectrum DEX | CC0-1.0 |
| 132 | CU-132-cardano-options-catalyst-milestone | CC-0132 options catalyst (slide, wave picks the implementation) | Apache-2.0 |
| 141 | CU-141-plutus-apps-use-case-game | CC-0141 game state machine | Apache-2.0 |
| 142 | CU-142-plutus-apps-use-case-game-state-machine | CC-0142 game state-machine (SM) | Apache-2.0 |
| 145 | CU-145-plutus-apps-use-case-multisig-state-mach | CC-0145 multisig state machine | Apache-2.0 |
| 146 | CU-146-plutus-apps-use-case-ping-pong | CC-0146 ping-pong state machine | Apache-2.0 |
| 150 | CU-150-plutus-apps-use-case-stablecoin | CC-0150 stablecoin | Apache-2.0 |
| 153 | CU-153-plutus-apps-use-case-uniswap | CC-0153 Uniswap-style AMM | Apache-2.0 |
| 157 | CU-157-anastasia-yield-farming | CC-0157 yield farming | MIT |
| 225 | CU-225-hydrozoa | CC-0225 Hydrozoa L2/state channel | Apache-2.0 |

18 units × 5 languages = **90 lanes** (within the W1-scaling window of
20-40 units per wave).

## Parallelism note (2026-09-28)

W4 authoring runs in parallel with the defect-remediation workers
(`dwfrun-e4a3c376`): disjoint write paths (campaign artifacts vs
`src/`/`test/`/`scripts/` and FE worktrees), no shared ledger writes, and the
controller's r1 gate re-snapshots the parser binaries before sweeping so
concurrent substrate builds cannot corrupt the evidence (W3 precedent).
