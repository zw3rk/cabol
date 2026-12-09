# Verification — CU-113-opshin-example-wrapped-token

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-113-opshin-example-wrapped-token` (approved pluc, `--params` from the sidecar)
- exit: 0
- mechanical state: 28-row wire battery PASS at default and -O1 (56 results, 0 failures, 0 disclosed gaps)
- diagnostic: contract CU-113-WRAPPED-TOKEN compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (with sidecar r37-batteries/CU-113.params.json); value battery r37-batteries/CU-113.json CLAIM-VERIFIED FAITHFUL (43/43 rows: 16 accepts e.g. acc-mint-wrap-three, acc-spend-unwrap-six, acc-mint-inputs-summed; 27 rejects e.g. rej-mint-wrong-amount-too-few, rej-mint-output-without-datum, rej-rewarding-purpose; pinned pluc, default and -O1 agree; r37-batteries/CU-113.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: OpshinExampleWrappedToken | params: [Context] | body: [accept]
- (superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-2.json CU-113-opshin-example-wrapped-token: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-113.prefail value-proves the r22 fail-open (2 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located `[PASC-EP-E011] conflicting purpose casts` (97:3), no artifact. R27 battery CU-113.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-113, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 43-row wire battery PASS with the approved pluc (16 accept/accept, 27 reject/reject, 0 disclosed; Wave 3d-3 MULTI re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the refrozen Wave 3d-3 compiler
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 43-row, 16 original accepts, 27 original rejects, 43 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-113-opshin-example-wrapped-token.log). Rows: 43 tested. Example accept row acc-mint-wrap-three; example reject row rej-mint-output-datum-hash.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: wrapped_token/1 | clauses: 0

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Compile-time parameters token_policy_id/token_name/wrapping_factor (60...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-113-opshin-example-wrapped-token.cabol: purpose `minting+spending` -> `minting/spending`; CU-113-opshin-example-wrapped-token.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-113-karda): locked rewrite — anyValidator with the Minting purpose cast. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2827 line 109 ... unknown TxInfo view `tx[`inputs;`out_ref]`` (was exit 1, `karda vector: empty`). DUAL-PURPOSE resolution as code; vault outputs, computed-name mint leg and parameters behind it; spending host declined. State stays recorded-gap.
