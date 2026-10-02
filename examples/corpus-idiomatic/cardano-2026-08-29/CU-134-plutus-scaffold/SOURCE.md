# SOURCE — CU-134-plutus-scaffold

- **Corpus row id:** CC-0134
- **Contract:** Plutus scaffold
- **Category / wave:** Project scaffold / testing / W7 (makeup)
- **License situation:** empty corpus record — user promotion 2026-09-30
- **Source repo (upstream):** mlabs-haskell/the-plutus-scaffold
- **Pinned commit:** 26ff37dca7a529f3370b7a109f6bde8975d2ee7e
- **Source path:** onchain/src/Plutarch/ExampleContracts.hs
- **Source sha256:** 82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b
- **License:** unknown
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.cabol
- Purpose (header): minting (rendered subject nftMp; the source module also carries minting policy mkSimpleMP and spending validators alwaysSucceeds and mkPasswordValidator — dropped siblings, disclosed)
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.pascard
- Purpose (header): minting (rendered subject nftMp, the UTxO-anchored one-shot NFT mint policy; the source file itself mixes two spending validators — alwaysSucceeds, mkPasswordValidator — and two minting policies — nftMp, mkSimpleMP)
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.abas
- Purpose (header): mixed (spending x2 + minting x2): alwaysSucceeds (:17-18) and mkPasswordValidator (:66-85) are spending validators; nftMp (:20-32) and mkSimpleMP (:41-59) are minting policies. The rendered entry is the password spending validator; header preserves the source's own purposes, no swap.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.karda
- Purpose (header): spending/minting (mixed four-export scaffold; rendered subject is the spending password validator; the two minting policies are never purpose-swapped — they record the gap and register no entry)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.clog
- Purpose (header): spending+minting (four exports in source declaration order: alwaysSucceeds spending :17-18; nftMp minting :20-32; mkSimpleMP minting :41-59; mkPasswordValidator spending :66-85). Rendered subject: nftMp (minting), never swapped; all four purposes disclosed in the header.
- Provenance verified by lane: yes
