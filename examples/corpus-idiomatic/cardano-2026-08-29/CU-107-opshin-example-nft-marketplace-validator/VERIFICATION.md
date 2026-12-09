# Verification — CU-107-opshin-example-nft-marketplace-validator

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-107-opshin-example-nft-marketplace-validator --workdir <workdir>` (default -O3 and -O1; approved pluc)
- exit: 0 (`rows: 80 failures: 0`)
- mechanical state: 40-row original-wire battery PASS (14 accept/accept, 26 reject/reject, 0 disclosed gap) at default and -O1, expect_cabol == expect_original on every row
- diagnostic: contract CU-107-NFT-MARKETPLACE compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-107.json CLAIM-VERIFIED FAITHFUL (39/39 rows: 14 accepts e.g. acc-buy-honest, acc-buy-first-candidate-lacks-link-second-has, acc-cancel-signed; 25 rejects e.g. rej-buy-overpay, rej-buy-datum-other-outref-index, rej-cancel-unsigned; pinned pluc, default and -O1 agree; r37-batteries/CU-107.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: OpshinExampleNftMarketplaceValidator | params: [Context] | body: [case]
- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-4.json CU-107: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).

- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-107.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: overpay and unlink-exact buys accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (136:15), no artifact. R27 battery CU-107.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-107, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 40-row wire battery PASS with the approved pluc (14 accept/accept, 26 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 39-row, 14 original accepts, 25 original rejects, 39 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-107-opshin-example-nft-marketplace-validator.log). Rows: 39 tested. Example accept row acc-buy-honest; example reject row rej-buy-overpay.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: nft_marketplace/1 | clauses: 6

## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01; fix round per the round-1
  lane review's F1): docs-only posture record — LIMITATIONS.md gained the
  "R4-P3 CC-0238 posture" section (re-derivation posture for this unit's
  CC-0238 higher-order-callback bullets: why no locked surface carries the
  function-typed form, the closest sanctioned spelling per language with
  register citations, the future-campaign unblocking condition, and the
  named-reason adjudication of the unit's in/out mesh edges). No artifact,
  test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
