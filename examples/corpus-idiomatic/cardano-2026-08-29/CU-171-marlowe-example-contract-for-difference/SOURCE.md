# SOURCE — CU-171-marlowe-example-contract-for-difference

- **Corpus row id:** CC-0171
- **Contract:** Marlowe example — Contract for difference
- **Category / wave:** Contract for difference / derivatives / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml
- **Source sha256:** d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.cabol
- Purpose (header): Model translation of the Marlowe contract-for-difference (party 20 ADA margin, counterparty 30 ADA margin, oracle price in two windows, capped-difference settlement, timeout closes) onto the locked cabol spending-validator surface, following the CU-169 cabol sibling's method: Marlowe-state datum pinned per reachable position (Constr 0-3), model redeemer alphabet (2 IDeposits, 2 IChoices, timeout-close tag 4), per-state x per-input dispatch with deposit/choice equality legs (applyAction), role-token authorization (value-spent-of-asset), strict endTime<timeout fences plus wait and two-leg close fences on tx-valid-from/to, conservation and continuation-restatement legs, and keyed fail-closed legs for the unreadable continuation state tag, settlement payout pin, and funded-close refund pin.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.pascard
- Purpose (header): Idiomatic pascard translation of the CU-171 Marlowe contract-for-difference under the locked surface: a single spending program (PAS-17 shell 2, CU-170 arrangement) with a 4-constructor input enum, datum-relocated role authorization, inclusive window-open StartsAtOrAfter gates, and every inexpressible source leg recorded as a capability gap in the provenance header. Source sha256 verified in-session (d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b, matches the ask).
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.abas
- Purpose (header): Idiomatic adabasic translation of the Marlowe contract-for-difference example (marlowe-cli inline role-based CLI test, corpus row CC-0171, Apache-2.0): the embedded Marlowe contract definition (contract-for-differences.yaml:36-182) rendered as a locked-surface spending stand-in under the CU-169/CU-170 same-repo reject-all posture — SELECT CASE REDEEMER over the InputContent constructors, every leg fail-closed with one REJECT message per leg, full provenance and net-acceptance disclosure in the apostrophe notes.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.karda
- Purpose (header): Spending. The row is a marlowe-cli driver scenario whose only on-chain subject is the Marlowe contract-for-difference contract AST embedded in Initialize (contract-for-differences.yaml:36-182), applied by the generic Marlowe V1 spending validator; all margins, choice names/bounds and timeouts travel in the MarloweData datum.
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.clog
- Purpose (header): Idiomatic cardalog model translation of the Marlowe contract-for-differences example (marlowe-cli inline test, CC-0171) under the locked surface: a spending validator modeling the embedded Marlowe CFD (two role-token margins, two oracle price windows, capped loser-pays settlement) as a stage-datum + redeemer-tag Horn program with every expressible time gate spelled and every gapped check carried by declared no-clause carriers — CLG-17(b) fail-closed, net relation stronger than the source.
- Provenance verified by lane: yes
