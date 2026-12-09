# Verification — CU-053-cip-113-programmable-tokens-platform

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-053-cip-113-programmable-tokens-platform` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 45-row wire battery PASS (9 accept/accept, 36 reject/reject, 0 disclosed), 90 runner rows at default and -O1, failures 0
- diagnostic: contract CU-053-BLACKLIST-MINT compiles clean at default and -O1 with the params sidecar applied

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1, with --params r37-batteries/CU-053.params.json) exit 0. Battery r37-batteries/CU-053.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 72 rows (16 accepts, 56 rejects, e.g. rows acc-init-origin-node and acc-remove-first-node accept, rows rej-insert-unsigned and rej-remove-no-burn reject), default and -O1 agree on every row. Log: r37-batteries/CU-053.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: Cip113BlacklistMint | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-5.json CU-053: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-053.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted Init and Insert mints; the zero-key witness admits no signature); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (99:15), no artifact. R27 battery CU-053.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-053, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 45-row dual-verdict battery PASS with the approved pluc (9 accept/accept, 36 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3d3c2 karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3c2 battery: 72-row, 16 original accepts, 56 original rejects, 72 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-053-cip-113-programmable-tokens-platform.log). Rows: 72 tested. Example accept row acc-insert-between-nodes; example reject row rej-insert-unsigned. Every verdict was re-derived from blacklist_mint.ak and its lib files and agrees with an independent Python transcription of the handler on all 72 rows.
- (retired form, superseded w3d3c2) the former located refusal (KARD-E1008) is gone.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: blacklist_mint/1 | clauses: 3

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("manager_pkh parameter relocated to WS-MANAGER-PKH deployment placehold...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS fix round 1, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and the remaining blockers of each bullet (ordering stays refused KARD-E2823; the redeemer stays unreachable; hash/signature/encode classes stand); artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused, goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-053-karda): locked rewrite — anyValidator with the Minting purpose cast. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2827 line 116 ... unknown TxInfo view `tx`inputs`` (was exit 1, `karda vector: empty`). Prelude as code up to the whole-list read; one-shot walk, manager membership and key ordering symbolic behind it; datum legs are contract prose. State stays recorded-gap.
