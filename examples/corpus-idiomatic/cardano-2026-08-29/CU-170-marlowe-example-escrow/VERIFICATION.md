# Verification — CU-170-marlowe-example-escrow

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol | Contract: CU-170-MARLOWE-ESCROW | Author: W6-CU-0170-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-170.py --uid CU-170` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-170-marlowe-example-escrow.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 8 (4 per level: case-close A/R gap REJECT, buyer-deposit A/R gap REJECT, choice-at-stage-1 R/R wire REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): 831dd69fa44859e32ae08150638a178cd03bd9bdf82f41c0b84f751e906a5085 (-O1): e0d3fc5bad0c5206656e62cac9ea1448a49d4bf5dcf2a1030bd59debf25b77b4.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MarloweExampleEscrow | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-6.json CU-170: BASE-vs-HEAD agree (pinned pluc, default and -O1, 39 contexts with 15 documented partial-twin flips (see pairs file allow_flip)).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-170.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (143:15), no artifact. R27 battery CU-170.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu170, default and -O1)
- exit: 0
- mechanical state: 27-row wire battery PASS with the approved pluc at default and -O1 (11 accept/accept, 16 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- Wave 3f (FAITHFUL): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen karda executable (da5efcf70); exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 50-row battery, 14 original accepts, 36 original rejects, 50 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-170-marlowe-example-escrow.log). Rows: 50 tested. Example accept row accept-full-dispute-path-one-tx; example reject row reject-everything-alright-chosen-1. Every verdict was derived from the pinned Marlowe semantics (Semantics.hs computeTransaction :815-837, fixInterval :447-463, reduceContractStep :620-630, applyAction :683-708, applyAllInputs :758-790) and the scenario contract (escrow.yaml); the Marlowe V1 validator output checks are outside the pin.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-170-marlowe-example-escrow.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 65-row battery PASS (16 accept / 49 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 13 predicate(s))

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH/WS-ROLE-POLICY/WS-PAYOUT-ADDR are VALUE SPACES placeholder...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
