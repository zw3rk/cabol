# SOURCE — CU-006-cardano-foundation-template-auction-scal

- **Corpus row id:** CC-0006
- **Contract:** Cardano Foundation template — Auction (Scalus)
- **Category / wave:** Auction / W2
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** auction/fullstack/scalus/Auction.scala
- **Source sha256:** 425d6cfce3871b8c17fad6e222f4e137ca1db50df1e97e67c2afe54cc075f0bc
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-26

Wave W2 (T-19 selection: waves/W2-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.abas
- Purpose (source): spending (source also has a minting arm, inexpressible here — recorded gap)
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.cabol
- Purpose (source): minting+spending — the source's AuctionValidator is one parameterized script with both spend and mint handlers (Auction.scala:107, :367); policyId == scriptHash (:95-105, :430).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.clog
- Purpose (source): minting+spending (source defines both: spend at Auction.scala:107, mint at Auction.scala:367; purpose preserved, not swapped)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.karda
- Purpose (source): spending/minting — the source's on-chain subject (AuctionValidator, Auction.scala:104-467) declares a spending validator whose Action redeemer dispatches Bid/End (Start refused) and a minting policy dispatching Start (mint NFT)/burn. Header preserves both purposes; the artifact states only the spending half (the only locked combinator) and registers no minting entry — purpose never swapped.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.pascard
- Purpose (source): spending
- Provenance verified by lane: yes
