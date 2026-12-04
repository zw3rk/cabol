# SOURCE — CU-008-cardano-foundation-template-bet-scalus

- **Corpus row id:** CC-0008
- **Contract:** Cardano Foundation template — Bet (Scalus)
- **Category / wave:** Bet / wager / W2
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** bet/fullstack/scalus/BettingValidator.scala
- **Source sha256:** 1f4d9ab4aeea1f81ed396387c3e5d4b33804d01bbe1bfa01df6b5228c50a7322
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-26

Wave W2 (T-19 selection: waves/W2-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.abas
- Purpose (source): spending (source is multipurpose spend+mint; the mint arm is a recorded purpose capability gap, see limitations)
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.cabol
- Purpose (source): spending+minting (source declares spend at BettingValidator.scala:71 and mint at :261; the artifact realizes the spending purpose — LD-C3 allows one purpose per LINKAGE — and the whole mint arm is a recorded capability gap)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.clog
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.karda
- Purpose (source): spending/minting
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.pascard
- Purpose (source): spending/minting
- Provenance verified by lane: yes
