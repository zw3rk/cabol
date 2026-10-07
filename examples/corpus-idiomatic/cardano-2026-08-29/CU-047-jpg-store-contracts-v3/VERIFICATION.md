# Verification — CU-047-jpg-store-contracts-v3

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.abas:48:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.cabol:90:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.cabol:90:36: Syntax error |   90 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword '0' | Did you mean 'IF

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog:89:41-89:41: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: JpgStoreContractsV3 | params: [Context] | body: [case]

## R1 K3 provenance

- CU-047-jpg-store-contracts-v3.karda: combinator datum reference retargeted ListingDatumV1.ListingDatum -> ListingDatumV1.Listing (the module's declared tag-0 record; the stated guard reads only the declared owner field); karda check now exits 0 (was KARD-E2830 at line 61).
