# SOURCE — CU-030-cardano-foundation-template-simple-trans

- **Corpus row id:** CC-0030
- **Contract:** Cardano Foundation template — Simple transfer (Scalus)
- **Category / wave:** Transfer / payment / W0-candidate
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** simple-transfer/fullstack/scalus/SimpleTransferValidator.scala
- **Source sha256:** 69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.cabol
- Purpose (source): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog
- Purpose (source): spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.karda
- Purpose (source): spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.pascard
- Purpose (source): spending — source is a Scalus spend validator (`inline override def spend`, SimpleTransferValidator.scala:42-47); purpose preserved, never swapped. Provenance check run this ask: `shasum -a 256` on the pinned source file returned 69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc, matching the controller pre-verified value.
- Provenance verified by lane: yes
