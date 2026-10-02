# SOURCE — CU-059-charli3-pull-oracle-contracts

- **Corpus row id:** CC-0059
- **Contract:** Charli3 pull-oracle contracts
- **Category / wave:** Oracle / data feed / W7 (makeup)
- **License situation:** AGPLv3 — user license exception 2026-09-30
- **Source repo (upstream):** Charli3-Official/charli3-pull-oracle-contracts
- **Pinned commit:** b5e1ecdefc6e3aae324d59898884bcab7d6e0335
- **Source path:** validators/oracle.ak
- **Source sha256:** 4fe95cace59ca26e733ada3aa3b5fb5db01efe8c6abb7bef8f6b2425b8985470
- **License:** AGPL-3.0-only
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.cabol
- Purpose (header): spending+minting (declared subject: SPENDING boundary / oracle_manager oracle.ak:209-541; dropped alternative: oracle_nfts minting policy oracle.ak:51-207, recorded not rendered)
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.pascard
- Purpose (header): spending/minting — the pinned file holds two validators: oracle_manager (spend, the source's 'main oracle validator', oracle.ak:4/209-541) and oracle_nfts (mint, oracle.ak:51-207); the spending entry is rendered, the mint policy disclosed unrendered per PAS-01; never swapped
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.abas
- Purpose (header): spending/minting (dual-purpose; built as spending; the minting policy oracle_nfts is a recorded purpose gap)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.karda
- Purpose (header): spending/minting — the source file declares two script purposes: oracle_nfts, a minting policy (oracle.ak:51-207), and oracle_manager, the main oracle spending validator (oracle.ak:209-541). The single exported locked entry preserves the spending purpose (oracle_manager); the minting half is recorded as the no-export disposition, never swapped.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.clog
- Purpose (header): minting+spending
- Provenance verified by lane: yes
