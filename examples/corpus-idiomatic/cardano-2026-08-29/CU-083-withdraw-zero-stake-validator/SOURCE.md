# SOURCE — CU-083-withdraw-zero-stake-validator

- **Corpus row id:** CC-0083
- **Contract:** Withdraw-zero / stake-validator
- **Category / wave:** Stake validator / withdrawal / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** Anastasia-Labs/aiken-design-patterns
- **Pinned commit:** dab059406035ed30a9464211822b1e5520d21cfc
- **Source path:** lib/aiken-design-patterns/stake-validator.ak
- **Source sha256:** 964a8ce3a73e457fc600700a835ca71cbb02d2292e9f62a5354987a70f352b1a
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.cabol
- Purpose (header): spending — the source library's helpers are stated (stake-validator.ak:19-23) to implement validation for spending UTxOs; the repo's lead consumer (validators/examples/stake-validator.ak) is a spend validator calling validate_withdraw_with_amount.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.pascard
- Purpose (header): spending
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.abas
- Purpose (header): spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.karda
- Purpose (header): none (library module -- no validator or script purpose in source): the Aiken stake-validator.ak is a pattern library for the withdraw-zero trick with no validator entry; purpose recorded none and never swapped to spending/withdrawal
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.clog
- Purpose (header): spending+withdrawal — the source is a LIBRARY (stake-validator.ak, no validator of its own) whose helpers couple a spending delegator with the Withdraw(Script(hash)) staking-script purpose (source :52/:57, utils.ak:24); the exported entry carries the spending half, the library's documented primary use (:19), per the accepted W4 CU-085 same-repo precedent (same repo, commit, and utils.ak:18-26 dependency).
- Provenance verified by lane: yes
