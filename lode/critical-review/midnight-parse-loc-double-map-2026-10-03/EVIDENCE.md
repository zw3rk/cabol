# Lane FIX3 — EVIDENCE: Semantic_error double-map on the preprocessed path

**Date:** 2026-10-03 · **Controller:** kimi (inline, no workflow — small lane)
**Dossier:** `lode/critical-review/midnight-parse-loc-double-map-2026-10-03/`
**WO:** `WORK-ORDER.md` (this dossier). **No commits.**

Pre-existing M8 bug (introduced `76ceb999c`), revealed by the FIX2
PARSE-038 probe.

## 0. Measurement header

Host `Darwin MacBook-Air.local 25.5.0 arm64`; binary
`_build/default/src/cabol.exe` rebuilt `-j 1` with the fix at HEAD
`ca02f7694` (user-committed FIX1+FIX2 dossiers) + uncommitted FIX3
diff (2 files). `OUNIT_RUNNER=sequential`. Build held for the
gap-closure session's `dune test` lock; single acquisition, no race.

## 1. The fix (one arm)

`src/parser/parse.ml`, `parse_preprocessed`, `Semantic_error` arm
(193–201): was re-applying `physical_position
Preprocessor.start_origin_at` to the action position. But
`next_token` (151–161) already rewrote `lex_start_p`/`lex_curr_p`
to physical origins before the parser consumed them, so
`$startpos` in grammar actions is already physical — the handler
double-mapped (`origin_at` of a column), landing near file top.
Now uses the position directly:

```ocaml
Error (make_error ~diagnostic_code:code startpos.pos_fname startpos message)
```

`startpos.pos_fname` is the origin filename (main file or copybook),
matching the `Parser.Error` arm. The two raw-path arms
(`parse_string`, `parse_file_raw`) already used positions as-is —
the fix makes the preprocessed path consistent with them.
`physical_position`, `next_token`, and all token origin mapping:
untouched (STOP condition respected — verified by diff: 16 lines
in one arm + comment).

WO precondition re-confirmed by grep: the sole `Semantic_error`
raiser is `raise_semantic` (parser.mly:53–54, via `expect_keyword`
and the PARSE-038 helper); every call site is a grammar action
passing `$startpos`/`$endpos` (parser.mly only; lexer.mll hit is a
comment). Nothing outside grammar actions can reach the arm.

## 2. Before/after transcripts (verbatim, sha-pinned)

v4 probe (`.../v4-occurs-keys.cabol`, sha `ee525a23830eb9fa…`,
OCCURS truly at 13:34):

```
BEFORE: error: [PARSE-038] .../v4-occurs-keys.cabol:2:9   (FIX2 transcript)
AFTER:  error: [PARSE-038] .../v4-occurs-keys.cabol:13:34: Item SLOT: OCCURS
        4 TIMES on OCTET-VECTOR storage is not yet supported: ledger-storage
        tables have no backend lowering. Remove the OCCURS clause or expand
        the table into scalar items.  (exit 1)
```

PARSE-004 probe (`.../probe-parse004.cabol`, sha
`000c7dacd2d4bd7d…`, typo truly at 13:11):

```
BEFORE: error: [PARSE-004] .../probe-parse004.cabol:1:11  (WO proof)
AFTER:  error: [PARSE-004] .../probe-parse004.cabol:13:11: Unknown storage
        shorthand OCTET-ECTOR. Did you mean OCTET-VECTOR LENGTH N?
        OCTET-ECTOR is not an alias.  (exit 1)
```

Both now point exactly at the offending token. Codes and messages
unchanged — location only.

## 3. Test audit (WO item 1): zero expectations encoded the bug

Every PARSE-*/CABOL-TARGET-*/CABOL-DISCLOSURE-* assertion in the
repo was traced to its parse path; only `parse_file`
(preprocessed) `Semantic_error` locations change:

| file | path | pins locations? | verdict |
|---|---|---|---|
| `reg_M8_located_semantic_errors.ml` | `parse_string` (raw) | yes — CORRECT ones | unaffected (reference behavior) |
| `reg_C07_lexer_columns.ml` (FIX2 tests) | `parse_string` (raw) | yes — correct | unaffected |
| `reg_C01_column0_error.ml` trigger | `parse_file` | column=0 only | unaffected: true column IS 0 (coincidence), message + caret render unchanged |
| `test_features.ml` target tests | `parse_string` | no (code/message) | unaffected |
| `test/property/*` invalid-target | model strings | no (phase/code) | unaffected |
| `test_midnight.ml` | n/a (source text `WITH DISCLOSURE`) | no | unaffected (forbidden file, untouched) |
| `reg_C06_copy_diagnostics.ml` | `parse_file` | yes — COPY codes | unaffected: separate arms, untouched |
| `test_replacing_fix.ml` | `parse_file` | AST spans, not diagnostics | unaffected: token mapping untouched |

Repo-wide grep for `PARSE-0NN` outside these files: docs, corpus
metadata, and FIX2 dossier transcripts only — no test goldens.
No expectation was changed; none needed it.

## 4. Regression tests (WO item 2)

`test/reg_C07_lexer_columns.ml` (+57, no dune change — existing
module): two preprocessed-path pins reusing the module's
`midnight_zk_program` + `location_of` helpers via temp files +
`parse_file`:

- `FIX3: preprocessed PARSE-038 points at OCCURS` — exact line/col
  of the OCCURS clause + code, through `parse_file`.
- `FIX3: preprocessed PARSE-004 points at typo token` — exact
  line/col of `OCTET-ECTOR` + code, through `parse_file`.

Authentic failure observed pre-fix: the WO proof (2:9 / 1:11 on
these shapes) plus the FIX2 v4 transcript — the new tests fail on
the old arm and pass on the new one by construction (asserted
locations are computed from source truth, double-mapped output
cannot match).

## 5. Verification (WO items 3–4)

Sequential, `-j 1`, single lock acquisition:

| exe | result |
|---|---|
| `reg_C07_lexer_columns` | **17/17 OK** (15 old + 2 new FIX3) |
| `reg_M8_located_semantic_errors` | 7/7 OK (raw path unchanged) |
| `reg_C01_column0_error` | 4/4 OK |
| `reg_C06_copy_diagnostics` | 4/4 OK (COPY arms unchanged) |
| `test_pic_parsing` | 22/22 PASS, exit 0 (custom runner) |
| `test_replacing_fix` | 6/6 OK (token/AST spans unchanged) |
| `test_roundtrip` | 355/355 OK |
| `test_ox_d03_type_errors` | 10/10 OK |

Raw-path behavior unchanged (WO item 3): reg_M8 + all raw-path C07
pins green without modification; the touched arm is unreachable
from `parse_string`/`parse_file_raw`.

## 6. ACL + STOP audit

`git diff --stat`: `src/parser/parse.ml` (one arm) +
`test/reg_C07_lexer_columns.ml` (existing module) only. No dune
lists, no `test_midnight.ml`, no forbidden files. STOP conditions
never triggered: token origin mapping untouched; no golden
depends on the old (wrong) output.

## 7. Verdict

**FIX3 COMPLETE, pending user verdict.** All `raise_semantic`
codes (PARSE-001..038, CABOL-TARGET-*) now locate exactly on the
normal CLI path; raw path, COPY diagnostics, and token mapping
provably unchanged; two durable preprocessed-path pins added.
