# Verification — CU-176-marlowe-example-cfd-with-oracle

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.cabol | Contract: CU-176-MARLOWE-CFD-WITH-ORACLE | Author: W6-CU-0176-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-176.py --uid CU-176` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-176-marlowe-example-cfd-with-oracle.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 10 (5 per level: s0-close A/A wire ACCEPT, s0-step A/R gap REJECT, counter-before-party R/R wire REJECT, later-step A/R gap REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): e11b621879f7c6e087d045b27d3323ad97cc8cecc8f8bb462f0c8db74a6c5ecd (-O1): b708e008a5c8fd65f106000c1be0adfdc1665e4f1875a26cb48c43d0130ad51a.

- controller r1 gate note: 2026-09-30 r1 gate: header source-path was wrapped across two lines; joined onto the token line — joined value verified equal to units.jsonl of record, digest re-taken post-fix (coverage controller_fix).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30 post-revise)
- diagnostic: name: MarloweExampleCfdWithOracle | params: [Ctx, PayoutHash] | body: [Marlowe semantics validator over the stage ABI]
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` (default and -O1, with `--params r37-batteries/CU-176.params.json`) exit 0 with artifacts shipped. Value battery r37-batteries/CU-176.json: 191 rows (51 accepts, 140 rejects) match the independently derived Marlowe semantics verdicts at default and -O1 through the pinned pluc (accepts include acc-s1-honest, acc-s2-honest, acc-s6-decrease-pays-party-16m, acc-s6-increase-pays-counterparty-20m-cap, acc-s1-batch-full-cycle-in-one-transaction; rejects include rej-s1-amount-one-short, rej-s4-choice-above-bound, rej-s6-payout-PartyRoleToken-one-short, rej-s2-deposit-hi-equals-timeout, rej-s6-settlement-paid-to-wrong-side); runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-176.json.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu176, default and -O1)
- exit: 0
- mechanical state: 22-row wire battery PASS with the approved pluc at default and -O1 (8 accept/accept, 14 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- Wave 3f (FAITHFUL): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen karda executable (da5efcf70); exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 61-row battery, 19 original accepts, 42 original rejects, 61 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-176-marlowe-example-cfd-with-oracle.log). Rows: 61 tested. Example accept row accept-full-run-one-tx; example reject row reject-price-out-of-bounds-high. Every verdict was derived from the pinned Marlowe semantics (Semantics.hs computeTransaction :815-837, fixInterval :447-463, reduceContractStep :620-650, applyAction :683-708, applyAllInputs :758-790) and the scenario contract (contract-for-differences-with-oracle.yaml); the Marlowe V1 validator output checks are outside the pin.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-176-marlowe-example-cfd-with-oracle.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 65-row battery PASS (20 accept / 45 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 13 predicate(s))

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Deployment placeholders WS-ROLE-CURRENCY and WS-OWN-HASH (CBL-30(3), V...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
