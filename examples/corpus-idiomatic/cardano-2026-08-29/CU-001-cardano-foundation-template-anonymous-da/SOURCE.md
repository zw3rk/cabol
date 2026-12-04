# SOURCE — CU-001-cardano-foundation-template-anonymous-da

- **Corpus row id:** CC-0001
- **Contract:** Cardano Foundation template — Anonymous data (Aiken)
- **Category / wave:** Data commitment / storage / W1
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** anonymous-data/onchain/aiken/validators/anonymous-data.ak
- **Source sha256:** 289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.abas
- Purpose (source): spending/minting — dual-handler Aiken validator anonymous_data (mint=commit, spend=reveal)
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol
- Purpose (source): minting+spending — the Aiken validator carries both a mint handler (commit, anonymous-data.ak:17-37) and a spend handler (reveal, :43-60); A1 token records both per purpose preservation. The cabol artifact renders the spending (reveal) entry; the minting purpose rejects at the LINKAGE boundary (LD-C3 one-constructor rule, CU-005 same-repo precedent).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.clog
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.karda
- Purpose (source): spending/minting
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.pascard
- Purpose (source): spending
- Provenance verified by lane: yes
