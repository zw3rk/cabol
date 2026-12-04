# SOURCE — CU-181-marlowe-example

- **Corpus row id:** CC-0181
- **Contract:** Marlowe example — Structured product
- **Category / wave:** Structured product / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs
- **Source sha256:** 3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol
- Purpose (header): spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.pascard
- Purpose (header): spending — the source's Marlowe contract state machine executes under the Marlowe spending validator; purpose preserved, consistent with all accepted W6 Marlowe sibling rows (CU-169/175/176 carry purpose: spending).
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.abas
- Purpose (header): Marlowe contract — input application is the Marlowe spending boundary, so the artifact is built spending; the role-payout redemption boundary is a second spending validator (recorded gap); the module mints nothing.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.karda
- Purpose (header): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog
- Purpose (header): spending
- Provenance verified by lane: yes
