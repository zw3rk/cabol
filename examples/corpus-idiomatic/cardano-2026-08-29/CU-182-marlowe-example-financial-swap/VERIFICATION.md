# Verification — CU-182-marlowe-example-financial-swap

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.cabol | Contract: CU-182-MARLOWE-FINANCIAL-SWAP | Author: W6-CU-0182-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MarloweExampleFinancialSwap | params: [Ctx, PayoutHash] | body: [Marlowe semantics validator over the stage ABI]
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` (default and -O1, with `--params r37-batteries/CU-182.params.json`) exit 0 with artifacts shipped. Value battery r37-batteries/CU-182.json: 97 rows (20 accepts, 77 rejects) match the independently derived Marlowe semantics verdicts at default and -O1 through the pinned pluc (accepts include acc-s1-ada-provider-deposits-thirty, acc-s2-other-provider-deposits-swap-pays-both, acc-s1-batch-both-deposits-then-close, acc-s2-timeout-close-refunds-ada-provider-and-creator; rejects include rej-s1-amount-one-short, rej-s2-payouts-swapped, rej-s1-continuation-ada-short, rej-s1-deposit-hi-equals-timeout, rej-s2-payout-to-other-missing); runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-182.json.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu182, default and -O1)
- exit: 0
- mechanical state: 19-row wire battery PASS with the approved pluc at default and -O1 (6 accept/accept, 13 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 217, column 135-line 217, column 153: unknown function `SwapDepositApplies`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.clog:349:10-349:10: invalid character `<`: expected the `<=` comparison operator

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
