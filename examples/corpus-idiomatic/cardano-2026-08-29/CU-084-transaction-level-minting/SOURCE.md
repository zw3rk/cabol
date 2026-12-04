# SOURCE — CU-084-transaction-level-minting

- **Corpus row id:** CC-0084
- **Contract:** Transaction-level minting
- **Category / wave:** Transaction-level validation / W0-candidate
- **Source repo (upstream):** Anastasia-Labs/aiken-design-patterns
- **Pinned commit:** dab059406035ed30a9464211822b1e5520d21cfc
- **Source path:** lib/aiken-design-patterns/tx-level-minter.ak
- **Source sha256:** b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-22
- **Provenance:** controller pre-resolved and hash-verified; each lane re-verified independently

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol
- Purpose (source): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.clog
- Purpose (source): minting+spending (coupled spend/mint pattern library; source lines 1-11; the exported entry carries the spending half, the library's documented primary use per source lines 18-19)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.karda
- Purpose (source): spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.pascard
- Purpose (source): spending — the source library has no validator; both exports are documented spending-validator helpers (tx-level-minter.ak:18 'primarily meant to be used in your spending validator'), so purpose is preserved as spending, never swapped to minting.
- Provenance verified by lane: yes
