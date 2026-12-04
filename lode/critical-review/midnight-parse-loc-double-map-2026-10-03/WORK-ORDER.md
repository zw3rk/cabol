# FIX3 WORK ORDER — parser diagnostics mislocation (M8 double-map)

**Date:** 2026-10-03 · **Controller:** kimi (inline, no workflow — small lane)
**Dossier:** `lode/critical-review/midnight-parse-loc-double-map-2026-10-03/`
**Scratch:** `SCRATCH/midnight-parse-loc-2026-10-03/`
**Defect class:** pre-existing M8 bug, revealed by the FIX2 PARSE-038 probe.

## Defect

`src/parser/parse.ml`, `parse_preprocessed`, `Semantic_error` arm
(~193–201) re-applies `physical_position
Preprocessor.start_origin_at` to `raw_start` — but `next_token`
(151–161) already rewrote `lex_start_p`/`lex_curr_p` to PHYSICAL
origins before the parser consumed them, so `$startpos(...)` in
grammar actions is already physical. The handler double-maps:
`origin_at(pos_cnum)` where `pos_cnum` holds a COLUMN
(`physical_position` packs line→`pos_lnum`, column→`pos_cnum`,
`pos_bol=0`). Reported location = origin at raw offset = true
column → lands near file top.

## Proof (user-verified)

- PARSE-038 on `SCRATCH/midnight-ledger-loop-2026-10-03/v4-occurs-keys.cabol`
  (OCCURS at 13:34) reports **2:9**; raw offset 33 = line 2 col 9 exactly.
- PARSE-004 on `SCRATCH/midnight-ledger-loop-2026-10-03/probe-parse004.cabol`
  (typo at ~13:12) reports **1:11**.
- Introduced by `76ceb999c` (M8). Affects ALL `raise_semantic` codes
  (PARSE-001..038, CABOL-TARGET-*) on the preprocessed path — the normal CLI path.

## Fix

In that arm use the position directly, no re-mapping:

```ocaml
Error (make_error ~diagnostic_code:code startpos.pos_fname startpos message)
```

Precondition (re-confirm by grep): NO `Semantic_error` is raised outside
parser.mly grammar actions.

## Required

1. Audit existing tests for expectations pinning the WRONG locations on the
   preprocessed path — fix expectations only where they encode the bug, list
   every one in EVIDENCE.
2. Regression tests through the PREPROCESSED path asserting PARSE-038 points
   at the OCCURS clause and one pre-existing code (PARSE-004) points at its token.
3. Raw-path (`parse_string`/`parse_file_raw`) behavior unchanged.
4. Rerun reg_C07 + ox_d03 + the parser test suite.

## ACL

`src/parser/parse.ml` + parser test modules only. NO dune lists, NO forbidden
files (backend.ml, midnight_js_package, direct_zkir_*, exec_ir_emit,
cli_summary, official_external_contract, replay_file, cli_args/cli_support/
cabol.ml, lsp/compile_helper, test_midnight.ml). No commits — user verifies
and commits.

## STOP if

- The fix perturbs preprocessor origin mapping for tokens (it must not —
  touch only the `Semantic_error` arm), or
- a golden test legitimately depends on current output (report, don't force).

## Scheduling

Gap-closure session holds the `_build` lock with a dune-test retry loop —
lock-wait discipline; `dune build -j 1` only. PERF chunks resume in quiet
windows (5-min load < 40) via chained checks.
