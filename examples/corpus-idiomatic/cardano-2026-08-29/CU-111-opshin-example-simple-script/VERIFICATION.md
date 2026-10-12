# Verification — CU-111-opshin-example-simple-script

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.abas:60:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol:109:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.cabol:109:36: Syntax error |  109 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyw

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog:99:47-99:47: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: OpshinExampleSimpleScript | params: [Context] | body: [require; accept]

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: script-tree-parameter bullet sharpened — split verdict: tree-shape parameter stays structure-valued (SUB-PARAM-1 DATA ONLY, CC-0238 posture), the leaf's signer value is exactly the PAS-26 shape (PaymentKeyHash through SignedBy, probe-measured). Artifact bytes NOT touched.
