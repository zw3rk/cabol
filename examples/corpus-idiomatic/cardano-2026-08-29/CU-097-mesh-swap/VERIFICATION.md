# Verification — CU-097-mesh-swap

- date: 2026-09-26 (W2 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.abas:52:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.cabol:84:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.cabol:84:36: Syntax error |   84 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword '0' | Did you mean 'IF'? |   84 |        01 SCRIPT-CONTEXT       USAGE DAT

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.clog:71:28-71:28: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MeshSwap | params: [Context] | body: [case]

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): no artifact change — correct posture. The Cancel guard's datum key `initiator` is outside the installed SwapDatumV1 declared set (the mined CU-056 12-field shape; the mesh shape is recorded only as an alternate with no field list pinned); no declared field can carry the signer-key slot, so the row is recorded-gap: KRD-06's located refusal stands, LIMITATIONS.md karda section sharpened with the blocking form and the unblocking controller decision.
