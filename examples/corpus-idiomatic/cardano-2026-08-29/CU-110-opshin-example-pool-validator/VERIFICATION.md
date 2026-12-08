# Verification — CU-110-opshin-example-pool-validator

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.cabol | Contract: CU-110-POOL-VALIDATOR | Author: W4-CU-0110-CABOL

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-110.json CLAIM-VERIFIED FAITHFUL (50/50 rows: 15 accepts e.g. acc-swap-honest, acc-deposit-exact-bound, acc-withdraw-honest; 35 rejects e.g. rej-swap-b-too-high, rej-earlier-output-lacks-nft-policy, rej-output-reference-script; pinned pluc, default and -O1 agree; r37-batteries/CU-110.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: OpshinExamplePoolValidator | params: [Context] | body: [case]
- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-3.json CU-110: BASE-vs-HEAD agree (pinned pluc, default and -O1, 12 contexts).

- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-110.prefail value-proves the r22 form wrong at default and -O1 (3 accept-of-reject rows: empty spends on all three arms accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (127:15), no artifact. R27 battery CU-110.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-110, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 55-row wire battery PASS with the approved pluc (16 accept/accept, 39 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 50-row, 15 original accepts, 35 original rejects, 50 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-110-opshin-example-pool-validator.log). Rows: 50 tested. Example accept row acc-swap-honest; example reject row rej-swap-b-too-high.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: pool_validator/1 | clauses: 3

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is a disclosed deployment placeholder (CBL-30(3)); unresol...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
