# SOURCE — CU-007-cardano-foundation-template-bet-aiken

- **Corpus row id:** CC-0007
- **Contract:** Cardano Foundation template — Bet (Aiken)
- **Category / wave:** Bet / wager / W2
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** bet/onchain/aiken/validators/bet.ak
- **Source sha256:** fd1bacc7435ee5063eb8ab3930349ce2d4b9d85093561c0bea8261754da24998
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-26

Wave W2 (T-19 selection: waves/W2-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.cabol
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.clog
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.karda
- Purpose (source): spending/minting — the source validator bet carries both a mint handler (CREATE) and a spend handler (JOIN / ANNOUNCE_WINNER); the artifact registers the spending purpose only, the mint purpose being a recorded gap
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.pascard
- Purpose (source): spending/minting — the source is one dual-purpose Aiken validator (mint handler CREATE + spend handler JOIN/ANNOUNCE_WINNER); the artifact renders the spending leg, program clause `purpose spending`
- Provenance verified by lane: yes
