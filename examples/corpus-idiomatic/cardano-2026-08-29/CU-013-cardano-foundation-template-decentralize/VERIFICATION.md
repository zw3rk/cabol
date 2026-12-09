# Verification — CU-013-cardano-foundation-template-decentralize

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-013-cardano-foundation-template-decentralize --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 36-row wire battery PASS (8 accept/accept, 28 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-013-IDENTITY compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 (frozen compiler, pinned pluc); value battery r37-batteries/CU-013.json CLAIM-VERIFIED FAITHFUL (47/47 rows: 12 accepts, 35 rejects), for example row transfer-owner-rotates accepts, rows add-delegate-expired and remove-delegate-still-present reject; log r37-batteries/CU-013.log. The r27 refusal batteries CU-013.json and CU-013.prefail.json are superseded.

- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplateDecentralize | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-013: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-013.prefail value-proves the r22 fail-open (2 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (100:15), no artifact. R27 battery CU-013.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-013, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 31-row wire battery PASS with the approved pluc (6 accept/accept, 25 reject/reject, 0 disclosed; Wave 3d-2 raw validity bounds)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3d3d karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 29-row, 8 original accepts, 21 original rejects, 29 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-013-cardano-foundation-template-decentralize.log). Rows: 29 tested. Example accept row add-delegate-valid; example reject row add-delegate-expired. Every row's expect was re-derived from identity.ak (TransferOwner :75-82, AddDelegate :83-96, RemoveDelegate :97-107; datum rule :50-55; purpose fallback) and agrees with the sibling cardalog PARTIAL battery's original verdicts on all 29 rows.
- (retired form, superseded w3d3c2) the earlier PARTIAL battery with fail-closed AddDelegate/RemoveDelegate arms is replaced by this battery.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1]` (battery CU-013, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 36-row wire battery PASS with the approved pluc (8 accept/accept, 28 reject/reject, 0 disclosed)

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Address keying: source filters outputs by the spent input's address (:...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
