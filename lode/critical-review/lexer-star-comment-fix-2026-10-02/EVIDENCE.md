# EVIDENCE — Lexer `*` comment-cliff fix (DEF-C-10 revised)

**Date:** 2026-10-02 · **Lane:** LANE 4 of the flip+verify campaign ·
**Implementor:** mus · **Controller:** kimi · **No commits.** User-directed
fix of the GAPS.md 2026-10-01 HIGH (silent miscompile hazard, shared
substrate — Plutus/UPLC and Midnight lines equally exposed).

**Verdict: PASS** — the miscompile is dead, comment usage preserved,
full gates green (see §4).

## 0. Defect (GAPS witness)

`src/parser/lexer.mll` treated ANY `*` beginning before column 20 as a
comment start (a deliberate CABOL leniency beyond COBOL's column-7
indicator area). Consequence: `COMPUTE C = A * B` written at an early
column silently became `COMPUTE C = A` — the `*`, the second operand,
and the rest of the line vanished into the comment rule with NO
diagnostic. Verified pre-fix: the new indent-matrix test fails at
indent 0 (`*` col 15) on the old lexer (§5).

## 1. Fix (minimal, local to `src/parser/`)

New rule (per WO): a `*` starts a comment ONLY when it is the FIRST
non-whitespace character on its line (full-line comment, any column).
A `*` after any token is ALWAYS `MULTIPLY`, at any column.

`src/parser/lexer.mll`:

- New `line_has_token : bool ref` (header): set in a new `token`
  wrapper around the renamed `raw_token` rule — so any direct
  `Lexer.token` caller gets correct behavior too, not just
  `next_token` callers — plus the `pic_clause` branch of
  `next_token` (which bypasses the rule). (Audit note: pascard's
  `parse_checked.ml:330` / `nongoal.ml:68` /
  `product_compile.ml:499` `Lexer.token` hits are pascard's OWN
  `src/pascard/lexer.mll`, not this lexer — textually similar,
  unaffected. All real Cabol-lexer consumers go through
  `Parse.parse_*` → `next_token`; the lone direct caller is the
  `src/test_cps_transform.ml` dev mainlet, covered by the wrapper.)
- Reset on every consumed newline inside `update_loc` (the single
  newline hook shared by the token, comment, and hex-literal rules)
  and in `reset_state`.
- The `'*'` rule is now `if !line_has_token then MULTIPLY else
  comment lexbuf` — the column test is gone. DEF-C-10 comment
  rewritten to the new rule.
- Internal recursions renamed `token lexbuf` → `raw_token lexbuf`
  (whitespace, newline, `pic_clause` fallthrough, comment-newline).

