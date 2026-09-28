# SOURCE — CU-153-plutus-apps-use-case-uniswap

- **Corpus row id:** CC-0153
- **Contract:** plutus-apps use case — Uniswap
- **Category / wave:** AMM / DEX / W4
- **Source repo (upstream):** IntersectMBO/plutus-apps
- **Pinned commit:** dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a
- **Source path:** plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs
- **Source sha256:** 4a4094f84f27b44395e676acb385c078f92c37312d79d3721229e04be26df6b2
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-28

Wave W4 (T-19 selection: waves/W4-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (90/90 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.cabol
- Purpose (header): spending+minting
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.pascard
- Purpose (header): spending/minting (the source pairs the spending state-machine validator mkUniswapValidator - the policy carrier rendered by this single-program artifact - with the pool-state-token minting policy validateLiquidityMinting over the same coins; the minting entry's input-count gate is wholly inexpressible and is recorded, not rendered)
- Provenance verified by lane: yes
- Controller r1 gate fix: pascard grammar repair via fresh fix lane (see VERIFICATION.md)

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.abas
- Purpose (header): spending/minting (dual-purpose; built as spending)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.karda
- Purpose (header): spending/minting (only the spending endpoint renders)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.clog
- Purpose (header): minting+spending
- Provenance verified by lane: yes
