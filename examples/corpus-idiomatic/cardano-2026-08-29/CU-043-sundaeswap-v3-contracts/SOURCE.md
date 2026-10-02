# SOURCE — CU-043-sundaeswap-v3-contracts

- **Corpus row id:** CC-0043
- **Contract:** SundaeSwap V3 contracts
- **Category / wave:** DeFi / exchange / W7 (makeup)
- **License situation:** empty corpus record — user promotion 2026-09-30
- **Source repo (upstream):** SundaeSwap-finance/sundae-contracts
- **Pinned commit:** be33466b7dbe0f8e6c0e0f46ff23737897f45835
- **Source path:** validators/pool.ak
- **Source sha256:** ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a
- **License:** unknown
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol
- Purpose (header): Source purposes: spending+minting+rewarding (pool.ak ships the pool validator's spend+mint entries and the manage stake validator). Declared subject: the MINTING boundary (MINTING-INFO TAG 0, LD-C3) rendering CreatePool/MintLP/BurnPool; the spend entry and the manage validator are dropped subjects (total reject at the boundary decode).
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.pascard
- Purpose (header): Spending/minting dual pooled-AMM multivalidator: the spend entry (PoolScoop|Manage) is rendered; the mint entry (MintLP/CreatePool/BurnPool) and the withdraw-0 manage stake validator are disclosed and not rendered
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.abas
- Purpose (header): Source validators/pool.ak is a multi-validator: pool is spend+mint dual-purpose and manage is a withdraw-zero rewarding stake script. Rendered as spending (the only sanctioned purpose, ABA-20); the minting and rewarding endpoints are disclosed purpose gaps. Purpose preserved, never swapped.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.karda
- Purpose (header): spending/minting (dual-purpose pool script: spend guards the pool UTxO and scooped order batches, mint gates pool creation/LP minting/pool-NFT burning; a second manage validator in the same file serves the withdrawal purpose via the withdraw-zero trick; only the spending endpoint has a locked combinator and registers an entry)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.clog
- Purpose (header): spending+minting
- Provenance verified by lane: yes
