# Verification — CU-174-marlowe-example-escrow-with-collateral

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.cabol | Contract: CU-174-MARLOWE-ESCROW-WITH-COLLATERAL | Author: W6-CU-0174-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-174.py --uid CU-174` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-174-marlowe-example-escrow-with-collateral.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 10 (5 per level: s0-close A/A wire ACCEPT, s1-close A/R gap REJECT, seller-deposit A/R gap REJECT, buyer-before-seller R/R wire REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): ccf4b08b8c132faa015848e0d877c9e3c9dec78e67c7ef5d2997402d56a602f9 (-O1): e14e4929ea2095c79c03cf3931d3de77171c691c095cab169be3807115da3c60.

- controller r1 gate note: 2026-09-30 r1 gate: header pins (source-path, source-sha256) were wrapped across two lines; joined onto the token lines — joined values verified equal to units.jsonl of record, digests re-taken post-fix (coverage controller_fix).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MarloweExampleEscrowWithCollateral | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-6.json CU-174: BASE-vs-HEAD agree (pinned pluc, default and -O1, 36 contexts with 12 documented partial-twin flips (see pairs file allow_flip)).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-174.prefail value-proves the pre-r27 form fail-open (deposit arms accept with no deposit, every arm drops its timeout fence, payouts AtLeast-vs-exact); exact-amount/into-account/timeout legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (183:15), no artifact. R27 battery CU-174.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu174, default and -O1)
- exit: 0
- mechanical state: 27-row wire battery PASS with the approved pluc at default and -O1 (12 accept/accept, 15 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (frozen compiler, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-174-marlowe-example-escrow-with-collateral`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-174-marlowe-example-escrow-with-collateral.json: 35 rows, every artifact verdict equals the pluc verdict at default and -O1 (31 MATCH + 4 disclosed DIFFs: 8 original accepts, 27 original rejects), claim PARTIAL.
- checker: `scripts/test/family/check_karda_corpus_records.py --check --units CU-174`. The original is a marlowe-cli YAML scenario: the unit-wire rule derives no shapes for a `.yaml` source (unsupported wire extension), so the datum-carrying rows cannot be wired by this unit's files alone; the datum type MarloweData lives in the pinned Semantics.hs (420-425, 1039), not in the scenario file.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-174-marlowe-example-escrow-with-collateral.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 65-row battery PASS (18 accept / 47 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 13 predicate(s))

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
