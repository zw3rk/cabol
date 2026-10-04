# CONTROLLER-VERIFY — FIX3 (M8 double-mapping) — VERDICT: ACCEPT

Controller: kimi (pane 0:4.1). Verification at working tree on HEAD
`ca02f7694`, FIX3-era binaries sha `e4c481b3` (built 18:54).

## Independent verification (controller-run)

- `v4-occurs-keys.cabol` → `[PARSE-038] …:13:34`, caret rendered under
  the OCCURS clause (was 2:9 pre-fix; controller has both transcripts).
- `probe-parse004.cabol` → `[PARSE-004] …:13:11` at the OCTET-ECTOR
  typo token (was 1:11 pre-fix).
- `reg_C07_lexer_columns.exe`: **17/17 OK** (includes the two new
  preprocessed-path pins).
- Diff audit: one arm in `parse_preprocessed` — `startpos` used
  directly, `pos_fname` from the same position (copybook-correct);
  token origin mapping (`next_token`) untouched, matching the WO's
  STOP boundary. Test additions confined to `reg_C07_lexer_columns.ml`.
- ACL via `git status`: only `src/parser/parse.ml` +
  `test/reg_C07_lexer_columns.ml` modified; no dune lists, no
  forbidden files, no commits by mus.
- Helper conventions check: `parse_file` (parse.ml:313) is the
  preprocessed path; `location_of` (1-based line / 0-based column)
  matches the file's established pin convention.

## Root-cause recap (for the record)

`next_token` (parse.ml:151-161) rewrites `lex_start_p`/`lex_curr_p`
to physical origins before Menhir consumes them, so `$startpos` in
grammar actions is already physical. The M8 handler
(`76ceb999c`) re-applied `physical_position start_origin_at`, which
reads the packed `pos_cnum` — a column — as an absolute raw offset.
Reported location = origin at raw offset = true column, landing near
file top (arithmetically exact on both probes: col 33 → 2:9; col 12
→ 1:11). All `raise_semantic` codes (PARSE-001…038, CABOL-TARGET-*,
CABOL-DISCLOSURE-DIRECTION) were mislocated on the preprocessed path
since M8; the raw-path test suites pinned correct locations and never
exercised the CLI path. Found during FIX2 acceptance probing.

Mus's suite verification (lock-disciplined, sequential): reg_C07
17/17, reg_M8 7/7, reg_C01 4/4, reg_C06 4/4, pic 22/22, replacing
6/6, roundtrip 355/355, ox_d03 10/10. Controller re-ran the two CLI
probes + reg_C07 directly against the sha-pinned binaries.
