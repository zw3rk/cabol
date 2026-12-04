# W3 wave selection (T-19)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Date: 2026-09-26. Branch context: controller main worktree
`/Users/angerman/Projects/zw3rk/cabol`; selection-only ask — no git commands,
no builds; the sole write is this file.

Selected from `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (158 selected
units). Every pick was cross-checked against `catalogue-map.jsonl`: each of the
24 contract_ids below maps to exactly one `selected` catalogue row (row
numbers 13, 14, 16, 20, 35, 48, 50, 51, 52, 53, 92, 95, 104, 107, 108, 113,
116, 124, 131, 137, 147, 203, 213, 227).

Law applied:

- Plan §4 selection gates (complete-source; license recorded; on-chain;
  expressible) + plan §4.5 wave ladder: **W3 = tokens/NFTs/factories/mint-spend
  bundles — NFT minting policies, fractional tokens, factory/proxy mint
  patterns, bundle validators where a mint must accompany a spend**; Stage 2
  T-19 records the wave in `waves/W3-selection.md` (this file).
- Prior-wave exclusion: the 58 already-translated units (10 pilot `CU-005-`,
  `CU-017-`, `CU-019-`, `CU-029-`, `CU-032-`, `CU-041-`, `CU-084-`, `CU-112-`,
  `CU-148-`, `CU-201-`; 24 W1 `CU-001-`, `CU-021-`, `CU-022-`, `CU-025-`,
  `CU-026-`, `CU-030-`, `CU-031-`, `CU-037-`, `CU-038-`, `CU-039-`, `CU-040-`,
  `CU-042-`, `CU-061-`, `CU-086-`, `CU-089-`, `CU-111-`, `CU-117-`, `CU-144-`,
  `CU-154-`, `CU-164-`, `CU-204-`, `CU-207-`, `CU-208-`, `CU-211-`; 24 W2
  `CU-006-`, `CU-007-`, `CU-008-`, `CU-011-`, `CU-012-`, `CU-018-`, `CU-023-`,
  `CU-024-`, `CU-033-`, `CU-047-`, `CU-094-`, `CU-097-`, `CU-105-`, `CU-106-`,
  `CU-123-`, `CU-135-`, `CU-136-`, `CU-138-`, `CU-139-`, `CU-149-`, `CU-152-`,
  `CU-205-`, `CU-210-`, `CU-212-`) are excluded. The W3-tagged losses this way
  are CU-019 (factory Aiken) and CU-084 (tx-level minter), both pilot units;
  CU-201 (NFT mint) too. Their survivors: the Scalus factory twin CU-020
  carries the factory family; CU-227 carries the pure mint-policy rung.
- Hard bias: non-empty `source_sha256` (24/24; the three no-hash rows
  CC-0081, CC-0165, CC-0237 are excluded as always); `completeness:
  complete-source` (24/24); license recorded — MIT ×13, Apache-2.0 ×8,
  plus three promoted rows whose `license` field is still `unknown` (CU-116,
  CU-213, CU-227 — unblocked by the explicit user license decision recorded
  2026-09-23 in each row; flagged per-unit below, W1 precedent CU-117/CU-208).
- Wave-field preference: rows tagged `W3` (20/24 — every non-pilot W3-tagged
  row in the inventory is picked). Four picks are W3-adjacent and justified
  per-unit: CU-107 (`W2` tag whose row note itself allows the slide — "NFT-
  denominated value") and CU-116, CU-213, CU-227 (promoted `W1-candidate`
  rows whose row notes name W3: "Registry mint/spend would land W3", "likely
  W3", and W1-selection's explicit "keep for the minting wave").
- Core-target preference: multi-redeemer sources with real mint/burn policy —
  19/24 picks are multi-arm (mint/burn, mint/spend, or multi-validator
  bundles, see ladder table); the 5 pure-mint rung rows (CU-108, CU-137,
  CU-203, CU-095, CU-227) are single-arm by nature — that is what a pure
  minting policy is.
- Spread floors: ≥5 pure NFT mint policies (5 primary); ≥4 factory patterns /
  proxy+policy bundles (6); ≥3 fractional/transferable token validators (4);
  ≥2 mint-spend coupled bundles (8 primary).

## Selected units

Source paths are `repo :: path` at the pinned commits in `units.jsonl`
(`cardano-foundation/cardano-templates` @ `cbc86fc5…`,
`cardano-foundation/cip113-programmable-tokens` @ `9db7e062…`,
`cardano-foundation/cip113-programmable-tokens-platform` @ `e63fa0af…`,
`MeshJS/mesh` @ `bb18f613…`, `OpShin/opshin` @ `87081774…`,
`IntersectMBO/plutus-apps` @ `dbafa0ff…`, `lley154/*` @ per-row pins,
`scalus3/scalus-starter` @ `8b2a87ea…`,
`MuesliSwapTeam/onchain-token-verification` @ `2714c995…`,
`HarmonicLabs/the-cardano-masterpiece` @ `9b10fa17…`,
`spacebudz/nebula` @ `4226eae2…`,
`PaimaStudios/projected-nft-whirlpool` @ `53f8840c…`,
`encryptedcoins/encoins-core-aiken` @ `76f05275…`). Work orders must pin
`repo@commit + path + source_sha256` per `units.jsonl`. Multi-script rows
marked "split at wave selection" in their notes name their canonical main
source here; the split directive is carried into the work order.

| # | unit_id | title | category | license | source | rationale | complexity |
|---|---------|-------|----------|---------|--------|-----------|------------|
| 1 | `CU-108-opshin-example-nft-minting-policy` | OpShin example — NFT minting policy | NFT minting | MIT | OpShin/opshin :: examples/smart_contracts/nft_minting_policy.py | Canonical one-shot NFT mint: token name derived from the initially-spent TxOutRef (id + idx byte, carried in the redeemer), amount must be 1 — the pure-mint rung at minimum size and the calibration candidate. | simple |
| 2 | `CU-137-plutus-apps-use-case-currency` | plutus-apps use case — Currency | Token minting | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/Currency.hs | OneShotCurrency mint policy guarantees an exact (TokenName, amount) list and seals itself by consuming a seeded TxOutRef; row note "simple and complete — pilot-viable if a minting example is wanted". | simple |
| 3 | `CU-203-nft-multisig` | NFT multisig | Multisig NFT control | MIT | lley154/helios-examples :: nft-multisig/pages/index.tsx | Three-signature NFT mint policy (mint==1 + utxo-consumed + buyer/seller/admin all signed) embedded as a Helios template string in a TSX page — work order must extract the validator (extraction caveat carried to fidelity notes). | simple |
| 4 | `CU-227-scalus-starter-hello-cardano` | Scalus starter / Hello Cardano | Basic validation / tutorial (minting policy) | unknown (user-authorized 2026-09-23) | scalus3/scalus-starter :: src/main/scala/starter/MintingPolicy.scala | Minimal complete parameterized minting-policy starter; W1-selection explicitly reserved it — "a minting policy is the ladder-W3 rung… keep for the minting wave". Non-W3 tag justified: promoted W1-candidate whose content is the W3 mint rung; license carried by the recorded 2026-09-23 promotion. | simple |
| 5 | `CU-104-opshin-example-lp-minting-policy` | OpShin example — LP minting policy | Liquidity token minting | MIT | OpShin/opshin :: examples/smart_contracts/lp_minting_policy.py | Parameterized by the pool-NFT currency symbol; mints LP token names only when the pool NFT is spent — factory-style gating of a token issuance on a marker input. | simple |
| 6 | `CU-095-mesh-nft-minting-machine` | Mesh NFT minting machine | NFT minting machine | Apache-2.0 | MeshJS/mesh :: packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak | Incrementing NFT mint/burn gated by an oracle-NFT counter (multi-script split names plutus_nft.ak main; oracle + oracle_nft are variants) — real mint/burn policy with counter state. | simple |
| 7 | `CU-113-opshin-example-wrapped-token` | OpShin example — Wrapped token | Wrapped token | MIT | OpShin/opshin :: examples/smart_contracts/wrapped_token.py | Mints/burns a wrapped asset contingent on tokens locked/unlocked at the contract address, with own_policy_id derived from the own output credential — the mint-spend coupled wrapper. | simple |
| 8 | `CU-107-opshin-example-nft-marketplace-validator` | OpShin example — NFT marketplace validator | NFT marketplace | MIT | OpShin/opshin :: examples/smart_contracts/nft_marketplace_validator.py | NFT-denominated marketplace escrow (Buy=0/Cancel=1, equals_data exact-value payment match); row note itself allows the W2→W3 slide ("NFT-denominated value") — a token-denominated transfer validator. Non-W3 tag justified per that note. | simple |
| 9 | `CU-092-mesh-gift-card` | Mesh gift card | Gift card / bearer token | Apache-2.0 | MeshJS/mesh :: packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak | Redeem spending validator + one-shot gift-card minting policy in one file (v2 of three giftcard variants) — bearer-token mint-spend bundle; vodka/mocktail test libs absent from snapshot (gap-recorded at work-order time). | simple |
| 10 | `CU-013-cardano-foundation-template-decentralize` | Cardano Foundation template — Decentralized identity (Aiken) | Identity / credential | MIT | cardano-foundation/cardano-templates :: decentralized-identity/onchain/aiken/validators/identity.ak | Self-sovereign identity UTxO: owner pkh + time-bounded delegates list, owner-only transitions, mint+spend credential token; row note keeps it W3 per catalogue Minting+spending. | medium |
| 11 | `CU-014-cardano-foundation-template-decentralize` | Cardano Foundation template — Decentralized identity (Scalus) | Identity / credential | MIT | cardano-foundation/cardano-templates :: decentralized-identity/fullstack/DecentralizedIdentityValidator.scala | Scalus twin of #10 (blake2b_224 policy logic) — deliberate same-policy/cross-language pair (W0–W2 precedent). | medium |
| 12 | `CU-016-cardano-foundation-template-editable-nft` | Cardano Foundation template — Editable NFT (Scalus) | Mutable / editable NFT | MIT | cardano-foundation/cardano-templates :: editable-nft/fullstack/scalus/EditableNftValidator.scala | Mutable-metadata NFT with freeze/seal semantics; two @Compile blocks (mint policy + spend) in one file — real mint policy plus NFT state transitions. | medium |
| 13 | `CU-020-cardano-foundation-template-factory-scal` | Cardano Foundation template — Factory (Scalus) | Factory / instance creation | MIT | cardano-foundation/cardano-templates :: factory/fullstack/scalus/Factory.scala | The wave's canonical factory/instance pattern (Factory.scala + FactoryExample.scala @Compile blocks: factory datum, marker policy, product checking the marker); twin of pilot-excluded CU-019, whose Aiken trio (factory/factory_marker/product) is lost to the pilot. | medium |
| 14 | `CU-035-cardano-foundation-template-token-transf` | Cardano Foundation template — Token transfer (Aiken) | Token / payment | MIT | cardano-foundation/cardano-templates :: token-transfer/onchain/aiken/validators/token-transfer.ak | Single 218-line validator covering spending+minting token transfer — the row-note-named "W3 mint-spend bundle" at minimal size. | medium |
| 15 | `CU-050-projected-nft-whirlpool` | Projected NFT Whirlpool | NFT / interoperability | MIT | PaimaStudios/projected-nft-whirlpool :: cardano/validators/hololocker.ak | hololocker.ak (13.6KB): projected-NFT lock with mint+spend coupling; catalogue flags Historical/superseded — treated as model reference, not deployment target. | medium |
| 16 | `CU-053-cip-113-programmable-tokens-platform` | CIP-113 programmable tokens — platform | Token / policy framework | Apache-2.0 | cardano-foundation/cip113-programmable-tokens-platform :: src/substandards/freeze-and-seize/validators/blacklist_mint.ak | Freeze-and-seize blacklist mint/spend substandard (24-file split; blacklist_mint.ak main; kyc substandards as variants) — the transfer-restriction rung of the programmable-token standard. | medium |
| 17 | `CU-124-plinth-faucet-validator` | Plinth faucet validator | Faucet / controlled distribution | Apache-2.0 | lley154/cardano-plinth-examples :: src/FaucetValidator.hs | Access-token-gated faucet spend (output pays receiver ≥ withdrawalAmount faucet tokens) + one-shot minting policy (4 validators; split names FaucetValidator.hs main); row note "W3 per catalogue Minting+spending, with W1 adjacency". | medium |
| 18 | `CU-131-littercoin` | Littercoin | Token / reward system | Apache-2.0 | lley154/littercoin :: src/lcValidator.hl | Helios token system: AddAda/Mint/Burn redeemers over an adaAmount:lcAmount ratio datum with thread token + min-ADA (split names lcValidator.hl main; lcMint/merchToken/rewardsToken/threadToken policies as variants). | medium |
| 19 | `CU-116-muesliswap-on-chain-token-verification` | MuesliSwap on-chain token verification | Token verification registry | unknown (user-authorized 2026-09-23) | MuesliSwapTeam/onchain-token-verification :: onchain_token_verification/contracts/token_trust.py | Token trust/authority/mistrust registry mint+spend (multi-script split names token_trust.py main; cip68 contracts as variants); row note "Registry mint/spend would land W3"; license carried by the recorded 2026-09-23 promotion. | medium |
| 20 | `CU-048-nebula` | Nebula | Marketplace / NFT | MIT | spacebudz/nebula :: contract/src/nebula/validators/nebula.ak | Production NFT collection mint/state mechanics (nebula.ak + oneshot.ak + 11.5KB validation lib; split names nebula.ak main) — the wave's hard real-world NFT anchor. | hard |
| 21 | `CU-051-encoins-core-aiken` | ENCOINS core Aiken | Privacy / tokenization | MIT | encryptedcoins/encoins-core-aiken :: validators/encoins.ak | Core burn/redeem mint-spend validator with sha2_256 + ed25519 nullifier mechanics (encoins_debug.ak recorded as variant, not translated); both builtins are exposed on the locked surface. | hard |
| 22 | `CU-052-cip-113-programmable-tokens-core` | CIP-113 programmable tokens — core | Token / policy framework | Apache-2.0 | cardano-foundation/cip113-programmable-tokens :: validators/issuance_mint.ak | Issuance/registry/coordination policy framework (58-file split; issuance_mint.ak main; programmable_logic owner/transfer substandards as variants) — the programmable/transferable-token standard's issuance rung. | hard |
| 23 | `CU-147-plutus-apps-use-case-prism` | plutus-apps use case — Prism | Identity / credential | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs | Credential-token state machine suite (StateMachine.hs manages IDState/IDAction tokens, Credential.hs the credential validator; Mirror/STO/Unlock as variants); "W3 per identity-credential precedent (CC-0013/0014)" per row note. | hard |
| 24 | `CU-213-cardano-masterpiece` | Cardano Masterpiece | Collaborative NFT / artwork | unknown (user-authorized 2026-09-23) | HarmonicLabs/the-cardano-masterpiece :: src/masterpiece.pebble | Multi-validator collaborative-NFT app (masterpiece/lock/marketplace/stewardship in Pebble + aiken-port validators; split names masterpiece.pebble main); row note "likely W3"; license carried by the recorded 2026-09-23 promotion. | hard |

## Ladder coverage (W3 = tokens / NFTs / factories / mint-spend bundles)

| W3 rung | Floor | Satisfied by (primary) | Also touched by |
|---|---|---|---|
| Pure NFT/token mint policies | ≥5 | **CU-108** (one-shot TxOutRef NFT), **CU-137** (sealed OneShotCurrency), **CU-203** (3-sig NFT mint), **CU-095** (incrementing mint/burn machine), **CU-227** (starter minting policy) | CU-052/CU-053 (issuance/blacklist mint arms), CU-124 (one-shot faucet mint), CU-092 (gift-card mint) |
| Factory patterns / proxy+policy bundles | ≥4 | **CU-020** (factory/marker/product trio), **CU-052** (issuance+registry+coordination framework), **CU-124** (faucet spend + one-shot policy), **CU-131** (thread-token system with lcMint/rewards policies) | CU-092 (redeem+gift_card policy bundle), CU-147 (state-machine-issued credential tokens), CU-104 (marker-input-gated LP issuance), CU-116 (registry mint/spend) |
| Fractional/transferable token validators | ≥3 | **CU-052** (programmable_logic transfer substandards), **CU-053** (freeze-and-seize transfer restriction), **CU-113** (wrap/unwrap transferable wrapper), **CU-035** (token transfer mint+spend) | CU-107 (NFT-denominated sale transfer), CU-116 (transferability trust registry) |
| Mint-spend coupled bundles | ≥2 | **CU-035** (row-note "W3 mint-spend bundle"), **CU-051** (burn/redeem nullifier core), **CU-013**/​**CU-014** (identity mint+spend), **CU-016** (mint + freeze/seal spend), **CU-124** (access-token spend + mint), **CU-131** (AddAda/Mint/Burn), **CU-213** (multi-validator NFT app) | CU-095, CU-092, CU-048, CU-050, CU-104, CU-113 |
| NFT state / marketplace mechanics (remainder, judgment) | judgment | **CU-048** (collection mint/state), **CU-050** (projected-NFT lock), **CU-107** (NFT marketplace escrow), **CU-203** (multisig-minted NFT) | — |

