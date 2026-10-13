# Verification — CU-052-cip-113-programmable-tokens-core

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.cabol:125:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-p

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: Cip113ProgrammableTokensCore

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.abas:93:1: [ABAS-E2101] TARGET requires a dotted target name

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.clog:84:51-84:51: invalid character '['

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).
