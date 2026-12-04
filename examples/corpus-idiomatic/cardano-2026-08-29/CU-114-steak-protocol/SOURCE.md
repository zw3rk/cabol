# SOURCE — CU-114-steak-protocol

- **Corpus row id:** CC-0114
- **Contract:** STEAK Protocol
- **Category / wave:** Randomness oracle / proof-of-stake chain / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** STEAKProtocol/STEAKProtocol
- **Pinned commit:** aee5976e2fd2301854dfeac1c910e897de3df17d
- **Source path:** steak_protocol/onchain/stakechain/stakechain_v1.py
- **Source sha256:** 31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5
- **License:** unknown
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.cabol
- Purpose (header): spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.pascard
- Purpose (header): spending
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.abas
- Purpose (header): spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.karda
- Purpose (header): spending — the source's only entry fetches the Spending purpose (get_spending_purpose, stakechain_v1.py:543) and every arm resolves the spent thread input through it; the auth-NFT mint policy is a separate script (stakechain_auth_nft.py, sibling, off-surface), so purpose is preserved as spending, never swapped.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.clog
- Purpose (header): spending
- Provenance verified by lane: yes
