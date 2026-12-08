# Verification — CU-147-plutus-apps-use-case-prism

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-147-plutus-apps-use-case-prism/CU-147-plutus-apps-use-case-prism.cabol | Contract: CU-147-PRISM-CREDENTIAL | Author: W3-CU-147-CABOL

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
- mechanical state: compiled clean at default and -O1; 27-row original-shaped wire battery PASS with the approved pluc (3 accept/accept, 22 reject/reject, 2 disclosed fail-closed PresentCredential rows, StateMachine.hs:66-69); every row is cited to StateMachine.hs lines and carries the original's source-derived verdict (Plutus V2 original, not executed on the V3 wire).

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 137, column 5-line 137, column 34: unknown function `HolderSignedPresentCredential`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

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
