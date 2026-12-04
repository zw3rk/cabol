# SOURCE — CU-182-marlowe-example-financial-swap

- **Corpus row id:** CC-0182
- **Contract:** Marlowe example — Financial swap
- **Category / wave:** Financial swap / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml
- **Source sha256:** 01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.cabol
- Purpose (header): Translated CC-0182 (Marlowe "Swap of ADA for ADA", swap-of-ada-for-ada.yaml @99f432d8ef9d) into an idiomatic cabol spending validator under the locked surface. Source sha256 verified equal to the ask (01153ef6…). The artifact models the two-stage deposit/swap contract as a fused (stage, minTime) state datum plus a flattened Marlowe-input redeemer, enforces the strict/closed When fences per the pinned Semantics.hs, and keys the two settlement arms fail-closed on the expressibility gap; all disclosure sections (CBL-26/27/28/29/30) live in the artifact banner. Authored fresh this session; every cited line (Semantics.hs, Semantics/Types.hs, marlowe-cli Run.hs/Export.hs, src/cps/transform.ml probe table) was read and line-pinned by me, not copied.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.pascard
- Purpose (header): Single-artifact translation of CC-0182 (Marlowe 'Swap of ADA for ADA', corpus category financial swap) into idiomatic pascard under the locked surface. Source hash verified by running `shasum -a 256` on the pinned YAML (output 01153ef6…2095b, matches the controller pre-verified value). PAS-17 shell 2 (program/params/purpose spending/consts/datum record/input enum, the CU-170/CU-171/CU-172 arrangement) rendering the inlined Marlowe spending state machine (swap-of-ada-for-ada.yaml:31-89) as two redeemer arms; provenance header carries all §8-A1 fields plus twin-row, subject-choice, time-leg, role-relocation, gap and net-acceptance disclosures.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.abas
- Purpose (header): Translate CC-0182 (Marlowe example — financial swap; marlowe-cli role-based fixture swap-of-ada-for-ada.yaml, sha256 verified 01153ef6…2095b with shasum -a 256 this session) into an idiomatic locked-surface adabasic spending stand-in: reject-all fail-closed posture (ABA-22 rung b) over SELECT CASE REDEEMER, with full provenance/gap/net-relation disclosure in apostrophe comments (ABA-02, ABA-20, ABA-22, ABA-24).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.karda
- Purpose (header): Idiomatic locked-surface karda translation of the CU-182 financial-swap row. Source hash verified this session (shasum -a 256 on the pinned local file returned 01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b, equal to the ask's pre-verified value). The row is a marlowe-cli driver script plus one on-chain subject: the Marlowe swap contract AST in Initialize (yaml:35-89) under the pinned core semantics; that subject is what the artifact translates, per the CU-169/CU-172 same-family convention. The 30-ADA/25-ADA role-token swap is unenforceable soundly on the locked surface (no redeemer carrier, contradicting time fences, unsanctioned role/value traversal, no signer leg), so the artifact records every leg in the slash-comment header and takes the KRD-17(b) fail-closed posture: a 0b policy body, spendingValidator composition, explicit exportValidator registration, reviewer queued per KRD-19(1).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.clog
- Purpose (header): Idiomatic locked-surface CardaLog translation of the embedded Marlowe financial-swap contract (swap-of-ada-for-ada.yaml Initialize block, :36-89) as a two-stage spending validator; driver ops disclosed as off-chain choreography per CLG-18. Fail-closed posture (CLG-17b) with the source's own strict when-timeout fences spelled; net acceptance relation: stronger than the source.
- Provenance verified by lane: yes
