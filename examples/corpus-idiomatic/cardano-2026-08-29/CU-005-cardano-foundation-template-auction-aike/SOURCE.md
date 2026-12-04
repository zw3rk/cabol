# SOURCE — CU-005-cardano-foundation-template-auction-aike

- **Corpus row id:** CC-0005
- **Contract:** Cardano Foundation template — Auction (Aiken)
- **Category / wave:** Auction / W2
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** auction/onchain/aiken/validators/auction.ak
- **Source sha256:** eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-22
- **Provenance:** controller pre-resolved and hash-verified; each lane re-verified independently

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.cabol
- Purpose (source): minting+spending (Aiken validator auction: mint=START, spend=BID/WITHDRAW/END, else(_) fail). The artifact hosts the spending boundary (SPENDING-INFO TAG 1); the mint purpose is a recorded capability gap, and the source's else(_) fail is enforced by the same boundary decode.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.clog
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.karda
- Purpose (source): spending/minting
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.pascard
- Purpose (source): spending — the BID/WITHDRAW/END state-machine side of the source's dual-purpose validator; the minting START policy is unrepresentable in a single-purpose single-file artifact and is recorded as a capability gap, not swapped silently
- Provenance verified by lane: yes
