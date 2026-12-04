# WO-C defect-remediation r1 review — parser / common / preprocessor / validation / lsp

**VERDICT: ACCEPT**

- Reviewed range: `1422ac6e4..39b708eb6` (WO-C commits `ab532f1c8` DEF-C-01/07/10,
  `755b4b58f` DEF-C-02/11, `82ba8aa70` DEF-C-03/04/05/12, `39b708eb6`
  DEF-C-06/08/09/13), scope-limited to `src/ test/` per the review ask.
- Audit pin for all citations: `4bb9e39c4e750112415365345b379ce2a02b9e9f`
  (packet §1), checked via `git show <pin>:<path>`.
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  reasoning max, fresh context — review provider per the user's 2026-09-28
  direction (fourth substitution, CLAUDE.md); date 2026-09-28;
  defect-remediation r1 per-WO review (packet §2 rule 1). Reviewer is not the
  worker (workers were GLM-5.3-Flash per the dispatch record).
- Controller decisions D-1..D-7: none concern WO-C; no D-n implementation to
  verify here.

## Per-DEF verification

### DEF-C-01 [HIGH] error printer crashes on column-0 diagnostics — verified-fix+test
- Citation at pin: `src/parser/error_report.ml` — `spaces n = String.make n ' '`
  at :29, used unclamped at :53, :60, :68; `src/parser/syntax_helper.ml:167`
  `String.make (column - 1) ' '`; `src/cabol.ml` main `with` block (~:780-789)
  catches only `Failure`/`Arg.Bad`/`Arg.Help`, so `Invalid_argument` escapes.
  Trigger confirmed at pin `src/parser/parser.mly` (~:222-226):
  `raise_semantic "CABOL-TARGET-MISSING" $startpos $endpos` on the
  no-COMPILER-TARGET production. All citations real.
- Fix (range diff `src/parser/error_report.ml`, `src/parser/syntax_helper.ml`):
  `let caret_pad = max 0 (err.column - 1)` used at all three error_report sites;
  `String.make (max 0 (column - 1))` in syntax_helper. Exactly the packet's fix,
  all four sites.
- Regression test `test/reg_C01_column0_error.ml` — this is the packet's
  required rendered-caret fixture test: `caret_line column` builds the literal
  `"     | " ^ spaces ^ "^\n"` block and asserts it appears in the rendered
  output for column 0 (caret at column 1), column 3 (non-regression),
  `Syntax_helper.format_syntax_error` at `pos_cnum = 0`, and the full trigger
  contract through `Parse.parse_file → Error {column = 0} → format_error`
  rendering the caret. Fail-before mechanism verified against the pin: column 0
  → `String.make (-1)` raises `Invalid_argument`, so tests 1, 3, 4 fail before
  the fix. Honest.

### DEF-C-02 [HIGH] CIP-57 blueprint PIC X(29) emitted as "integer" — verified-fix+test
- Citation at pin: `src/common/cip57.ml:160-168` — `primitive_schema` checks
  `pic_is_digit` (contains '9'/'S') before `pic_is_alpha` (contains 'X'/'A');
  `"X(29)"` contains '9' → "integer". Sibling `Type_checker.classify_pic` at pin
  `src/validation/type_checker.ml:48-55` checks X/A/x/a first. Citations real.
- Fix: alpha checked first in `primitive_schema` (diff confirms order swap with
  comment). Matches the packet's preferred fix (sharing a classifier was the
  "if practical" alternative; the order fix is what the packet prescribed).
- Test `test/reg_C02_cip57_pic.ml`: asserts the packet's acceptance verbatim —
  `X(29)` → `"bytes"` and `9(29)` → `"integer"` at both `primitive_schema` and
  `entry_schema` level, plus `S9(4)`/`999`/`A(10)`/`X`. Fail-before: at pin
  `pic_is_digit "X(29)" = true` → "integer" ≠ "bytes" → first assert fails.
  Honest.

