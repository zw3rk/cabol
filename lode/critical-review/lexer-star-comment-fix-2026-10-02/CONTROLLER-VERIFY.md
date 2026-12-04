# CONTROLLER-VERIFY — independent verification of LANE 4 (lexer `*` fix)

**Date:** 2026-10-02 · **Verifier:** kimi (controller) · checks run
independently on the implementor's uncommitted tree.

## Verdict: ACCEPT — committed by controller.

## Independent checks

1. **Full diff reviewed.** `src/parser/lexer.mll` (line_has_token
   emission record + `raw_token` rename + the `'*'` rule's column test
   removed; reset on every consumed newline in `update_loc` and in
   `reset_state`; comment rule cannot set the flag — semantics
   correct), `src/parser/syntax_helper.ml` (L5 hint now fires only
   when `*` is the first non-whitespace char, text corrected),
   `test/reg_C07_lexer_columns.ml` (+8 discriminating cases),
   `test/reg_L5_comment_cliff_hint.ml` (+1), `test/dune` (reg_C07 libs
   for the end-to-end pins). Scope confined to the WO's writes
   (`src/parser/**`, `test/**`, dossier, build scratch).

2. **Controller column matrix (own harness, `cabol ast`).**
   `COMPUTE C = A * B.` at indents 0..19 (`*` at cols 15..34): the
   pretty-printed AST keeps `COMPUTE C = (A * B).` at EVERY column,
   including the GAPS witness (indent 0, `*` col 15). Full-line
   comments (`*` first non-ws char at cols 0/6/19/24) all still parse
   as comments. Trailing-star line (`COMPUTE C = A. * NOT A COMMENT`,
   `*` col 14) now FAILS the parse — loud, never silently eaten.
   Matches the WO rule exactly.

3. **Regression binaries (controller re-run):** `reg_C07_lexer_columns`
   11/11 OK (8 new incl. UPLC `multiplyInteger` + Midnight
   `((a * b) as Uint<64>)` end-to-end pins), `reg_L5_comment_cliff_hint`
   3/3 OK.

4. **Property harness (controller re-run):** 2 ok / 1 failed — the
   pre-existing `generated-model-positive-renderers` seed 51888
   failure, identical message; unchanged by this lane (implementor's
   pre/post logs are byte-identical; LANE 6 owns the root cause).

5. **Implementor's gates (log-audited):** full midnight suite 753/753
   in 2133 s; every `test/*.exe` green incl. all main OUnit binaries;
   integration suites 22/22 + 5/5; pre-fix discrimination proven by
   stash (8 C07 + 1 L5 fail on the old lexer, pass after; 3 old C07 +
   2 old L5 pass both sides — no behavior change for full-line
   comments or late `*`); zero `test/golden/**` diffs — no corpus
   source depended on the quirk.

## Commit-scope note

`test/test_midnight.ml` also carries this lane's one stale-NOTE
comment fix (line ~69558, past-tense), but the file simultaneously
holds LANE 5's in-progress DIVIDE tests; to keep commits buildable
and lanes separable, the NOTE fix rides in LANE 5's commit. The
matching `lode/CURRENT-LIMITATIONS.md` §8 (i) RESOLVED update is
committed the same way. `lode/GAPS.md`'s lexer entry is RESOLVED in
this commit (controller edit, per the lane's honesty ledger).
