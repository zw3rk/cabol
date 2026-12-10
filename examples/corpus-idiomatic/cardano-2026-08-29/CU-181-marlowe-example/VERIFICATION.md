# Verification — CU-181-marlowe-example

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol | Contract: CU-181-MARLOWE-STRUCTURED-PRODUCTS | Author: W7-CU-0181-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-181.py --uid CU-181` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-181-marlowe-example.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 6 (3 per level: close-shaped A/R gap REJECT, repay-before-premium R/R wire REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): db2153c4507d22ce7894f8e45eb5d7f071a4e995cf19055857e5ecb9b3bad77a (-O1): 62c6cc09bf9547eb84538e9a92ea2bc8b3c46a7a895c8900815d107819827de6.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: MarloweExampleReverseConvertible | params: [Context] | body: [case]

- controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the
  stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was
  performed on this file (an earlier version of this note wrongly claimed one).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-181: BASE-vs-HEAD agree (pinned pluc, default and -O1, 25 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-181.prefail value-proves the pre-r27 form fail-open (face arm accepts with no strike deposit, arms fire out of order, fences dropped); exact-amount/state/choice legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (249:15), no artifact. R27 battery CU-181.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu181, default and -O1)
- exit: 0
- mechanical state: 24-row wire battery PASS with the approved pluc at default and -O1 (8 accept/accept, 16 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 237, column 137-line 237, column 158: unknown function `MarloweDepositApplies`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.clog:503:10-503:10: invalid character `<`: expected the `<=` comparison operator

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Builder parameters (issuePrice, strike, ratio, barrier, fixing, maturi...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
