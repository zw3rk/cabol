# SOURCE — CU-037-cardano-foundation-template-upgradable-p

- **Corpus row id:** CC-0037
- **Contract:** Cardano Foundation template — Upgradable proxy (Aiken)
- **Category / wave:** Architecture pattern / W1
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** upgradable-proxy/onchain/aiken/validators/proxy.ak
- **Source sha256:** 5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.abas
- Purpose (source): spending/minting — dual-purpose Aiken validator (mint arm at proxy.ak:38, spend arm at :150); artifact renders only the spending boundary because the locked surface sanctions SPENDING CONTEXT alone (ABA-20); purpose preserved in the header per the CU-001 sibling convention, never swapped.
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.cabol
- Purpose (source): minting+spending (Aiken validator proxy carries mint and spend handlers; artifact declares the spending tagged-LINKAGE boundary per LD-C3 and preserves both purposes in the banner).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.clog
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.karda
- Purpose (source): spending/minting — the source validator proxy carries both a spend handler (UPDATE/SPEND) and a mint handler (INIT/MINT); the artifact exports only the spending entry and renders no minting code (purpose preserved, never swapped).
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-cardano-foundation-template-upgradable-p.pascard
- Purpose (source): spending/minting — the source validator proxy.ak is dual-purpose (mint handler INIT/MINT + spend handler SPEND/UPDATE); the artifact renders the spending leg and discloses the dropped minting leg.
- Provenance verified by lane: yes