Multi-redeemer accounting: 19/24 picks are multi-arm (mint/burn, mint/spend,
or multi-validator bundles — see table). The five pure-mint rung rows are
single-arm by nature; that is the rung's definition, and each still carries a
real mint/burn-side obligation (exact amount, sealed ref, multisig witness,
counter continuity, or parameter binding).

## Calibration candidate (SMOKE-like, first dispatched lane set)

**`CU-108-opshin-example-nft-minting-policy`** — OpShin example — NFT minting
policy.

Why: the simplest unit of the 24 — a tiny one-shot NFT minting policy (token
name derived from the initially-spent TxOutRef supplied in the redeemer,
amount must be 1), i.e. the wave's core concept (the pure-mint rung) at
minimum size. It is `complete-source`, carries a non-empty `source_sha256` and
a recorded MIT license, and has no hardcoded constants — the TxOutRef arrives
via the redeemer, avoiding the CU-205-style opaque-constant calibration
variable the W2 selection explicitly rejected. Runner-ups rejected: CU-227 is
equally minimal but its license is carried by the 2026-09-23 promotion —
calibration should not couple promotion provenance into the first lane;
CU-137 adds the (TokenName, amount) list-guarantee machinery; CU-203 requires
extracting the policy out of a TSX template string (a confound); CU-104
requires the pool-NFT parameterization step.

