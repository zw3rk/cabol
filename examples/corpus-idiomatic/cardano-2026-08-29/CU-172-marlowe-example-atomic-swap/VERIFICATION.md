# Verification — CU-172-marlowe-example-atomic-swap

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `_build/default/src/cabol.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-172-marlowe-example-atomic-swap/CU-172-marlowe-example-atomic-swap.cabol | Contract: CU-172-MARLOWE-ATOMIC-SWAP | Author: W6-CU-0172-CABOL
- Wave 3f-A battery (Stage-A author, 2026-12-09): `python3 /tmp/w3f-A/verify_CU-172.py --uid CU-172` (mirrors scripts/run_cabol_corpus_batteries.py: compile default and -O1 with --params CU-172-marlowe-example-atomic-swap.params.json; pluc verdict rc 0 = ACCEPT, rc 6 = REJECT; PASS = observed == expect_cabol): rows 10 (5 per level: stage1-close A/A wire ACCEPT, offer-deposit A/R gap REJECT, counter-before-offer R/R wire REJECT, swap-step A/R gap REJECT, minting-purpose R/R purpose REJECT), failures 0, RESULT PASS at both levels. Compiled UPLC sha256 (default): b5a07a9d38daf0c5df7c30ed0fbd6b8fe8c2ad3022e85f360da741f0f34fb63b (-O1): 147190993d8dc57b468b1f738f37a0a666a843e41525333419fed2604448f9aa.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MarloweExampleAtomicSwap | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-6.json CU-172: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts with 2 documented partial-twin flips (see pairs file allow_flip)).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-172.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (202:15), no artifact. R27 battery CU-172.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile --params <sidecar> [-O 1] <artifact>` (battery cu172, default and -O1)
- exit: 0
- mechanical state: 19-row wire battery PASS with the approved pluc at default and -O1 (6 accept/accept, 13 reject/reject, 0 disclosed, dflt_o1_agree)
- diagnostic: historical closed-world refusal [ABAS-E2103] (superseded by the open-world re-expression)
## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (frozen compiler, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-172-marlowe-example-atomic-swap`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-172-marlowe-example-atomic-swap.json: 31 rows, every artifact verdict equals the pluc verdict at default and -O1 (27 MATCH + 4 disclosed DIFFs: 6 original accepts, 25 original rejects), claim PARTIAL.
- checker: `scripts/test/family/check_karda_corpus_records.py --check --units CU-172`. The original is a marlowe-cli YAML scenario: the unit-wire rule derives no shapes for a `.yaml` source (unsupported wire extension), so the datum-carrying rows cannot be wired by this unit's files alone; the datum type MarloweData lives in the pinned Semantics.hs (420-425, 1039), not in the scenario file.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 60-row battery PASS (9 accept / 51 reject matched, 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 10 predicate(s))

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
