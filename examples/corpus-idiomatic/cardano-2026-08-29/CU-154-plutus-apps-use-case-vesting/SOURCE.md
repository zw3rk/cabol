# SOURCE — CU-154-plutus-apps-use-case-vesting

- **Corpus row id:** CC-0154
- **Contract:** plutus-apps use case — Vesting
- **Category / wave:** Vesting / timelock / W0-candidate
- **Source repo (upstream):** IntersectMBO/plutus-apps
- **Pinned commit:** dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a
- **Source path:** plutus-use-cases/src/Plutus/Contracts/Vesting.hs
- **Source sha256:** fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.cabol
- Purpose (source): spending — the source's on-chain validator `validate` (Vesting.hs:130-150, Scripts.validatorScript/mkTypedValidatorParam, datum () and redeemer ()) is a Plutus V2 spending validator; purpose preserved, not swapped. The vest/retrieve endpoints are off-chain wallet tx assembly and are not translated.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.clog
- Purpose (source): spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.karda
- Purpose (source): spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.pascard
- Purpose (source): spending
- Provenance verified by lane: yes