## Excluded notables

- **Pilot/W1/W2 exclusions (law, 58):** CU-005, CU-017, CU-019, CU-029,
  CU-032, CU-041, CU-084, CU-112, CU-148, CU-201 (pilot); the 24 W1 units;
  the 24 W2 units. W3-specific losses: **CU-019** (factory Aiken — the
  canonical Aiken factory trio factory/factory_marker/product; its Scalus
  twin CU-020 is picked), **CU-084** (transaction-level minting — row note
  "natural wave W3 (mint policy patterns)"; CU-227 + CU-137 carry the pure
  mint rung), **CU-201** (NFT mint — fixed TX_ID/TN constants in source;
  CU-108 is the clean one-shot NFT mint).
- **W3-adjacent rows not picked:**
  - CU-115 (TeddySwap uADA): row note "Would land W3 (token mint/spend
    bundle) with a rewarding-purpose caveat" — the staking-withdrawal
    purpose is a capability risk the four named W3 families do not need;
    strong later top-up.
  - CU-161 (Plinth–Plutarch comparison — Smart Tokens): the strongest
    transferable/programmable-token content after CIP-113, but the main
    source is 53KB Plutarch — heaviest module in the family; keep as W3
    top-up twin of CU-052.
  - CU-160 (WSC programmable-token PoC): 106KB linked-list programmable
    token; W1-selection already recorded "far from a fast wave" — same
    verdict here.
  - CU-209 (Cardano property marketplace): the best fractionalized-shares
    content in the inventory, but ≥8 Helios validators embedded in JS files
    with vendored web assets — W2-selection's verdict stands: "a carve-out
    project, not a unit".
  - CU-114 (STEAK Protocol): randomness/PoS-chain core maps W5; only the
    airdrop/one_shot_nft periphery is W3-flavored.
  - CU-132 (cardano-options-catalyst): W2 tag with "W3/W4 flavor" via
    mint-side token-name derivation, but options/derivatives semantics are
    not one of the four named W3 families; W4-leaning.
  - CU-091 (mesh content ownership): registry + ref-token mint is
    W3-adjacent, but the validators import vodka_*/content_ownership libs
    absent from the whole snapshot (same reason W2 deferred it).
  - CU-062 (payment subscription): row note assigns W2 (subscription
    lifecycle); registry-mint aspect is peripheral.
  - CU-133 (plutus-cardano-samples): majority W2, Oracle/ W5; only
    Policies/Free.hs (free-mint policy) is W3 — too thin to justify the row.
