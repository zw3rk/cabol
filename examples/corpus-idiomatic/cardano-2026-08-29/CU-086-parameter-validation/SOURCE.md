# SOURCE — CU-086-parameter-validation

- **Corpus row id:** CC-0086
- **Contract:** Parameter validation
- **Category / wave:** Parameterized validator / W1
- **Source repo (upstream):** Anastasia-Labs/aiken-design-patterns
- **Pinned commit:** dab059406035ed30a9464211822b1e5520d21cfc
- **Source path:** lib/aiken-design-patterns/parameter-validation.ak
- **Source sha256:** 5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.abas
- Purpose (source): Idiomatic locked-surface adabasic rendering of the CC-0086 parameter-validation Aiken library (Anastasia-Labs/aiken-design-patterns, hash-verified). The source is a library with no validator, so per ABA-23 the row subject rendered is the wrapper family's on-chain duty — validating resolved parameter hashes inside a parameterized spending validator — as a fail-closed VALIDATOR Wrapper under SPENDING CONTEXT Ctx with full subject-choice disclosure; the apply_* derivation family is dropped as off-chain codegen per the W1 row note.
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.cabol
- Purpose (source): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.clog
- Purpose (source): minting+spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.karda
- Purpose (source): spending — the source is a pure Aiken lib module declaring no validator entry; the on-chain wrapper family wraps parameterized spending validators (source lines 5-6), so spending is recorded and not swapped, following the CU-084 karda precedent for this same library and both sibling lanes.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.pascard
- Purpose (source): spending — the source is a lib/ module with no validator, so the token is a disclosed judgment call: the wrapper family (parameter-validation.ak:179-299) wraps parameterized spending validators (source doc :5-6 "instances of a specific spending script"), while the apply family serves the dependent minting script named at :4-6; spending follows the CU-084 twin precedent from this same library and is not swapped to minting. Recorded in the artifact header.
- Provenance verified by lane: yes
