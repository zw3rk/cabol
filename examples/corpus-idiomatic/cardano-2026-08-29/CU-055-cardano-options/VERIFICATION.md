# Verification — CU-055-cardano-options

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.cabol | Contract: CU-055-CARDANO-OPTIONS | Author: W4-CU-0055-CABOL
- Wave 3f (lane w3f-cu-055-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 8 proposed rows gives 16/16 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU055.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoOptions | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-055: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-055.prefail value-proves the r22 form wrong at default and -O1 (3 accept-of-reject rows: beacon-less purchase, execution and close accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (156:15), no artifact. R27 battery CU-055.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-055-cardano-options.abas:19:1: error: [ABAS-E2109]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 152, column 5-line 152, column 38: unknown function `PurchaseBeaconRedeemerPairPresent`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

- Lane w4c3 (Wave 4c-3 FAITHFUL): `_build/default/src/pascard/pascard_main.exe check CU-055-cardano-options.pascard` exit 0; compile at default and -O1 exit 0; live battery r37-batteries/CU-055.json via scripts/test/pascard/run_battery.py (pinned pluc, 26 rows: rows acc-close-signed-no-beacon, acc-purchase-beacon, acc-execute-beacon, acc-close-expired-beacon and acc-update-observer-withdrawal accept at default and -O1; rows rej-close-unsigned-writer, rej-purchase-no-beacon, rej-execute-proposal-datum, rej-close-expired-missing-beacon and rej-unknown-redeemer reject at default and -O1): RESULT CLAIM-VERIFIED FAITHFUL.
- Gate 4c fix (BF-9/BF-10): WriterApproves unwraps Some(Inline(credential)) before the signatory/withdrawal branch and the beacon redeemer equality uses PurchaseExecuteOrCloseExpired Constr 0; battery grows to 28 rows (10 accepts, 18 rejects) with rej-close-stake-without-inline and rej-purchase-beacon-tag1 rejecting at default and -O1.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: options_script/1 | clauses: 5

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-055-cardano-options.cabol: purpose `spending+rewarding+certifying+minting` -> `spending/rewarding/certifying/minting`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
