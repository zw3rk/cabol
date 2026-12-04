# SOURCE — CU-172-marlowe-example-atomic-swap

- **Corpus row id:** CC-0172
- **Contract:** Marlowe example — Atomic swap
- **Category / wave:** Peer-to-peer swap / W6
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

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol
- Purpose (header): W6 model-translation cell: the Marlowe atomic swap (marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml, sha256 verified this session: 01153ef6…2095b) rendered as one idiomatic cabol spending validator under the locked surface (CBL-01..CBL-30, LOCK/PHASE8 boundary). The Initialize source (yaml 36-89) is the on-chain subject; marlowe-cli wallet choreography is dropped per CBL-29 with disclosure in the banner.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.pascard
- Purpose (header): Translation of corpus row CC-0172 (Marlowe 'Swap of ADA for ADA' atomic swap, marlowe-cli driver swap-of-ada-for-ada.yaml @ 99f432d8ef9d, sha256 verified 01153ef6...2095b) into idiomatic PasCard under the locked surface. The pinned row's only on-chain content is the Marlowe contract inlined in the Initialize source (yaml:36-89): Ada provider deposits 30 ADA into their own role account, Other provider deposits 25 ADA into theirs, whereupon the contract pays 30 ADA to Other provider and 25 ADA to Ada provider before close. Rendered as one spending program (PAS-17 shell 2, the CU-170/CU-171 arrangement) with a two-constructor input enum in source arm order, role tokens relocated to datum key hashes (PAS-21(3)), pay legs as ValuePaidToAtLeast (PAS-12), amounts as typed consts (CU-170/CU-205 form), all gaps disclosed in the provenance header with the net acceptance relation (PAS-19).
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.abas
- Purpose (header): Marlowe atomic swap (swap-of-ada-for-ada.yaml, When/When/Pay/Pay/Close: 30 ADA deposit by role Ada provider, then 25 ADA by role Other provider, then the two cross-pays, both timeouts closing) rendered as a locked-surface spending stand-in: bare-REDEEMER SELECT CASE with fail-closed REJECT arms per deposit class, per the CU-169 same-repo W6 template.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.karda
- Purpose (header): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.clog
- Purpose (header): Idiomatic cardalog translation of the Marlowe atomic swap (swap-of-ada-for-ada.yaml): a two-stage role-token swap — the Ada provider role deposits 30000000 lovelace into its own account, then the Other provider role deposits 25000000, whereupon the contract cross-pays both principals and closes. Translated as a labelled model-translation-track artifact on the locked surface: module cu172_marlowe_example_atomic_swap exporting atomic_swap_spend/1, datum module swap_state_v1 with two stage constructors, a two-tag redeemer alphabet, per-stage strict before-timeout fences over tx_validity_start/2, and both legs CLG-17(b) fail-closed through no-clause carriers. Header carries the full provenance, subject-selection, gap-register, posture, and net-acceptance records per the W6 sibling convention (CU-169/170/171).
- Provenance verified by lane: yes
