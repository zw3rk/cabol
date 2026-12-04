# SOURCE — CU-042-cardano-foundation-template-vesting-scal

- **Corpus row id:** CC-0042
- **Contract:** Cardano Foundation template — Vesting (Scalus)
- **Category / wave:** Time-locked payment / W0-candidate
- **Source repo (upstream):** cardano-foundation/cardano-templates
- **Pinned commit:** cbc86fc5d5a25daece94666a9e6f1c48368c1c72
- **Source path:** vesting/fullstack/scalus/VestingValidator.scala
- **Source sha256:** 3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367
- **License:** MIT
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-23

Wave W1 (T-19 selection: waves/W1-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.cabol
- Purpose (source): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.clog
- Purpose (source): spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.karda
- Purpose (source): spending (source VestingValidator.scala:40-46: @Compile object VestingValidator extends Validator, entry spend(datum, redeemer, txInfo, txOutRef); no other purpose present)
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.pascard
- Purpose (source): spending (source `def spend(...)` VestingValidator.scala:41; preserved, never swapped)
- Provenance verified by lane: yes
