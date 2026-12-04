# Lane review — M-C (cabol arithmetic operators: mul / div / mod)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-mc-gap01`, branch
`family/mc-gap01`, diff range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD`
(4 commits, 6 files, +1155/−2).

## Verdict

**ACCEPT** — merge as-is. All four review dimensions pass on executed
evidence; the findings below are minor, none blocking, none
lane-caused. The author's report is honest: every claim I could check
reproduced exactly, and its admitted limitations are genuine and
scoped.

## What the lane does (verified reading the full diff)

Adds the COBOL word-form integer modulo to cabol arithmetic
expressions — `COMPUTE X = A MOD B` and the same expression inside IF
conditions — by (a) a `MOD` keyword in the lexer word table
(`src/parser/lexer.mll:435-440`), (b) a `MOD` token on the
multiplicative precedence tier (`src/parser/parser.mly:175-180`,
`%left MULTIPLY DIVIDE MOD`), and (c) a parse-time desugar of
`arithmetic_expression MOD arithmetic_expression` to the canonical
`OpFunctionCall ("MOD-INTEGER", [l; r])` tree
(`src/parser/parser.mly:2239-2244`, helper `mc_desugar_mod` at
`src/parser/parser.mly:88-113`). Two located parse-time guards:
`PARSE-039` (compound operand → temp-variable rewrite) and `PARSE-040`
(literal-zero divisor, incl. `ZERO`/`ZEROS`/`ZEROES`, which the
`operand` rule maps to `OpInteger 0` at `src/parser/parser.mly:2278-2280`).
The `*` and `/` glyph operators were already shipped end-to-end at the
lane base (their grammar productions appear as unchanged context in
the diff); the lane pins them with value-level evidence, which is the
correct reading of the WO mission given the base state.

## Findings

1. **minor (controller follow-up, pre-existing at base).** The golden
   UPLC no-drift gate fails: `make test-golden-uplc` → `FAIL
   always_accept - UPLC differs from golden` (ScriptContext shape-walk
   drift, hunk `@@ -11,24 +11,25 @@`). I reproduced the identical
   failure (same file, same hunk, same 23 changed lines after
   normalizing counters/temp names) on a scratch worktree at the lane
   base `ac04a625e`, so it is **not lane-caused** — `always_accept.cabol`
   contains no MOD and the desugar cannot touch its output. It is
   absent from `base-test-failures.txt` (which records only dune-test
   signatures) and from MC-REPORT §6. WO-M-C does not flag codegen
   impact, so the lane was not obliged to run this target — the
   omission is an optional-gate gap, not hidden lane breakage — but
   the controller should record it and schedule the golden regen
   before any lane that does flag codegen impact.
2. **minor.** COMMON-LAWS ("if your language has an existing golden
   `.uplc` corpus, add goldens for the new forms") collides with this
   lane's ACL (`test/contracts/`, `test/golden/` not writable; WO
   governs scope). The in-ACL mitigation is good —
   `test_mc_word_and_function_mod_identical_uplc`
   (`test/test_call_cps.ml:9243-9252`) asserts byte-identical
   `uplc_text` for `A MOD B` vs `FUNCTION MOD-INTEGER(A, B)` — but the
   report does not raise the golden-corpus gap as a finding. Suggest
   the controller add a mechanical golden for word MOD post-merge.
3. **minor.** `docs/CABOL - Formal Grammar Specification.md` §6 still
   reads `<term> ::= <factor> { ( * | / ) <factor> }` — no MOD. Docs
   are outside the ACL, and the REGISTER PROPOSAL (CBL-53) documents
   the sanctioned surface, but the report's findings section does not
   flag the GRAMMAR-doc drift for the controller.
4. **nit.** `mc_desugar_mod` (`src/parser/parser.mly:88-113`) evaluates
   the PARSE-039 operand guards before the PARSE-040 zero check, so
   `( A + B ) MOD 0` reports PARSE-039 (compound left) rather than
   PARSE-040. Both refuse the program fail-closed; purely diagnostic
   precedence. No action required.

## Checks run (all executed in this review)

- **Diff scope / ACL.** `git diff --stat` and `--numstat` over the
  range: exactly `src/parser/lexer.mll` (+6/−0),
  `src/parser/parser.mly` (+60/−2), `test/test_call_cps.ml` (+326/−0),
  `test/test_call_statement.ml` (+272/−0), `test/test_features.ml`
  (+128/−0), `lanes/MC-REPORT.md` (+363/−0). All inside WO-ACL ∪
  report path; the 2 deletions are the two replaced grammar lines
  (token list, `%left` tier). Per-commit file lists (`git show
  --name-only` ×4) — all in-ACL. Zero test-file deletions → no
  weakened assertions. No paths under `corpus-idiomatic/`,
  `examples/corpus-idiomatic/`, `test/family/locked_fc01/`,
  `flake.nix`, or ledger files.
- **WO amendments.** Worktree WO-M-C.md is byte-identical to
  `git show integration/corpus-idiomatic-translation-20260917:...WO-M-C.md`
  → no mid-lane amendments exist; no ACL-amendments entry required,
  and the report carries none. Consistent.
- **Commits / push.** `git log --format=full` grep for
  co-authored/generated-by/assisted-by/signed-off → none. No remote
  branch matches mc (`git branch -r`); `git rev-parse --abbrev-ref
  family/mc-gap01@{upstream}` → "no upstream configured" (never
  pushed). HEAD = `ba11a0ecc` (report committed).
- **Fixture pin check (run myself).** `shasum -a 256` of the five
  locked fixtures — all five digests identical to MC-REPORT §4's pins
  (cabol `e04afa5e…`, pascard `3a8ae2c6…`, abas `964b9604…`, karda
  `ad279f33…`, clog `a806be07…`). Five route commands per COMMON-LAWS:
  cabol parse → exit 1 (`[CABOL-SYNTAX-ERROR] …:10:36` + `Error:
  Unknown keyword '0'` — the recorded baseline reproduced exactly);
  pascard parse → exit 1; adabasic parse → exit 1; karda check →
  exit 1; cardalog check → exit 1.
- **Additive-only.** (i) Lexer mechanics read: word rule `identifier
  as id { match to_upper id with … }` (`src/parser/lexer.mll:248-251`,
  `identifier = letter alphanumeric*` with `-`/`_` at :117-118) —
  `MOD-INTEGER` stays one IDENTIFIER by longest match; `MOD` not added
  to `is_value_producing_token` (`src/parser/lexer.mll:60-70`), so
  `A MOD -2` lexes a signed literal → parses clean (executed: exit 0).
  (ii) Repo-wide grep for bare `MOD` as an identifier in `*.cabol`:
  every hit is column-7 comment text (inert under the comment rule,
  `src/parser/lexer.mll:134-146`); no existing artifact names anything
  `MOD`. (iii) Corpus spot-check — parsed CU-228, CU-229 (the two
  `FUNCTION MOD-INTEGER` users), CU-023, CU-132, CU-024 against their
  VERIFICATION.md baselines: all five exit 1 = recorded. (iv) menhir
  `--explain` on base vs HEAD grammar in scratch dirs: both report
  "5 states have shift/reduce conflicts / 6 states have reduce/reduce
  conflicts / 7 s/r + 180 r/r arbitrarily resolved" — zero new
  conflicts; report §6.4 verified. (v) Golden no-drift: see finding 1
  (pre-existing failure identical at base; every other golden passes).
- **Implementation correctness.** Full diff read. Desugar target
  `OpFunctionCall ("MOD-INTEGER", …)` dispatches to `PMod`
  (`src/cps/transform_expr.ml:1224-1226`) → `ModInteger`
  (`src/uplc/codegen_textual.ml:122`); `/` → `PDiv` → `QuotientInteger`
  (`src/uplc/codegen_textual.ml:119`). CEK reference semantics read
  (`src/backend/eval_reference.ml:632-655`): `quotientInteger` =
  zarith `Z.div` (truncates toward zero), `divideInteger` = `Z.fdiv`
  (floor), `modInteger` = derived Haskell-mod (sign of divisor),
  zero divisor → `Step_fail "…: divide by zero"` (`uplc_div`,
  eval_reference.ml:227-230). The report's semantics table is accurate
  against the shipped code, including its honest correction of WO
  constraint 2's parenthetical. Report §6.3's sourcemap naming bug is
  real: `Divide -> "divideInteger"` at
  `src/cps/add_locations_enhanced.ml:68-71` vs codegen's
  `QuotientInteger` — pre-existing, out-of-ACL, correctly left unfixed.
  STMT002 exists pre-existing (`src/validation/validator.ml:169`),
  untouched.
- **Tests (run myself, serialized).** `dune exec test/test_call_statement.exe`
  → `Ran: 14 tests … OK`; `test/test_call_cps.exe` → `Ran: 156 tests …
  OK`; `test/test_features.exe` → `Ran: 22 tests … OK` — matching the
  report's counts (4+10, 143+13, 18+4). `DUNE_CACHE=enabled direnv
  exec . dune test -j 1 test` (dune's affected-test selection): 5
  failing suites — `constant provenance:6/7`, `CPS producer
  seams:0/1/10/11/12/13`, `flagship-envelope:5`, `threshold-v2:15`,
  `test_blaster_theorem_keywords:2` — every signature present in
  `base-test-failures.txt`; the lane's suites green in the same tree.
  Full-repo `dune test -j 1` not run by me (controller's merge gate),
  and `make compile-examples` not run (WO does not flag codegen
  impact); both reported as not run.
- **Test quality.** DoD (a) positive semantics incl. signs: CEK matrix
  on concrete inputs through `Backend.Compile.compile_from_cps` +
  `Eval_reference.run_applied` — `7 MOD 2 = 1`, `-7 MOD 2 = 1`,
  `7 MOD -2 = -1`, `6 * 7 = 42`, `-7 / 2 = -3`, `7 / -2 = -3`,
  `7 / 2 = 3` (`test/test_call_cps.ml:9285-9325`). DoD (b) zero-divisor:
  runtime fail-closed CEK tests for both `/` and MOD incl. the
  "divide by zero" message assert (`test_call_cps.ml:9327-9358`), plus
  check-time PARSE-040 tests for `0`/`ZERO`/`ZEROS`/`ZEROES`. DoD (c)
  located diagnostics: line+column asserted exactly at the MOD word
  with `diagnostic_code` checks (`test/test_call_statement.ml:262-300`).
  Also: AST-equality word vs FUNCTION (`.node`, positions excluded by
  design and stated), precedence both directions, IF-condition shape,
  codegen builtin walks (`*`→multiplyInteger, `/`→quotientInteger,
  MOD→modInteger, MOD-in-IF), keyword non-disturbance
  (`MOD-INTEGER`, `WS-SUF-MOD`). These are value-level, not
  structural smoke.
- **Report honesty.** §1 files/commits match the diff exactly; §3
  suite counts reproduced; §4 pins and five exits reproduced incl.
  the exact baseline diagnostic; §6 findings 3 and 4 verified true by
  me; the two base signatures not appearing in the author's capture
  are explicitly flagged "not run here, reported as such". The
  REGISTER PROPOSAL numbering (CBL-31 continuing after CBL-30) checks
  out against `sections/cabal.md` (last rule CBL-30 at :359); register
  files untouched by the lane.

## Not run

- Full-repo `dune test -j 1` (controller's serialized merge gate).
- `make compile-examples` (not demanded: WO flags no codegen impact).
- Blaster/lake anything (no lake/lean commands needed, per COMMON-LAWS).
