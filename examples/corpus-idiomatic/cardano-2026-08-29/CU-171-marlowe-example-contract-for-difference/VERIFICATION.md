# Verification — CU-171-marlowe-example-contract-for-difference

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-171-marlowe-example-contract-for-difference/CU-171-marlowe-example-contract-for-difference.cabol | Contract: CU-171-MARLOWE-CONTRACT-FOR-DIFFERENCE | Author: W6-CU-0171-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-171.py --uid CU-171` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-171-marlowe-example-contract-for-difference.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 12 (6 per level: s0-close A/A wire ACCEPT, party-deposit A/R gap REJECT, counter-before-party R/R wire REJECT, c4-close A/R gap REJECT, deposit A/R gap REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): 62e96a9eb1edd91060037d88e09fc9ad19b4e8acdc916f98b8ed7a94c40266b2 (-O1): d1f90ed5c6d7e29ecbf536bd13d785df985f7070359e0e8a2c3813eff55db36b.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MarloweExampleContractForDifference | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-171: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-171.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (189:15), no artifact. R27 battery CU-171.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu171, default and -O1)
- exit: 0
- mechanical state: 23-row wire battery PASS with the approved pluc at default and -O1 (8 accept/accept, 15 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- Wave 3f (FAITHFUL): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen karda executable (da5efcf70); exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 56-row battery, 16 original accepts, 40 original rejects, 56 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-171-marlowe-example-contract-for-difference.log). Rows: 56 tested. Example accept row accept-full-run-one-tx; example reject row reject-reduction-chain-hits-straddled-timeout. Every verdict was derived from the pinned Marlowe semantics (Semantics.hs computeTransaction :815-837, fixInterval :447-463, reduceContractStep :620-630, applyAction :683-708, applyAllInputs :758-790) and the scenario contract (contract-for-differences.yaml); the Marlowe V1 validator output checks are outside the pin.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-171-marlowe-example-contract-for-difference.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 60-row battery PASS (17 accept / 43 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 13 predicate(s))

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