### DEF-C-03 [MEDIUM] div-by-zero lint doesn't recurse into Divide operands — verified-fix+test
- Citation at pin: `src/validation/validator.ml:154-165` — the
  `AEBinary (_, Divide, right)` arm checks only `right.node` for `OpInteger 0`
  and returns; neither operand recursed. Real.
- Fix: arm binds `left`, and after the immediate-divisor check recurses
  `check_div_zero left.node; check_div_zero right.node`. Matches packet.
- Test `test/reg_C03_divzero_lint.ml`: end-to-end parse+validate;
  `( 1 / 0 ) / WS-Y` and `1 / 0 / WS-Y` must yield STMT002, `WS-Y / 0` still
  does, clean chain stays clean. Fail-before: at pin the outer Divide's right is
  `WS-Y` (not literal 0) and the inner `1 / 0` is never visited → no STMT002 →
  tests 1-2 fail before. Honest.

### DEF-C-04 [MEDIUM] validation walkers skip SEARCH bodies and size-error handlers — verified-fix+test
- Citations at pin: `iter_statement` (:225-250 window) has no `SearchStmt` case
  (falls to `| _ -> ()`); `statement_has_midnight_only` (:296-326 window) has
  neither `SearchStmt` nor any `on_size_error` recursion. Both real.
- Fix: `iter_statement` gains `SearchStmt` (SearchBasic when_clauses + at_end,
  SearchAll when_clause stmts + at_end), mirroring `validate_statement`'s
  existing coverage (compared side by side in the current tree — identical
  shape); `statement_has_midnight_only` gains the same Search coverage plus
  Add/Subtract/Compute `on_size_error`/`not_on_size_error` lists (placed after
  the earlier `disclosure = true` arms, so match order is correct). Matches
  packet.
- Wiring confirmed: TARGET004 is raised from `statement_has_midnight_only`
  (validator.ml:495) and TARGET013 from `iter_procedure_statements`/
  `iter_statement` (validator.ml:529, cardano_only_statement_message), so the
  fixed walkers are on the cited diagnostic paths.
- Test `test/reg_C04_target_walkers.ml`: DISCLOSE-in-SEARCH-WHEN → TARGET004,
  DISCLOSE-in-ADD-ON-SIZE-ERROR → TARGET004, REJECT-in-SEARCH under
  MIDNIGHT-ZKIR-V1 → TARGET013, plus two clean negatives. Fail-before: at pin
  both walkers skip those containers → the diagnostics never fire → tests 1-3
  fail before. Honest.

### DEF-C-05 [MEDIUM] type checker skips FOR EACH / EVALUATE MATCHING / SEARCH — verified-fix+test
- Citation at pin: `src/validation/type_checker.ml:197-259` — window contains
  `EvaluateStmt` and `PerformStmt (PerformVarying|PerformUntil)` only; no
  `PerformVaryingMap`, `EvaluateMatchingStmt`, or `SearchStmt` cases. Real.
- Fix: `PerformVaryingMap` joined to the existing body-recursion arm;
  `EvaluateMatchingStmt` arms + when_other; `SearchStmt` SearchBasic/SearchAll.
  Exactly the packet's three recursion cases.
- Test `test/reg_C05_typecheck_recursion.ml`: real surface syntax
  (`PERFORM VARYING WS-K, WS-V IN WS-NUM`, `EVALUATE MATCHING … WHEN CONSTR 0`,
  `SEARCH … WHEN/AT END`) with a TYPE005-triggering COMPUTE inside each
  container plus a clean negative. Fail-before: at pin no recursion into these
  containers → warnings never surface → tests 1-3 fail before. Honest.

### DEF-C-06 [MEDIUM] InvalidReplacingClause escapes every handler — verified-fix+test
- Citations at pin: `src/preprocessor/preprocessor.ml` raises
  `InvalidReplacingClause` at :132 and :158 (REPLACING-with-no-pairs and
  SUPPRESSING-with-no-items); `src/parser/parse.ml:281-285` converts only
  `CopyFileNotFound`/`CircularCopy` (to `Failure` raises); LSP
  `src/lsp/lsp_workspace.ml:77` catches only `Failure`. All real.