- **Hard-bias exclusions (as always):** CC-0081 (empty path/sha), CC-0165
  (fragment, empty path/sha), CC-0237 (fragment, empty path/sha,
  not on-chain).

## Selection properties

- Units: 24 exactly. `complete-source`: 24/24. Non-empty `source_sha256`:
  24/24 (CC-0081, CC-0165, CC-0237 excluded as always).
- Licenses: MIT ×13, Apache-2.0 ×8, user-authorized-promotion ×3 (CU-116,
  CU-213, CU-227 — `license` field `unknown`, unblocked by the recorded
  2026-09-23 user license decision; work orders must cite that promotion
  record in their provenance headers).
- Wave field: `W3` ×20 (every non-pilot W3-tagged row in the inventory);
  `W2` ×1 (CU-107 — row-note-sanctioned slide); `W1-candidate` ×3 (CU-116,
  CU-213, CU-227 — promoted rows whose row notes name W3). Pilot/W1/W2-
  excluded rows picked: 0.
- Family floors: pure NFT mint policies 5 (floor 5); factory/policy-bundle 6
  (floor 4); fractional/transferable 4 (floor 3); mint-spend coupled
  bundles 8 primary (floor 2); NFT state/marketplace remainder 4.
- Complexity guess: simple ×9, medium ×10, hard ×5 (CU-048, CU-051, CU-052,
  CU-147, CU-213 — W3 concentrates production token frameworks; the simple
  rung is deliberately stocked with pure mint policies).
