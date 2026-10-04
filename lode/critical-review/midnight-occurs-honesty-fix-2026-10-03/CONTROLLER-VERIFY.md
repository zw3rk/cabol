# CONTROLLER-VERIFY — FIX2 (OCCURS honesty) — VERDICT: ACCEPT

Controller: kimi (pane 0.4.1). Verification at HEAD `488ce2c7d`
(2026-10-03 ~18:30), working tree clean for all FIX2 paths.

## Independent verification

- Track A intact: `src/midnight/compact_gen.ml:617`
  `MIDNIGHT-WORKING-OCCURS-UNSUPPORTED` present.
- Track B intact: `src/parser/parser.mly:61-73` (`reject_zk_occurs`),
  grammar sites pass `$startpos(occurs) $endpos(occurs)` — correct
  positions at the grammar level (parser.mly:430, 471).
- `reg_C07_lexer_columns.exe`: **15/15 OK**.
- `test_ox_d03_type_errors.exe`: **10/10 OK**.
- CLI probes (controller-run):
  - `v4-occurs-keys.cabol` → `[PARSE-038]`, message names SLOT,
    count, and remediation. ✔ code/message
  - `v4b-picx-keys.cabol` → `MIDNIGHT-WORKING-OCCURS-UNSUPPORTED`
    naming SLOT at **11:6** — exact item location. ✔
- AdaBasic build-break claim withdrawn by mus after clean-HEAD
  re-verification (transient of building mid-sweep). No HEAD-health
  finding stands.

## Caveat → spun out as FIX3 (not a FIX2 defect)

The PARSE-038 CLI location renders as **2:9** (CONTRACT-ID line)
instead of the OCCURS clause (13:~34). Root-caused by controller to a
pre-existing M8 bug in `src/parser/parse.ml` (`parse_preprocessed`,
Semantic_error arm, lines ~193-201): the handler re-applies
`physical_position Preprocessor.start_origin_at` to a position that
`next_token` already converted to physical origins — a double mapping
(reported location ≈ origin at raw offset = true column number;
verified arithmetically for both probes). Present since `76ceb999c`;
affects **all** grammar-action diagnostics (PARSE-001…038,
CABOL-TARGET-*) on the preprocessed path; independently reproduced
with PARSE-004 (`probe-parse004.cabol`: true 13:12, reported 1:11).
FIX2's grammar change passes the correct positions; the defect is in
the M8 mapping layer. FIX3 WO issued to mus.