- Fix: `parse_file` converts all three preprocessor exceptions into located
  `Result.Error` diagnostics with stable codes `CABOL-COPY-NOT-FOUND` /
  `CABOL-COPY-CIRCULAR` / `CABOL-COPY-REPLACING`, positioned by
  `locate_copy_stmt` (first occurrence of the copybook reference, else file
  start — safe once DEF-C-01's clamp is in). `make_error ~diagnostic_code`
  exists (parse.ml:75-82). The LSP indexer's now-dead `exception Failure _`
  arm is dropped. This is the packet's fix, including the located
  `CABOL-COPY-*` diagnostic the packet asked for.
- Test `test/reg_C06_copy_diagnostics.ml`: all three exceptions → typed Error
  with the right code and location (line 3 / line 4 assertions), an explicit
  `| exception e -> assert_failure` arm pinning the never-raise contract, and
  `format_error` invoked on the REPLACING error (renderer must not crash).
  Fail-before: at pin `InvalidReplacingClause` escapes `parse_file` uncaught →
  the exception arm fires → fails before. Honest.

### DEF-C-07 [LOW] PIC period push-back forgets pos_cnum — verified-fix+test
- Citation at pin: `src/parser/lexer.mll:446-451` — pushes back the period by
  decrementing only `lex_curr_pos`; the correct dual-rewind is the '-' rule at
  :189-193 (rewinds `pos_cnum` too). Real.
- Fix: adds `lexbuf.lex_curr_p <- { … with pos_cnum = pos_cnum - 1 }` beside
  the existing `lex_curr_pos` rewind, and updates the '-' rule's comment.
  Matches packet.
- Test `test/reg_C07_lexer_columns.ml`: drives the lexer directly over
  `"01 WS-A PIC 9(4). 01 WS-B"`, asserts the pushed-back DOT's
  `lex_start_p.pos_cnum = 16` (not 17). Fail-before: at pin `pos_cnum` stays at
  the post-lexeme position (17) → assert fails. Honest.

### DEF-C-08 [LOW] parse_file raises Failure instead of returning Error — verified-fix (folded into C-06)
- Citation at pin: `src/parser/parse.ml:281-285` vs `parse.mli` parse_file doc
  ("@return Ok with parsed program or Error with parse error"). Real drift.
- Fix: folded into DEF-C-06 exactly as the packet prescribed — no raise path
  remains for the preprocessor exceptions; `parse_file` returns `Error`
  results, and the LSP dead arm is removed. Verified in the C-06 diff above.

### DEF-C-09 [LOW] COPY regex can't express dotted copybook names — verified-fix+test
- Citation at pin: `src/preprocessor/preprocessor.ml:20-21` — name group
  `\([^ \t.\n]+\)` excludes dots. Real.
- Fix: name group becomes `\([^ \t.\n]+\(\.[^ \t.\n]+\)?\)` (one optional
  dotted extension); because Str lacks non-capturing groups the
  REPLACING/SUPPRESSING clause moved from group 3 to group 4, and
  `extract_copy_stmts` reads group 4 (diff confirms both halves). Matches the
  packet's "allow one dot in the name group".
- Test: `test/reg_C06_copy_diagnostics.ml` `test_dotted_copybook_name_expands`
  writes `reg-c06-pay.roll.cpy`, preprocesses `COPY reg-c06-pay.roll.`, asserts
  the field expands AND no stray `roll.` remains. Fail-before: at pin the match
  consumes `COPY reg-c06-pay.` leaving `roll.` in the text → the
  `not (contains … "roll.")` assert fails. Honest.

### DEF-C-10 [LOW] '*' comment rule measures the column after the '*' — verified-fix+test
- Citation at pin: `src/parser/lexer.mll:121-126` — uses `lex_curr_p`
  (post-match), so a '*' starting at column 19 measures 20 → MULTIPLY;
  adjacent level-number rules document and use `lex_start_p`. Real.
- Fix: `lex_start_p` in both the column computation. Matches packet.
- Test: `test/reg_C07_lexer_columns.ml` (header names DEF-C-07/C-10) —
  `String.make 19 ' ' ^ "* …"` must parse as a comment; a '*' in expression
  position past the comment area must still lex as MULTIPLY (negative
  control). Fail-before: at pin the comment-line fixture lexes MULTIPLY →
  parse Error → `parse` helper assert_failure. Honest.

### DEF-C-11 [LOW] expand_data_entry doesn't recurse into subordinates — verified-fix+test
- Citation at pin: `src/common/type_expansion.ml:40-53` — `expand_data_entry`
  maps only the top DataDescription, never `desc.subordinates`. Real.
- Fix: `let rec`, expands the description then
  `subordinates = List.map expand_data_entry desc.subordinates`. Matches
  packet.
- Test `test/reg_C11_usage_expansion.ml`: parses a real contract with nested
  `05 WS-INNER USAGE PKH`, asserts after `expand_program` the nested entry has
  `picture = Some "X(56)"` and no `Blockchain` usage, and the top-level path
  still expands. Fail-before: at pin the nested entry keeps `picture = None` →
  assert_equal fails. Honest.

### DEF-C-12 [LOW] PIC sanity regex rejects PICs the lexer accepts — verified-fix+test
- Citation at pin: `src/validation/validator.ml:83` —
  `Str.regexp "[9XSV()0-9]+"`, unanchored, missing the edit/format characters.
  Real.
- Fix: `[Ss9XxAaVvZzPp+,.$Bb0CcDdRr*()/0-9-]+$` — I compared member-by-member
  against the lexer's `pic_string` class at pin `src/parser/lexer.mll:112`
  (S s 9 X x A a V v Z z P p + - , . $ B b 0 C c D d R r * ( ) / 1-9 0):
  every lexer character is admitted, and the `$` anchor closes the trailing-junk
  hole. Matches the packet's "align with the lexer's pic_string" (shared
  validator was the alternative; the regex is lexer-faithful).
