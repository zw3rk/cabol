# SOURCE — CU-150-plutus-apps-use-case-stablecoin

- **Corpus row id:** CC-0150
- **Contract:** plutus-apps use case — Stablecoin
- **Category / wave:** DeFi / stablecoin / W4
- **Source repo (upstream):** IntersectMBO/plutus-apps
- **Pinned commit:** dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a
- **Source path:** plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs
- **Source sha256:** 3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-28

Wave W4 (T-19 selection: waves/W4-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (90/90 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.cabol
- Purpose (header): spending
- Provenance verified by lane: yes

## pascard

- Artifact: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.pascard
- Purpose (header): spending/minting (the source pairs a spending state-machine validator with a forwarding minting policy over it; the transition policy - the source's only on-chain policy - lives in the spending validator rendered by this single-program artifact, and the source evaluates the transition's mint constraints there too; the forwarder adds no policy of its own)
- Provenance verified by lane: yes
- Controller r1 gate fix: pascard grammar repair via fresh fix lane (see VERIFICATION.md)

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.abas
- Purpose (header): spending/minting (dual-purpose; built as spending)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.karda
- Purpose (header): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.clog
- Purpose (header): spending
- Provenance verified by lane: yes
