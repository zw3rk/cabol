# Verification — CU-175-marlowe-example-guaranteed-coupon-bond

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.cabol | Contract: CU-175-MARLOWE-GUARANTEED-COUPON-BOND | Author: W6-CU-0175-CABOL

- controller r1 gate note: 2026-09-30 r1 gate: header pins (source-path, source-sha256) were wrapped across two lines; joined onto the token lines — joined values verified equal to units.jsonl of record, digests re-taken post-fix (coverage controller_fix).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MarloweExampleGuaranteedCouponBond | params: [Ctx, PayoutHash] | body: [Marlowe semantics validator over the stage ABI]
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` (default and -O1, with `--params r37-batteries/CU-175.params.json`) exit 0 with artifacts shipped. Value battery r37-batteries/CU-175.json: 219 rows (44 accepts, 175 rejects) match the independently derived Marlowe semantics verdicts at default and -O1 through the pinned pluc (accepts include acc-s1-honest, acc-s2-honest, acc-s5-honest, acc-s1-batch-full-cycle-in-one-transaction, acc-s2-timeout-closes-and-refunds; rejects include rej-s1-amount-one-short, rej-s3-payout-GuarantorRoleToken-split-in-two-outputs, rej-s2-continuation-ada-short, rej-s3-deposit-hi-equals-timeout, rej-s5-creator-refund-missing); runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-175.json.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu175, default and -O1)
- exit: 0
- mechanical state: 22-row wire battery PASS with the approved pluc at default and -O1 (10 accept/accept, 12 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (frozen compiler, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-175-marlowe-example-guaranteed-coupon-bond`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-175-marlowe-example-guaranteed-coupon-bond.json: 31 rows, every artifact verdict equals the pluc verdict at default and -O1 (27 MATCH + 4 disclosed DIFFs: 7 original accepts, 24 original rejects), claim PARTIAL.
- checker: `scripts/test/family/check_karda_corpus_records.py --check --units CU-175`. The original is a marlowe-cli YAML scenario: the unit-wire rule derives no shapes for a `.yaml` source (unsupported wire extension), so the datum-carrying rows cannot be wired by this unit's files alone; the datum type MarloweData lives in the pinned Semantics.hs (420-425, 1039), not in the scenario file.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-175-marlowe-example-guaranteed-coupon-bond.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 64-row battery PASS (15 accept / 49 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 12 predicate(s))

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
