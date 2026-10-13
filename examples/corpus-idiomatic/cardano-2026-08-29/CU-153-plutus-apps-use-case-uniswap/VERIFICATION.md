# Verification — CU-153-plutus-apps-use-case-uniswap

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock (re-gated post w4-r1-revise 2026-09-28)
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.cabol:331:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-c

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseUniswap
- controller r1 gate fix (2026-09-28): fresh fix lane repaired the grammar defect flagged by this gate
  (CU-146: second enum removed — the grammar admits one action type; CU-150: invented bare
  `require Datum.x >= 0` requirements removed, legs recorded fail-open; CU-153: reserved-word
  constructor `Add` renamed `AddLiquidity`, wire tag unchanged). Controller re-gated: exit 0 parsed-clean.
  Recorded here and in the coverage row; senior reviewers re-review the final bytes.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.abas:120:1: [ABAS-E2101] TARGET requires a dotted target name

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.clog:244:47-244:47: invalid character '['

## R1 K3 provenance

- CU-153-plutus-apps-use-case-uniswap.karda: combinator datum reference retargeted UniswapDatumV1.UniswapDatum -> UniswapDatumV1.uniswap_pool (the module declares the source's own two-constructor sum uniswap_factory/uniswap_pool; the Pool record is the arm the spending face's dispatched rows read); policy reads no datum field, net relation unchanged (0b fail-closed); datum-module paragraph updated; karda check now exits 0 (was KARD-E2830 at line 268).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters usCoin/c plus the own script hash relocated to CB...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): cabol LIMITATIONS bullet sharpened — the byte-ORDERING relational (FUNCTION LT-BYTES/LE-BYTES) landed 2026-06-15 (cd0eadb06) and is attested in accepted CU-043; the row's residual is the operand class (policy-map enumeration), not the ordering form; artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.