- Origin spread: 15 pinned repos / 6 source languages —
  `cardano-foundation/cardano-templates` ×5 (Aiken ×2, Scalus ×3 — twin
  pairs CU-013/CU-014 are deliberate same-policy cross-language probes,
  W0–W2 precedent), `OpShin/opshin` ×4, `MeshJS/mesh` ×2,
  `IntersectMBO/plutus-apps` ×2, `lley154/helios-examples`,
  `lley154/cardano-plinth-examples`, `lley154/littercoin`,
  `scalus3/scalus-starter`, `MuesliSwapTeam/onchain-token-verification`,
  `HarmonicLabs/the-cardano-masterpiece`, `spacebudz/nebula`,
  `PaimaStudios/projected-nft-whirlpool`,
  `encryptedcoins/encoins-core-aiken`,
  `cardano-foundation/cip113-programmable-tokens`,
  `cardano-foundation/cip113-programmable-tokens-platform` ×1 each. Source
  languages: Aiken ×9, Python/OpShin ×5, Scalus ×4, Haskell/Plinth ×3,
  Helios ×2, Pebble ×1. Every unit is translated into all five family
  languages regardless of origin.
- Multi-script rows needing a split directive at work-order time: CU-020
  (Factory.scala main, FactoryExample.scala variant), CU-048 (nebula.ak
  main), CU-051 (encoins.ak main, encoins_debug.ak variant), CU-052
  (issuance_mint.ak main), CU-053 (blacklist_mint.ak main), CU-092
  (oneshot.ak main — redeem validator lives in the same file), CU-095
  (plutus_nft.ak main; oracle/oracle_nft variants), CU-116 (token_trust.py
  main), CU-124 (FaucetValidator.hs main), CU-131 (lcValidator.hl main),
  CU-147 (StateMachine.hs main; Credential.hs in scope), CU-213
  (masterpiece.pebble main).
- Provenance caveat (as W0–W2): unit facts are taken from `units.jsonl` /
  `catalogue-map.jsonl` as recorded at T-07 and the 2026-09-23 promotion;
  source bytes were not re-hashed in this ask. Artifact work orders must pin
  `repo@commit + path + source_sha256` per `units.jsonl`.
