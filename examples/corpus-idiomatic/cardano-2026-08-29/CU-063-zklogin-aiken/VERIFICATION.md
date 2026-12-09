# Verification — CU-063-zklogin-aiken

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-063-zklogin-aiken` (approved pluc, default and -O1; sidecar CU-063-zklogin-aiken.params.json via --params)
- exit: 0
- mechanical state: 25-row wire battery PASS (5 accept/accept, 20 reject/reject, 0 gap) at default and -O1
- diagnostic: contract CU-063-ZKLOGIN-AIKEN compiles clean at default and -O1 (no longer UNCOMPILABLE); failures: 0

## pascard

- lane w3d3: `pascard check` exit 0, compile exit 0 at default and -O1 (frozen compiler pascard_main.exe, pinned pluc); value battery r37-batteries/CU-063.json CLAIM-VERIFIED FAITHFUL (19/19 rows: 4 accepts, 15 rejects; accept-valid-zklogin-spend carries the upstream real Groth16 proof, reject-wrong-max-epoch and reject-swapped-proof-points exercise the pairing equation).
- (superseded w3d3) earlier lane lines (l88 port and r27 RECORDED-GAP battery CU-063.prefail) are retired history; see git.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] --params <sidecar> <artifact>` (battery CU-063, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 25-row dual-verdict battery PASS with the approved pluc (5 accept/accept, 20 reject/reject, 0 disclosed; Wave 3d-3 re-expression: BLS12-381 Groth16 verifier, key split, extra-signatory proof, entirely_before fence)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3d3d karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 19-row, 4 original accepts, 15 original rejects, 19 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-063-zklogin-aiken.log). Rows: 19 tested. Example accept row accept-valid-zklogin-spend (the upstream test_example proof); example reject row reject-wrong-max-epoch. Verdicts were derived from zk_login.ak:16-35 and ephemeral_auth.ak:6-9; the groth_verify equation (ak_381, outside the pin) is the standard form and is corroborated by the accepting upstream proof.
- (retired form, superseded w3d3) the earlier exit 1 / KARD-E2905 refusal record is withdrawn.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-063, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 32-row wire battery PASS with the approved pluc (4 accept/accept, 28 reject/reject, 0 disclosed)

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda+cabol LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.