- Test `test/reg_C12_pic_sanity.ml`: 13 lexer-legal edit pictures
  (A(10), Z(4)9, x(32), 9(4).99, $$$9.99, ±9(3), comma, B/X mix, /, *, P, CR)
  must carry no DATA004; `Q(4)` (outside the class) must carry DATA004. The
  fixture honestly pairs an unrelated STMT001 error so the collector's warnings
  are observable, and says so in the header. Fail-before: at pin `A(10)` et al.
  fail the old class → DATA004 fired → test 1 fails before. Honest.
- Companion fixture change `test/test_ox_d03_type_errors.ml`: `PIC ZZZ` (now
  lexer-legal, would no longer warn) switched to `PIC Q(3)` — genuinely outside
  the picture class — preserving the boundary warning the old test pinned, with
  an in-source comment explaining the swap. Legitimate, not an assertion
  weakening.

### DEF-C-13 [LOW] processed-text cache key omits copy_dirs/mtimes — verified-fix+test
- Citation at pin: `src/preprocessor/preprocessor_cache.ml:53-54` —
  `make_cache_key content seen`, `get_processed`/`store_processed` on a global
  `cache` (preprocessor.ml:4, shared across same-process calls). Real.
- Fix: implements the packet's sanctioned alternative — the processed-text
  cache is dropped entirely (`preprocess_content` = `preprocess_content_uncached`;
  `processed_cache` field, `get_processed`, `store_processed` removed from ml
  and mli; mtime-validated copybook read cache kept). Repo grep found no
  remaining callers of the removed API.
- Test `test/reg_C13_processed_cache.ml`: same content + same seen under two
  different copy_dirs must produce different expansions (FROM-DIR-A vs
  FROM-DIR-B); repeat call consistent; copybook edit (sleep 1, rewrite) picked
  up. Fail-before verified structurally at the pin: both `preprocess_file`
  calls share `filename:"reg-c13.cabol"` and the same content → identical
  `(content, seen)` key → second call returns the first expansion → the
  FROM-DIR-B and VERSION-TWO asserts fail before. `unix` library is wired in
  the dune stanza. Honest.

## not_reproduced / withdrawn items

