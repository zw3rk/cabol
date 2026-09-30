# SOURCE — CU-176-marlowe-example-cfd-with-oracle

- **Corpus row id:** CC-0176
- **Contract:** Marlowe example — CFD with oracle
- **Category / wave:** Oracle / derivatives / W6
- **Source repo (upstream):** marlowe-lang/marlowe-cardano
- **Pinned commit:** 99f432d8ef9dbd1b52b7fa089254de15913b490f
- **Source path:** marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml
- **Source sha256:** b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W6 (T-19 selection: waves/W6-selection.md). Controller pre-resolved and hash-verified
provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.cabol
- Purpose (header): Idiomatic CABOL translation of the Marlowe CFD-with-oracle contract (row CC-0176) under the locked surface: a four-state spending validator (await party margin / counterparty margin / ADA-USD report / USD-ADA report) with per-state redeemer dispatch, strict/inclusive Marlowe timing-fence mapping, deposit-equality and choice-bounds legs, role-token authorization, continuation-restatement and conservation probes, and the settlement/close tree covered by keyed fail-closed legs per CBL-28(b). Follows the CU-171 sibling (same contract family, same pinned semantics module) as the W6 Marlowe convention anchor.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.pascard
- Purpose (header): Idiomatic pascard rendering of the Marlowe contract-for-differences-with-oracle row (CC-0176, W6). Source hash verified this session: `shasum -a 256` on the pinned file returned b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956, matching the ask. The artifact renders the Initialize-inlined Marlowe state machine (source :41-191) under PAS-17 shell 2 (program/params/purpose/consts/datum record/input enum), the CU-170/CU-171 sibling arrangement: four redeemer constructors in when-arm order, SignedBy guards, and StartsAtOrAfter window-open gates; the full gap register and the PAS-19 net-acceptance relation (weaker + one incommensurable axis) live in the provenance header, as in the other W6 Marlowe cells.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.abas
- Purpose (header): Idiomatic AdaBasic rendering of the Marlowe CFD-with-oracle (CC-0176, marlowe-cli inline role-based CLI test). The source is a Marlowe contract definition, so per the W6 model-translation-track convention (CU-169/171/175 precedent) the artifact renders the contract's on-chain policy as a locked-surface spending stand-in: SELECT CASE REDEEMER over the Marlowe InputContent constructors, every leg failing closed with one REJECT message per leg, and the full scenario/contract/semantics mapping disclosed in provenance comments with line-cited evidence.
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.karda
- Purpose (header): Idiomatic karda translation of the Marlowe contract-for-differences-with-oracle row onto the locked surface: one spendingValidator over the MarloweData datum mirror whose policy is documented fail-closed (0b), with every source arm, scenario trace, and inexpressible leg cited to the source yaml and the pinned Marlowe semantics, following the accepted W6 sibling precedent (CU-169/170/171/172/174/175).
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.clog
- Purpose (header): Idiomatic CardaLog (locked-surface) model translation of the Marlowe CFD-with-oracle example: a four-stage margin-deposit + dual-oracle-choice contract-for-differences, translated as a labelled model per the W6 track. Four fail-closed legs (party margin, counterparty margin, ADA/USD report, USD/ADA report) spell the expressible time gates/fences and route the inexpressible role-authorization/custody/relock/settlement checks through no-clause carriers; net acceptance relation stronger than the source.
- Provenance verified by lane: yes
