# Verification — CU-063-zklogin-aiken

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.cabol | Contract: CU-063-ZKLOGIN-AIKEN | Author: WAVE-CU-063-ZKLOGIN-AIKEN-CABOL

## pascard

- lane w3d3: `pascard check` exit 0, compile exit 0 at default and -O1 (frozen compiler pascard_main.exe, pinned pluc); value battery r37-batteries/CU-063.json CLAIM-VERIFIED FAITHFUL (19/19 rows: 4 accepts, 15 rejects; accept-valid-zklogin-spend carries the upstream real Groth16 proof, reject-wrong-max-epoch and reject-swapped-proof-points exercise the pairing equation).
- (superseded w3d3) earlier lane lines (l88 port and r27 RECORDED-GAP battery CU-063.prefail) are retired history; see git.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] --params <sidecar> <artifact>` (battery CU-063, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 25-row dual-verdict battery PASS with the approved pluc (5 accept/accept, 20 reject/reject, 0 disclosed; Wave 3d-3 re-expression: BLS12-381 Groth16 verifier, key split, extra-signatory proof, entirely_before fence)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 154, column 5-line 154, column 27: unknown function `ZkGroth16ProofVerifies`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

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
