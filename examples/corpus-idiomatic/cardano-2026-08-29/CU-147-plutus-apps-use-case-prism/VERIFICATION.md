# Verification — CU-147-plutus-apps-use-case-prism

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-147-plutus-apps-use-case-prism --workdir <workdir>` (compiles with `--params` from the unit sidecar at default -O3 and -O1; approved pluc)
- exit: 0 (`rows: 66 failures: 0`)
- mechanical state: 33-row original-wire battery PASS (7 accept/accept, 26 reject/reject, 0 disclosed gap) at default and -O1, expect_cabol == expect_original on every row
- diagnostic: contract CU-147-PRISM-CREDENTIAL compiles clean at default and -O1 with the params sidecar applied

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCasePrism | uses: [PlutusV3]
- lane w3d2: `pascard check` exit 0; `pascard compile --params r37-batteries/CU-147.params.json` exit 0 at default and -O1; value battery r37-batteries/CU-147.json CLAIM-VERIFIED FAITHFUL (28/28 rows: 6 accepts, 22 rejects; PresentCredential and RevokeCredential both rendered; oracle assumption on the uncached constraint checker disclosed in the unit header).
- (superseded w3d2) lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile --params r37-batteries/CU-147.params.json` exit 0 at default and -O1. Live battery r37-batteries/CU-147.json: CLAIM-VERIFIED PARTIAL, 14 rows through the pinned pluc at both levels (2 accepts matched, e.g. row acc-revoke-signed-burn; 11 rejects matched, e.g. row rej-revoke-no-burn; row FAILCLOSED-present-holder-signed-continued is the one disclosed fail-closed difference, the source accepts and the artifact rejects).
- (retired form, superseded w3a) lane l88 r27/r32: the r27 refusal and the r32 PARTIAL form targeted the pre-Wave-2 surface; r27 battery CU-147.prefail.json keeps the retired-form proof.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-147, default and -O1)
- exit: 0
- mechanical state: 33-row wire battery PASS with the approved pluc at default and -O1 (7 accept/accept, 26 reject/reject, 0 disclosed)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 32-row, 9 original accepts, 23 original rejects, 32 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-147-plutus-apps-use-case-prism.log). Rows: 32 tested. Example accept row acc-present-split-continuation-sum; example reject row rej-present-token-drained.
- Deployment sidecar: r36-batteries/CU-147.params.json (holder 0x11 x28, authority 0xaa x28, policy 0xcc x28, token name credname).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: credential_transition/1 | clauses: 6

## R4-P2 CU-147-plutus-apps-use-case-prism provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the ucAddress/credAuthority bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("CBL-30(3) default datum relocation rejected: it would re-pick the auth...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