None. The packet's WO-C section lists DEF-C-01..C-13 as actionable; the worker
fixed all 13 and claimed no NOT-REPRODUCED and no withdrawals, and the four
commit messages contain no such claim either. Nothing to adjudicate; the
"13 fixed" count in the dispatch matches the 13 DEFs verified above.

## Gate-claim consistency (claims vs diff)

- Worker claims (commit messages): one commit per coherent cluster naming the
  DEF ids (packet rule 4 ✓); "Regression tests reg_C0x/reg_C1x … verified
  failing before" for every cluster; reg_C01 explicitly "caret-block fixtures".
- What the diff shows: 12 new reg test files (reg_C01, C02, C03, C04, C05, C06,
  C07, C11, C12, C13 — reg_C07 covers both DEF-C-07 and DEF-C-10, reg_C06 also
  covers DEF-C-09's dotted-name leg) + the test_ox_d03 fixture swap; every file
  is wired in `test/dune` with plausible library sets (`unix` for reg_C13).
  Every DEF named in a commit message has both a code change and a test whose
  fail-before mechanism I could derive from the pin code (documented per DEF
  above). No claim in the commit messages is contradicted by the tree; no
  golden regeneration was claimed or needed (no `examples/` changes in the four
  commits — consistent, since none of these fixes changes generated UPLC for
  existing examples; DEF-C-02 changes blueprint JSON, DEF-C-11 only extends a
  compile-time check to nested entries).
- Scope check: `git show --stat` per commit — the four WO-C commits touch only
  `src/{parser,common,validation,preprocessor,lsp}` and `test/` (reg tests,
  test/dune, test_ox_d03). No corpus trees, no examples, no Makefile, no lode
  files. The interleaved midnight commits in the range (MZK-J-01, DEF-E-30) are
  non-WO and excluded from this review per the ask.
- Post-range spot check: `git diff 39b708eb6..HEAD` on the WO-C paths shows only
  later WOs' additive changes (DEF-F-14 URI encoding in lsp_workspace.ml, a
  print_error diagnostic-code line in parse.ml) — nothing reverts a WO-C fix.

## What I did NOT check (not run)

- The packet's §4 gate — `dune build -j 1` + `dune runtest` on the touched
  packages — was NOT executed (review instructions forbid running builds/tests;
  the worker's green-gate claim is therefore accepted as a claim, not
  re-verified). Exact commands I would run:
  `dune build -j 1` and `dune runtest test/` (or per-package
  `dune runtest src/parser/test src/validation/test src/preprocessor/test` as
  wired), plus the individual runners e.g.
  `dune exec test/reg_C01_column0_error.exe`.
- The "verified failing before" claims were NOT re-executed by checking out the
  pin; I verified each fail-before mechanism analytically (pin code read against
  the test's assertions, per DEF above).
- OCaml compilation of the new tests (constructor/field names such as
  `SearchBasic { when_clauses; at_end; _ }`, `Parse.diagnostic_code`,
  `Lexer.next_token`) was cross-checked against `src/common/ast.ml`, parse.ml
  and parse.mli by reading, not by building.
- The LSP server end-to-end behavior (indexing a file with a bad REPLACING
  clause through an actual LSP session) — only the code path was reviewed.

## Evidence commands (representative)

- `git log --oneline 1422ac6e4..39b708eb6 -- src/ test/ scripts/ examples/ Makefile ':!examples/corpus-idiomatic/'` → the four WO-C fix commits (+ interleaved midnight commits, out of scope).
- `git show 4bb9e39c4e750112415365345b379ce2a02b9e9f:src/parser/error_report.ml` (etc. for every cited file) — all 13 DEFs' citations confirmed at the pin.
- `git diff 1422ac6e4..39b708eb6 -- <each touched src file>` — fixes read in range.
- `grep -rn "get_processed\|store_processed\|processed_cache" src/ test/ scripts/` → only the reg_C13 dune stanza name; no dangling callers.
- SHA256SUMS in this directory pins the range-end (`39b708eb6`) git blobs of
  every reviewed src file and reg test.
