# SOURCE — CU-085-merkleized-validator

- **Corpus row id:** CC-0085
- **Contract:** Merkleized validator
- **Category / wave:** Merkleized validation / W4
- **Source repo (upstream):** Anastasia-Labs/aiken-design-patterns
- **Pinned commit:** dab059406035ed30a9464211822b1e5520d21cfc
- **Source path:** lib/aiken-design-patterns/merkelized-validator.ak
- **Source sha256:** 249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-28

Wave W4 (T-19 selection: waves/W4-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (90/90 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol
- Purpose (header): none (pure library; spending wrapper disclosed)
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.pascard
- Purpose (header): none (library module - no validator or script purpose declared in source; the pattern's delegated-to script is a withdrawal/rewarding validator, unspellable here per PAS-15(13); no purpose clause written)
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.abas
- Purpose (header): spending (source: library module, no script purpose of its own; the pattern's delegated leg is a withdrawal staking validator)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.karda
- Purpose (header): none (library module -- no validator or script purpose in source)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.clog
- Purpose (header): spending+withdrawal
- Provenance verified by lane: yes
