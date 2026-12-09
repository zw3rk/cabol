# Verification — CU-027-cardano-foundation-template-price-bet-ai

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-027-cardano-foundation-template-price-bet-ai --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 70-row wire battery PASS (16 accept/accept, 54 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-027-PRICE-BET compiles clean at default and -O1

## pascard

- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-027.json CLAIM-VERIFIED FAITHFUL (95/95 rows: 29 accepts, 66 rejects; pinned pluc, default and -O1). Supersedes the r27 refusal battery CU-027.json and the r27 CU-027.prefail gap proof (retired history).
- (retired form, superseded w3d2) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d2) exit: 0
- (retired form, superseded w3d2) mechanical state: parsed-clean
- (retired form, superseded w3d2) diagnostic: name: CardanoFoundationTemplatePriceBet | params: [Context] | body: [case]
- (retired form, superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d2) verdict battery pairs-3.json CU-027: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- (retired form, superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-027.prefail value-proves the r22 form wrong at default and -O1 (1 accept-of-reject row plus 1 reject-of-accept row on the disclosed fail-closed Join arm); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E013] (147:16), no artifact. R27 battery CU-027.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-027, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 70-row dual-verdict battery PASS with the approved pluc (16 accept/accept, 54 reject/reject, 0 disclosed; Wave 3d-2 raw validity bounds)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda` exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 62-row, 19 original accepts, 43 original rejects, 62 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-027-cardano-foundation-template-price-bet-ai.log).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: price_bet_spend/1 | clauses: 5

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Own-script probes (count-tx-inputs/outputs-at-script, sum-*-value-at-s...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## R4 R4MO provenance

Lane R4MO (map operations census class, 2026-10-13) appended a
`## R4-MO map-operations posture` section to this unit's LIMITATIONS.md
(no artifact bytes changed — accepted rows stay byte-frozen): the
per-bullet sharpening of the map-operations class posture against the
landed cabol keyed datum-map probes (`map-value-of-key`,
`map-contains-key`, `map-entry-count`, `data-as-integer`,
`data-as-bytestring`, src/cps/transform.ml) and the standing residuals
named per bullet (loop-bound map iteration; votes view). Value-level
evidence: the R4-MO block in test/test_call_cps.ml (13 tests, concrete V3
fixtures through the reference evaluator).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
