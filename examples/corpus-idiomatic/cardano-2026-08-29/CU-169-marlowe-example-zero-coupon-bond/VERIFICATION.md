# Verification — CU-169-marlowe-example-zero-coupon-bond

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-169-marlowe-example-zero-coupon-bond/CU-169-marlowe-example-zero-coupon-bond.cabol | Contract: CU-169-MARLOWE-ZERO-COUPON-BOND | Author: W6-CU-0169-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-169.py --uid CU-169` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-169-marlowe-example-zero-coupon-bond.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 12 (6 per level: s0-timeout-close A/A wire ACCEPT, s1-timeout-close A/A wire ACCEPT, lender-deposit A/R gap REJECT, borrower-deposit A/R gap REJECT, repay-before-loan R/R wire REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): 2e1a7cf5b0b22d8346f43f791fcc23777a9775126b00f7bb5c48fe0ff163f323 (-O1): f3b7ca35ed219149adf32cd2cceca77ca89acfb52b1cf461e7433cd4ca214197.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30 post-revise)
- diagnostic: name: MarloweExampleZeroCouponBond | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-169: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-169.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (155:15), no artifact. R27 battery CU-169.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu169, default and -O1)
- exit: 0
- mechanical state: 22-row wire battery PASS with the approved pluc at default and -O1 (7 accept/accept, 15 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- Wave 3f (FAITHFUL): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen karda executable (da5efcf70); exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 35-row battery, 7 original accepts, 28 original rejects, 35 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-169-marlowe-example-zero-coupon-bond.log). Rows: 35 tested. Example accept row accept-both-deposits-one-transaction; example reject row reject-lender-deposit-at-timeout-boundary. Every verdict was derived from the pinned Marlowe semantics (Semantics.hs computeTransaction :815-837, fixInterval :447-463, reduceContractStep :620-630, applyAction :683-708, applyAllInputs :758-790) and the scenario contract (zero-coupon-bond.yaml); the Marlowe V1 validator output checks are outside the pin.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 57-row battery PASS (9 accept / 48 reject matched, 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 10 predicate(s))

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-ROLE-CURRENCY (MarloweParams{rolesCurrency}) and WS-OWN-HASH are CB...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
