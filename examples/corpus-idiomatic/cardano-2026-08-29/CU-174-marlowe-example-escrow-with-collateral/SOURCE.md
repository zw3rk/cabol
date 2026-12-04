# SOURCE — CU-174-marlowe-example-escrow-with-collateral

- **Corpus row id:** CC-0174
- **Contract:** Marlowe example — Escrow with collateral
- **Category / wave:** Escrow / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml
- **Source sha256:** 4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.cabol
- Purpose (header): Spending validator playing the Marlowe escrow-with-collateral term (Initialize source, yaml 39-149): five When fences, three deposits (seller/buyer collateral 10 ADA, price 50 ADA), buyer notice (alright closes / report advances), seller response (confirm closes / dispute pays 10+10 ADA externally to the mediator), every timeout continuation Close. The compiled marlowe-semantics validator ships precompiled (Scripts.hs:9-10), so the policy is rendered from the pinned reference semantics (Semantics.hs, Semantics/Types.hs, read this session at the row pin).
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.pascard
- Purpose (header): spending
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.abas
- Purpose (header): Idiomatic locked-surface adabasic record of the Marlowe escrow-with-collateral row: a fail-closed (reject-all) validator that discloses the full five-stage when-tree policy in provenance comments, mirroring the accepted W4 state-machine posture (CU-141/142/145/146) that the in-flight W6 Marlowe siblings (CU-169/170/171) also follow.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.karda
- Purpose (header): Idiomatic locked-surface Karda translation of the Marlowe escrow-with-collateral example (CC-0174): the row's on-chain subject (the Marlowe contract AST in Initialize, yaml:38-149) is composed as a PlutusV3.spendingValidator over an imported MarloweDataV1 datum module with a disclosed fail-closed (reject-all) policy; full provenance, arm narration, mapping, gap record, and net-acceptance sentence live in the slash-comment header per KRD-02/15/17, following the accepted CU-169/170/171/172 W6 sibling conventions.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.clog
- Purpose (header): spending
- Provenance verified by lane: yes
