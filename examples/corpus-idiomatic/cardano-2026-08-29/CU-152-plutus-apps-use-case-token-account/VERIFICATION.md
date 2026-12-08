# Verification — CU-152-plutus-apps-use-case-token-account

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-152, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 18-row original-shaped wire battery PASS with the approved pluc (6 accept/accept, 12 reject/reject, 0 disclosed); every row is cited to TokenAccount.hs lines and carries the original's verdict.

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.cabol | Contract: CU-152-TOKEN-ACCOUNT | Author: W2-CU-152-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: account_spend/1 | clauses: 1

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 123, column 125-line 123, column 147: unknown function `InputsHoldAccountToken`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseTokenAccount | uses: [PlutusV3]
- lane w3a (Wave 3A FAITHFUL, 2026-12-07): `pascard check` exit 0; `pascard compile --params r37-batteries/CU-152.params.json` exit 0 at default and -O1. Live battery r37-batteries/CU-152.json: CLAIM-VERIFIED FAITHFUL, 15 rows through the pinned pluc at both levels (5 accepts matched, e.g. row acc-token-in-second-input; 10 rejects matched, e.g. row rej-token-only-in-reference-input; no disclosed difference).
- (retired form, superseded w3a) lane l88 r27/r32: the r27 refusal and the r32 PARTIAL form targeted the pre-Wave-2 surface; r27 battery CU-152.prefail.json keeps the retired-form proof.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
