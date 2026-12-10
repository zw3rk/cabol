# Verification — CU-228-scalus-merkle-tree

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol | Contract: CU-228-SCALUS-MERKLE-TREE | Author: W5-CU-228-CABOL
- Wave 3f Stage-A (2026-12-09): `scripts/run_cabol_corpus_batteries.py --unit CU-228-scalus-merkle-tree`: 11 rows x 2 levels, 0 failures; expect_cabol == expect_original on every row (pinned pluc, `--params` sidecar).
- uplc sha256 default: e0c603808a3ab2c4f6863c424c8dd60d4414cdbba24110f0e61d31faafdebaa6
- uplc sha256 -O1: 62e5dbaa983ab3adb90b377273d07290266196d054ae092b100a5b45171d269e

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: ScalusMerkleTree | params: [Ctx] | body: [spending dispatch, redeemer triple, for-to walk]
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with artifacts shipped. Value battery r37-batteries/CU-228.json: 12 rows (4 accepts, 8 rejects) match the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-depth-1-left, acc-depth-1-right, acc-depth-0-empty, acc-depth-2-mixed, rej-malformed-length-34, rej-malformed-length-1, rej-wrong-root, rej-wrong-element, rej-swapped-direction, rej-depth-0-mismatch, rej-malformed-redeemer, rej-non-spending-purpose); runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-228.json above.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-228-scalus-merkle-tree.abas:21:5: error: [ABAS-E2107]

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3f karda executable (da5efcf70)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 28-row, 10 original accepts, 18 original rejects, 28 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-228-scalus-merkle-tree.log). Rows: 28 tested. Example accept row accept-depth4-leaf-charlie; example reject row reject-proof-length-34. Real blake2b_256 Merkle proofs over an unbalanced seven-leaf tree (depths 1 to 4) and a one-leaf tree (second sidecar, r36-batteries/CU-228-scalus-merkle-tree.params-single.json); every verdict is derived from a Python model of MerkleTree.scala:30-55 and the artifact is checked against it.
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2832 refusal record is withdrawn.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 27-row battery PASS (11 accept / 16 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 2 predicate(s)) | entry: verify/1 | clauses: 1

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("root is a deployment-time VALUE SPACES placeholder, not datum-relocate...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.
