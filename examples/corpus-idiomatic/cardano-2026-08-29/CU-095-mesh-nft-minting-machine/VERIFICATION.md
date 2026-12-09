# Verification — CU-095-mesh-nft-minting-machine

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-095-mesh-nft-minting-machine --workdir <dir>` (approved pluc, default and -O1; the runner passes the unit's `.params.json` sidecar via `--params`)
- exit: 0 (`rows: 58 failures: 0`, 29 battery rows x 2 levels)
- mechanical state: 29-row wire battery PASS (12 accept/accept, 17 reject/reject, 0 disclosed, 0 gap) at default and -O1
- diagnostic: contract CU-095-MESH-NFT-MINTING-MACHINE compiles clean at default and -O1 (Wave 3e-1)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-095.json CLAIM-VERIFIED FAITHFUL (31/31 rows: 9 accepts e.g. acc-mint-count-0, acc-mint-count-19-digits, acc-burn-one; 22 rejects e.g. rej-incorrect-name, rej-two-oracle-inputs, rej-burn-with-mint; pinned pluc, default and -O1 agree; r37-batteries/CU-095.log).
- (superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 0
- (superseded w3d3) mechanical state: parsed-clean
- (superseded w3d3) diagnostic: name: MeshNftMintingMachine | params: [Context] | body: [case]
- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-5.json CU-095: BASE-vs-HEAD agree (pinned pluc, default and -O1, 15 contexts).

- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-095.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted oracle mints and clean burns; the oracle gate is inexpressible); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (115:15), no artifact. R27 battery CU-095.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-095, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 29-row dual-verdict battery PASS with the approved pluc (12 accept/accept, 17 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3d3d karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 22-row, 9 original accepts, 13 original rejects, 22 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-095-mesh-nft-minting-machine.log). Rows: 22 tested. Example accept row rmint-count-zero; example reject row rmint-wrong-name. Every verdict was re-derived from plutus_nft.ak:13-41 and agrees with the source's own mocktail test vectors (plutus_nft.ak:43-160).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: plutus_nft_mint/1 | clauses: 2

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): cabol LIMITATIONS bullet sharpened — the mint-census half of only_minted_token landed (CBL-42); the constructed-name and oracle legs stand as the named residual; artifact bytes untouched; route re-run `dune exec cabol -- parse` exit 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-095-karda): locked rewrite — anyValidator with the Minting purpose cast. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2801 line 132 ... expected the token name string in the mint view` (was exit 1, `karda vector: empty`). Redeemer dispatch as code; oracle scan, derivation, singleton census behind the refusal; datum legs and RBurn are contract prose. State stays recorded-gap.
