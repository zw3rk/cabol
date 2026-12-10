# Verification — CU-182-marlowe-example-financial-swap

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.cabol | Contract: CU-182-MARLOWE-FINANCIAL-SWAP | Author: W6-CU-0182-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-182.py --uid CU-182` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-182-marlowe-example-financial-swap.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 10 (5 per level: stage1-close A/A wire ACCEPT, offer-deposit A/R gap REJECT, counter-before-offer R/R wire REJECT, notify-corner A/R gap REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): f0292f78b1ffa5905c61a8ef05236c853b074679aaed3a0f2ce46a6674d17fcf (-O1): e27f648b2f06baadf6c374274d687526fa61a80cc0261404a065a9e8422e41e0.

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

- Wave 3f (FAITHFUL): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen karda executable (da5efcf70); exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 38-row battery, 8 original accepts, 30 original rejects, 38 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-182-marlowe-example-financial-swap.log). Rows: 38 tested. Example accept row accept-both-deposits-one-transaction; example reject row reject-ada-deposit-at-timeout-boundary. Every verdict was derived from the pinned Marlowe semantics (Semantics.hs computeTransaction :815-837, fixInterval :447-463, reduceContractStep :620-630, applyAction :683-708, applyAllInputs :758-790) and the scenario contract (swap-of-ada-for-ada.yaml); the Marlowe V1 validator output checks are outside the pin.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 60-row battery PASS (9 accept / 51 reject matched, 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 10 predicate(s))

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
