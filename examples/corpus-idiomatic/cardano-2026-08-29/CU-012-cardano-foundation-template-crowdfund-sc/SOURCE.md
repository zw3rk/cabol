# SOURCE — CU-012-cardano-foundation-template-crowdfund-sc

- **Corpus row id:** CC-0012
- **Contract:** Cardano Foundation template — Crowdfund (Scalus)
- **Category / wave:** Crowdfunding / W2
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** crowdfund/fullstack/scalus/Crowdfunding.scala
- **Source sha256:** b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-26

Wave W2 (T-19 selection: waves/W2-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.cabol
- Purpose (source): spending+minting — the source's CrowdfundingValidator carries a spend entry (SPENDING, the translated entry) plus a mint entry (campaign-NFT Create/burn), and the file also defines the separate parameterized DonationMintingPolicy; the multipurpose purpose token follows the accepted CU-008 precedent for this exact source shape. The TAG 1 LINKAGE boundary is the one purpose declaration (LD-C3, CBL-04); no SCRIPT-PURPOSE sentence is emitted.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.clog
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.karda
- Purpose (source): spending/minting
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard
- Purpose (source): spending
- Provenance verified by lane: yes
