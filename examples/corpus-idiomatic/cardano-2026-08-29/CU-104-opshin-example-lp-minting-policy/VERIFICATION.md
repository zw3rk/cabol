# Verification — CU-104-opshin-example-lp-minting-policy

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-104-opshin-example-lp-minting-policy` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 24-row wire battery PASS (10 accept/accept, 14 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-104-LP-MINTING-POLICY compiles clean at default and -O1 with the params sidecar applied

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: OpshinExampleLpMintingPolicy | params: [Context] | body: [accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-104-opshin-example-lp-minting-policy: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (10 contexts; verdict-2-20261113.txt).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3); retired form, superseded w3c): r27 battery CU-104.prefail value-proved the r22 bare-accept form wrong at default and -O1 (unbacked single and multi mints accepted) and the unit was refused at that time. Wave 3c FAITHFUL (2026-12-08): the compositional surface renders the per-name backing scan, so row rej-no-nft-input and row rej-second-name-unbacked of r37-batteries/CU-104.json now reject the unbacked mints and row acc-single-name-backed accepts the backed one (CLAIM-VERIFIED FAITHFUL at default and -O1).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact> --params <sidecar>` (battery CU-104, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 16-row wire battery PASS with the approved pluc (7 accept/accept, 9 reject/reject, 0 disclosed; Wave 3d-2 re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the refrozen Wave 3d-3 continuation 2 compiler
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 29-row, 16 original accepts, 13 original rejects, 29 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-104-opshin-example-lp-minting-policy.log). Rows: 29 tested. Example accept row acc-six-names-one-input; example reject row rej-error-before-hit.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: lp_mint/1 | clauses: 0

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Parameter pool_nft_cs -> WS-POOL-NFT-CS PIC X(28) VALUE SPACES (CBL-30...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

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

## R4PI provenance

- 2026-10-13 (lane R4PI, branch family/r4pi-res01, residual-closure R4 positional-io census class): cabol LIMITATIONS bullet sharpened in place (1): 'Per-input exact-1 probe' — the stale 'value-of-input-asset requires an integer literal index' claim updated to name the landed runtime-index carrier (CALL "value-of-nth-input-asset", CBL-31/32); the per-input quantification stays unexpressible (no input-count intrinsic, CBL-25). Artifact bytes untouched (accepted row, goal §0.7).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-104-karda): locked rewrite — anyValidator with the Minting purpose cast (LP-PURPOSE as code). Route: `dune exec karda -- check` exit 1 with the located `KARD-E2827 line 92 ... unknown TxInfo view `tx[`mint;`names]`` (was exit 1, `karda vector: empty`). LP-POOL-NFT value access (E2827) and pool_nft_cs parameter (E2821) stand behind it. State stays recorded-gap.
