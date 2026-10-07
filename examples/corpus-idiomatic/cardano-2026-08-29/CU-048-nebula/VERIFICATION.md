# Verification — CU-048-nebula

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.cabol:136:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.cabol:136:36: Syntax error

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: Nebula

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.abas:69:1: [ABAS-E2101] TARGET requires a dotted target name

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.clog:121:25-121:25: invalid character '['

## R1 K3 provenance

- CU-048-nebula.karda: import swapped TradeDatumV1 -> NebulaTradeDatumV1 and reference retargeted to NebulaTradeDatumV1.NebulaTradeDatum (the module declaring tag 0 with the single owner field the Cancel guard reads; the two-constructor listing/bid sum stays owned by sibling TradeDatumV1); datum-module paragraph and policy comment updated to name the resolved module/type; karda check now exits 0 (was KARD-E2830 at line 145).
