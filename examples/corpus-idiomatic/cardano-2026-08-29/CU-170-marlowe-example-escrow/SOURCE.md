# SOURCE — CU-170-marlowe-example-escrow

- **Corpus row id:** CC-0170
- **Contract:** Marlowe example — Escrow
- **Category / wave:** Escrow / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/escrow.yaml
- **Source sha256:** 5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol
- Purpose (header): Translate the Marlowe Playground escrow (marlowe-cli role-based escrow.yaml, CC-0170) into an idiomatic cabol spending validator under the locked surface: the four nested When fences, role-token authorization, choice bounds, internal/external pays and closes become a 4-stage machine (datum Constr 0 (stage)) driven by a disclosed redeemer encoding (IDeposit / IChoice / timeout), with CBL-26/CBL-28 disclosures and net-acceptance sentence in the banner.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.pascard
- Purpose (header): Idiomatic pascard rendering of the Marlowe example Escrow (CC-0170) under the locked surface: PAS-17 shell 2, seven-input redeemer dispatch (1 deposit + 6 singleton-range choices), role-token→datum-signer relocation, ValuePaidToAtLeast payout legs; net acceptance relation neither weaker nor stronger in general (per-arm directions stated in the header).
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.abas
- Purpose (header): SPENDING
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.karda
- Purpose (header): Idiomatic locked-surface Karda translation of the Marlowe escrow (marlowe-cli role-based CLI test escrow.yaml). The row's one on-chain subject - the escrow contract AST in Initialize (yaml:41-136) - is rendered as a spendingValidator artifact over a MarloweDataV1 datum mirror; posture is fail-closed (KRD-17(b), 0b) per the same-wave CU-169 sibling precedent, with every source obligation stated in mapping comments and the net acceptance relation recorded (strictly stronger: rejects every transaction).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.clog
- Purpose (header): spending (the embedded Marlowe contract is applied by spending the Marlowe contract UTxO; any other purpose is ordinary clause failure of the spending_script head, LD-D1/CLG-03).
- Provenance verified by lane: yes
