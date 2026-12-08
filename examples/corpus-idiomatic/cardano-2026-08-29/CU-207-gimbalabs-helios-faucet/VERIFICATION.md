# Verification — CU-207-gimbalabs-helios-faucet

- date: 2026-09-23 (re-run 2026-09-24 after w1-r2 final correction R2-F-1: shell 4 CU-084-exact; EXIT=0 as the reviewer measured)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (battery CU, default and -O1)-207
- exit: 0
- mechanical state: compiled clean at default and -O1; 47-row wire battery PASS with the approved pluc (14 accept/accept, 33 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol | Contract: CU-207-HELIOS-FAUCET | Author: W1-CU-207-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: faucet/1 | clauses: 1

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 110, column 5-line 110, column 31: unknown function `FaucetWithdrawalPaysAmount`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-207.json CLAIM-VERIFIED FAITHFUL (48/48 rows: 15 accepts e.g. acc-honest-withdraw, acc-sender-output-first, acc-extra-tokens-allowed; 33 rejects e.g. rej-two-contract-outputs, rej-contract-output-lacks-faucet-token, rej-datum-changed-amount, rej-redeemer-wrong-tag; pinned pluc, default and -O1 agree; r37-batteries/CU-207.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: GimbalabsHeliosFaucet | params: [Context] | body: [accept]
- (superseded w3d3) lane l88 port (2026-11-13): superseded — `pascard check` exited 0 at port time; the lane l88 r27 bullet below records the current state (check/compile exit 1, located E008, no artifact).
- (superseded w3d3) verdict battery pairs-2.json CU-207-gimbalabs-helios-faucet: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-207.prefail value-proves the pre-r27 form fail-open (bare accept: every SPV1..SPV6 rejection passes); conservation/output/datum legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (97:11 after the lane 88 r28 header update; 93:11 at r27), no artifact. R27 battery CU-207.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, R2 fix round): cabol LIMITATIONS bullet derived at the R2 fix round (the round-1 SS1 mesh missed this gated (a)-home bullet; review finding 2) — the "ACCESS_TOKEN_SYMBOL/FAUCET_TOKEN_SYMBOL … unreferenced PIC X(28) VALUE SPACES parameters" bullet now carries the appended R4-P2 terminal note: the declared WS-ACCESS-TOKEN-SYMBOL/WS-FAUCET-TOKEN-SYMBOL carriers (.cabol:84-85) named as the dead-consumer residual (unreferenced; their only consumers are the recorded SPV value-lookup gap legs — a declared-but-unconsumed parameter adds sidecar obligation, not capability; the CU-031 wallet_script_hash class). Zero artifact bytes (accepted row, goal §0.7); LIMITATIONS.md and this provenance line are the only changes in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda, pascard blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-207-gimbalabs-helios-faucet.abas: lane `w1-cu-0207-adabasic` -> `w1-cu-207-adabasic`; CU-207-gimbalabs-helios-faucet.clog: lane `w1-cu-0207-cardalog` -> `w1-cu-207-cardalog`; CU-207-gimbalabs-helios-faucet.karda: lane `w1-cu-0207-karda` -> `w1-cu-207-karda`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
