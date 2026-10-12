# Verification — CU-207-gimbalabs-helios-faucet

- date: 2026-09-23 (re-run 2026-09-24 after w1-r2 final correction R2-F-1: shell 4 CU-084-exact; EXIT=0 as the reviewer measured)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.abas:45:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol:96:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol:96:36: Syntax error |   96 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword '0' | Did you mean

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.clog:72:42-72:42: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard:68:8: error: [PASC-E2306] context parameter "Context" is declared but never read: require Context.Tx.SignedBy(…) / Context.Validity.StartsAtOrAfter(…) names it, or drop the script-argument binding

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, R2 fix round): cabol LIMITATIONS bullet derived at the R2 fix round (the round-1 SS1 mesh missed this gated (a)-home bullet; review finding 2) — the "ACCESS_TOKEN_SYMBOL/FAUCET_TOKEN_SYMBOL … unreferenced PIC X(28) VALUE SPACES parameters" bullet now carries the appended R4-P2 terminal note: the declared WS-ACCESS-TOKEN-SYMBOL/WS-FAUCET-TOKEN-SYMBOL carriers (.cabol:84-85) named as the dead-consumer residual (unreferenced; their only consumers are the recorded SPV value-lookup gap legs — a declared-but-unconsumed parameter adds sidecar obligation, not capability; the CU-031 wallet_script_hash class). Zero artifact bytes (accepted row, goal §0.7); LIMITATIONS.md and this provenance line are the only changes in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).
