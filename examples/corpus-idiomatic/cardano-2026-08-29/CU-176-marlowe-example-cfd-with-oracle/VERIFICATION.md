# Verification — CU-176-marlowe-example-cfd-with-oracle

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.cabol | Contract: CU-176-MARLOWE-CFD-WITH-ORACLE | Author: W6-CU-0176-CABOL

- controller r1 gate note: 2026-09-30 r1 gate: header source-path was wrapped across two lines; joined onto the token line — joined value verified equal to units.jsonl of record, digest re-taken post-fix (coverage controller_fix).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30 post-revise)
- diagnostic: name: MarloweExampleCfdWithOracle | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-176: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-176.prefail value-proves the pre-r27 form fail-open (margin arms accept with no deposit, price values uncarried); deposit-equality/choice-value legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (211:15), no artifact. R27 battery CU-176.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu176, default and -O1)
- exit: 0
- mechanical state: 22-row wire battery PASS with the approved pluc at default and -O1 (8 accept/accept, 14 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 256, column 5-line 256, column 32: unknown function `MarloweStepAdvancesContract`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.clog:470:10-470:10: invalid character `<`: expected the `<=` comparison operator

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Deployment placeholders WS-ROLE-CURRENCY and WS-OWN-HASH (CBL-30(3), V...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
