# SOURCE — CU-115-teddyswap-uada

- **Corpus row id:** CC-0115
- **Contract:** TeddySwap uADA
- **Category / wave:** Wrapped ADA / stake decentralization / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** teddy-swap/uada-contracts
- **Pinned commit:** b961f5e9b2516d8aff3956af0bdb610c6e33a5a8
- **Source path:** uada/onchain/uada.py
- **Source sha256:** 2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a
- **License:** unknown
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.cabol
- Purpose (header): minting+spending+rewarding (source validator uada.py:119-215 serves three ScriptInfo purposes; the rewarding arm is the rendered subject)
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.pascard
- Purpose (header): spending (rendered leg of the source's tri-purpose minting/spending/rewarding validator; deployment purpose pinned by the pinned checkout's build/uada/blueprint.json validators[0] datum purpose 'spend')
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.abas
- Purpose (header): minting/spending/rewarding (multi-purpose; built as spending)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.karda
- Purpose (header): minting+spending+rewarding (one tri-purpose script; no locked combinator for minting or rewarding -- no entry registered)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-115-teddyswap-uada/CU-115-teddyswap-uada.clog
- Purpose (header): minting+spending+rewarding
- Provenance verified by lane: yes
