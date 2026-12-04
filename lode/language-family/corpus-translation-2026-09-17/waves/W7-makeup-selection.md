# W7 makeup-wave selection (T-19)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Date: 2026-09-30 (post-acceptance follow-up wave; the close package was accepted with W7
sanctioned the same day — STATUS Stage 11).

Selected 27 units — the campaign's entire open-obligation set:

- **15 T-28 rows** (13 license-promoted rows no wave ingested + 2 reviewer-confirmed
  fall-throughs CC-0083/CC-0181): user decision 2026-09-30, "makeup wave — translate all 15".
- **12 newly promoted license rows**: user rulings 2026-09-30, per group — 4 copyleft rows
  promoted as license exceptions (CC-0044/0045/0059/0118), 7 empty-license-record rows
  promoted (CC-0043/0046/0057/0058/0127/0129/0134), CC-0082 promoted on the in-repo
  Apache-2.0 `plutus-tx/LICENSE.md`.

Law applied:

- T-28 resolution + user license rulings recorded per row in `dispositions.jsonl`
  (`t28_resolution`, `wave: W7`) and STATUS Stage 11.
- Main sources pinned at selection (all sha256-verified on the pinned snapshots this session):
  repo-level sources resolved to their central on-chain validator; CC-0081 split pinned to
  `bank_10_transfer/validators/bank.ak` (the 26-project collection remains unselected within
  the unit, per the T-27 promoted-rows reviewer); CC-0165 pinned to
  `src/Settings/Contracts/Settings.hs` per the T-27 fragment-only reviewer's finding;
  CC-0133 keeps `src/MathBounty.hs` with the license-verification caveat travelling in its
  provenance header; CC-0226 pins `onchain/validators/bitcoin/peg-in.ak` (multi-validator
  bundle, subject-selection disclosure in the header per CLG-18/PAS-20/KRD-18/CBL-29/ABA-23).
- License caveats: promoted rows whose corpus license record is empty or copyleft carry the
  caveat in the artifact provenance header — the license is recorded exactly as the catalogue
  states, never invented; corpus stays read-only (read/hash only).

## Selected units

| Row | Unit | Main source | License situation |
|----:|------|-------------|-------------------|
| 43 | CU-043-sundaeswap-v3-contracts | validators/pool.ak | empty record — promoted |
| 44 | CU-044-minswap-dex-v2 | validators/pool_validator.ak | GPLv3 — exception |
| 45 | CU-045-minswap-stableswap | validators/pool_validator.ak | GPLv3 — exception |
| 46 | CU-046-sundaeswap-yield-farming-v2-freezer | contracts/freezer/validators/freezer.ak | empty record — promoted |
| 57 | CU-057-fluidswaps | validators/swap.ak | empty record — promoted |
| 58 | CU-058-adasouls-cardano-evm-bridge | validators/bridge.ak | empty record — promoted |
| 59 | CU-059-charli3-pull-oracle-contracts | validators/oracle.ak | AGPLv3 — exception |
| 62 | CU-062-payment-subscription | validators/payment-multi-validator.ak | promoted 2026-09-23 |
| 81 | CU-081-cardano-ctf-aiken-challenges | bank_10_transfer/validators/bank.ak | GPLv3 — exception; split pinned |
| 82 | CU-082-wingriders-parsing-comparison | aiken/validators/pool.ak | in-repo Apache-2.0 |
| 83 | CU-083-withdraw-zero-stake-validator | lib/aiken-design-patterns/stake-validator.ak | MIT (fall-through) |
| 114 | CU-114-steak-protocol | steak_protocol/onchain/stakechain/stakechain_v1.py | promoted 2026-09-23 |
| 115 | CU-115-teddyswap-uada | uada/onchain/uada.py | promoted 2026-09-23 |
| 118 | CU-118-smart-contracts-for-ai-inference-payments | onchain/contract.py | GPLv3 — exception |
| 127 | CU-127-muesliswap-order-book-contracts | order-validator/src/…/OrderValidator.hs | empty record — promoted |
| 128 | CU-128-muesliswap-pool-contracts | dex/src/…/ConstantProductPool/OnChain.hs | GPLv3 — promoted 2026-09-23 |
| 129 | CU-129-muesliswap-myield-contracts | src/MuesliSwapMYield/Minting.hs | empty record — promoted |
| 133 | CU-133-plutus-cardano-samples | src/MathBounty.hs | promoted 2026-09-23; verify-at-publish caveat |
| 134 | CU-134-plutus-scaffold | onchain/src/Plutarch/ExampleContracts.hs | empty record — promoted |
| 160 | CU-160-wsc-programmable-token-proof-of-concept | src/…/SmartTokens/Contracts/Pr… | promoted 2026-09-23 |
| 161 | CU-161-plinth-plutarch-comparison-smart-tokens- | src/SmartTokens/Contracts/ProgrammableLogicBase.hs | promoted 2026-09-23 |
| 163 | CU-163-plinth-plutarch-comparison-crowdfund-spe | src/Crowdfund/Contracts/Crowdfund.hs | promoted 2026-09-23 |
| 165 | CU-165-plinth-plutarch-comparison-sundaeswap-nf | src/Settings/Contracts/Settings.hs | promoted 2026-09-23; T-27-revised subject |
| 181 | CU-181-marlowe-example | marlowe-contracts/src/…/StructuredProducts.hs | Apache-2.0 (fall-through) |
| 226 | CU-226-bifrost-bridge | onchain/validators/bitcoin/peg-in.ak | promoted 2026-09-23; split at this selection |
| 235 | CU-235-imperator-proof-of-concept-contracts | examples/validator/validator.pluto | promoted 2026-09-23 |
| 236 | CU-236-pyscc-prototype-example | examples/real_sc.py | promoted 2026-09-23 |

27 units × 5 languages = **135 lanes**.