`src/parser/syntax_helper.ml` (L5 hint): the suggestion text encoded
the old rule ("'*' before column 20 comments out the rest of the
line ... Indent the statement past column 20"). It now fires ONLY
when the `*` is the first non-ws char on the failing line, with
corrected text. (Without this, every early-column multiply in a
failing line would get a bogus "you wrote a comment" hint.)

`/` check (WO): `lexer.mll:204` is `| '/' { DIVIDE }` —
unconditional, no comment semantics anywhere. Token-safe; no fix
needed.

## 2. Tests

Extended `test/reg_C07_lexer_columns.ml` (the DEF-C-10 home; 3 old +
8 new, all green) + 1 new case in `test/reg_L5_comment_cliff_hint.ml`:

| # | Test | What it pins |
|---|---|---|
| C07.4 | COMPUTE indent matrix 1..20 | `*` at cols 15..34 keeps `A*B` in the AST (pre-fix: indents 0..4 silently `COMPUTE C = A`) |
| C07.5 | COMPUTE tight spacing | `*` at cols 12..14 keeps multiply |
| C07.6 | IF matrix | `*` at cols 5..12 keeps `A*B = 6` condition shape (shape-asserted: pre-fix `IF A` parses as truthiness!) |
| C07.7 | UPLC end-to-end | indent-0 witness emits `(builtin multiplyInteger)` at O0 |
| C07.8 | Midnight end-to-end | same early `*` renders `((a * b) as Uint<64>)` |
| C07.9 | full-line comments | leading `*` at cols 1,7,19,20,25 all parse as comments |
| C07.10 | trailing `*` is MULTIPLY | `A * B * 2` = nested `(A*B)*2`, second `*` at col 19 |
| C07.11 | no trailing-comment syntax | `COMPUTE C=A. * NOT A COMMENT` (`*` col 14) FAILS parse — never silently eaten |
| L5.3 | after-token `*` | `COMPUTE C = A * B` (star col 15) triggers NO comment hint |

Coverage notes: cols 2..4 after a token are unreachable (no CABOL
statement puts a token+`*` there; `IF A*` at col 5 is the shortest
prefix — documented in-test). Col 1 leading `*` = comment by
definition (C07.9). Pre-fix discrimination: all 8 new C07 + the new
L5 case FAIL on the stashed old lexer (§5); the 3 old C07 + 2 old L5
pass both before and after (no behavior change for full-line
comments or late `*`).

Also updated the stale FU2 NOTE in `test/test_midnight.ml:69558`
("indented past column 20 because the lexer treats any `*` before
column 20 as a comment start") to past tense — the indent is no
longer required (kept as-is).

No golden re-blesses: no `test/golden/**` file depended on the quirk
(full suites green with zero golden diffs).

## 3. Before/after on the GAPS witness

Source line (indent 0): `COMPUTE C = A * B.` (`*` at col 15).

- Before: lexes `COMPUTE C = A`, comments `* B.` → AST
  `ComputeStmt{C, A}` → UPLC has NO multiplyInteger (silent
  miscompile; program computes the wrong value).
- After: lexes full multiply → AST `ComputeStmt{C, A*B}` → UPLC
  contains `(builtin multiplyInteger)` (C07.7); Midnight Compact
  renders `((a * b) as Uint<64>)` (C07.8).

## 4. Full gates (load-qualified, `dune build -j 1`)

- `test_midnight.exe -runner sequential`: **753/753 OK** (2133 s;
  both routes covered internally via the LANE 1 route-explicit pins).
  Log: `build/lexer-fix/test_midnight.log`.
- Every `test/*.exe`: green — C07 11/11 (8 new), L5 3/3 (1 new),
  all other `test_*`/`reg_*`/`blaster_theorem_*` binaries exit 0
  with OK (C1 + M6 run with their dune `setenv` env vars,
  `CABOL_PREPROCESS_CLI` / `CABOL_REVIEW_CLI`). Per-binary logs:
  `build/lexer-fix/main-*.log`.
- `test/integration` via `dune test -j 1 test/integration`:
  test_compilation 22/22 OK, test_basic_compilation 5/5 OK.
  (Direct invocation fails on missing dune-provided fixture files —
  environmental, not a code failure.)
- `test_compiler_properties`: **5/5 OK**.
- `test_generated_properties`: FAILS on
  `generated-model-positive-renderers` seed 51888 — **pre-existing,
  LANE 6's assigned work**: full-harness logs are byte-identical
  pre/post this lane's change (`diff` clean;
  `test_generated_properties.log` vs `.prefix.log`). Not caused by,
  and not in scope for, this lane (renderer/ midnight-side, and the
  WO stops this lane at parser/tests).
- `test_compilation_simple`: 5/7, identical pre-fix — explicitly
  NOT a test stanza (dune comment: build-only sanity executable,
  kept out of runtest). Pre-existing, out of gate.
- `test/reg_WOB_semantics.ml` has no dune stanza (not built/run) —
  pre-existing, untouched.

No golden re-blesses: zero `test/golden/**` diffs across all suites.

## 5. Pre-fix discrimination log

`git stash push src/parser/lexer.mll src/parser/syntax_helper.ml`
(tests kept), rebuild, run:

- `reg_C07_lexer_columns.exe`: 11 tried, **8 failures** (all new
  tests; 3 old pass) — e.g. `indent 0 (star col 15): expected
  COMPUTE C = A*B multiply`.
- `reg_L5_comment_cliff_hint.exe`: 3 tried, **1 failure** (the new
  after-token case; old hint text blames the fixed-form rule).
- `git stash pop` → all green (C07 11/11, L5 3/3).

 iterations: the IF-matrix first asserted parse-only and passed
 pre-fix (`IF A` truthiness) — strengthened to condition-shape;
 the no-trailing-comment case first put `*` at col 24 (same rule
 both sides) — moved to col 14 so it discriminates.

## 6. Honesty ledger

1. `test/dune` reg_C07 stanza gained libs (`cabol_cps cabol.backend
   cabol.uplc cabol.kernel cabol.midnight`) for the end-to-end pins.
2. GAPS.md entry intentionally NOT touched — the WO assigns the
   RESOLVED update to the controller after verification.
3. `migration-ledger.json` untouched (pre-existing `M` flag from
   another session, verified not mine — this lane writes only
   `src/parser/**`, `test/**`, dossier, build scratch).
4. No commits (per order).
