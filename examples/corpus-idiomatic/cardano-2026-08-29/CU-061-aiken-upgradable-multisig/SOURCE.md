# SOURCE — CU-061-aiken-upgradable-multisig

- **Corpus row id:** CC-0061
- **Contract:** Aiken upgradable multisig
- **Category / wave:** Upgradeable multisig / W1-candidate
- **Source repo (upstream):** Anastasia-Labs/aiken-upgradable-multisig
- **Pinned commit:** 7cfc472dd01116ad36526ba92ad5d40ff1474458
- **Source path:** validators/multisig.ak
- **Source sha256:** 45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas
- Purpose (source): spending/minting
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.cabol
- Purpose (source): minting+spending — Aiken validator multisig carries a mint arm (InitMultiSig/EndMultiSig) and a spend arm (Sign/Update/Remove). Per the CU-005/CU-001 accepted precedent (LD-C3: TAG 1 is the one purpose declaration), the artifact renders the spending entry; the purpose token 'minting+spending' is recorded in the A1 banner and the mint arm's unrendering is disclosed there and in limitations.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog
- Purpose (source): minting+spending (source validator is dual-purpose: mint branch multisig.ak:12-19 InitMultiSig/EndMultiSig, spend branch multisig.ak:21-36 Sign/Update/Remove; purpose preserved, never swapped — spend entry exported, mint legs fail-closed)
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.karda
- Purpose (source): spending/minting
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.pascard
- Purpose (source): spending/minting
- Provenance verified by lane: yes
