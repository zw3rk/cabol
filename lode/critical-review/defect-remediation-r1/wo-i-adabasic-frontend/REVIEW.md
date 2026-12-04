# WO-I (AdaBasic frontend lane) — defect-remediation r1 per-WO review

**Verdict: ACCEPT** (8/8 DEFs verified; findings below are non-blocking notes)

- Reviewed range: `54517ffa2..4afe52458f1e17a93095a18c524aba701cfd5ee6` on
  `family/adabasic-defect-r1`, worktree `cabol-adabasic-defect-r1`.
- Audit pin for citations: `4bb9e39c4e750112415365345b379ce2a02b9e9f`
  (packet §1). Packet: `lode/DEFECT-REMEDIATION-PACKET-2026-09-27.md` §WO-I.
  Decisions D-1..D-7 (DEFECT-REMEDIATION-DECISIONS-2026-09-27.md) cover
  DEF-A/B/E/F/H only — none applies to WO-I; verified no D-n was required.
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md); date 2026-09-28; packet §2 rule 1
  (fallback named in the packet's own §2 for the per-WO reviews).
- Method: citations checked at the pin via `git show 4bb9e39c…:<path>`;
  fixes read in the range diff; regressions read and their fail-before
  mechanisms assessed against the pin code; gate claims cross-checked against
  the OUnit logs the worker's run left in the worktree `_build`. No builds or
  tests were executed by the reviewer (per review constraints).

## Range integrity

- `git log 54517ffa2..4afe52458` = 10 commits, all `fix(adabasic): DEF-I-…`
  on this lane (DEF-I-04 has two commits: the fix 137fd2e8d plus the
  installed-API digest-pin follow-up 4afe52458). No foreign commits, no
  merges. No attribution trailers in any message.
- Diff confined to `src/adabasic/` (8 files) and `test/adabasic/` (4 files) —
  inside the WO-I ACL.

## Per-DEF verification

### DEF-I-01 [HIGH] REM prefix noise filter — VERIFIED (fix + test)
- Citation real at pin: `src/adabasic/residual_sc_legs.ml:159-163` — `is_noise`
  used bare `String.starts_with ~prefix:"REM"` (line 163); `numbered_lines`
  (:173-177) filters before any route. Divergence cross-refs also real at the
  pin: the lexer's `rem_comment_start` (`syntax.ml`, requires REM + space/EOL),
  `surface.ml:~1692` and `adabasic_canonical_cli.ml:~45` (both require
  `"REM "` or exact `"REM"`).
- Fix (0ab34b234): `is_noise` now `starts_with "REM " || upper = "REM"` —
  exactly the packet's prescription and the sibling convention.
- Regression `test_woi_remediation.ml:52-69`: `REMQIRE TX_LOWER_BOUND >= 1000`
  must yield an Error naming the line; `REM c` / bare `REM` still comment.
  Fail-before verified by mechanism: at the pin the line was noise-filtered,
  leaving `REQUIRE HAS_SIGNER + ACCEPT` — a valid legs program, no Error, so
  `assert_error_mentions` fails. Post-fix error path verified by reading:
  the surviving line hits the legs parser's malformed/unknown-line arms
  (`residual_sc_legs.ml:961-978` region) whose messages embed the full line
  text (`%S line`) and carry `err_line`.

### DEF-I-02 [MEDIUM] negative VALUE_PAID_TO / TX_LOWER_BOUND — VERIFIED (fix + test)
- Citations real at pin: legs route accepted any `int_of_string_opt` result —
  `Some d -> legs := Valid d` (TX_LOWER_BOUND, ~:880-881) and
  `Some need -> legs := Paid (…)` (VALUE_PAID_TO, ~:921-922); record route
  `Some literal -> emit (Record_deadline_literal literal)` (~:255-256).
- Fix (cd6fbb918): `Some d when d < 0 -> err := Some "…must not be negative…"`
  on both legs sites; `Some literal when literal < 0 -> fail line "…must not
  be negative"` in the record route. Located, fail-closed, mirrors the
  parser's existing SIGNER_COUNT/AUTHORITY shapes — the packet's fix.
- Regression (:77-131): three negative-literal Errors across both routes
  (needle "must not be negative") + two non-negative positive-controls.
  Fail-before clear: at the pin all three negative sources compiled cleanly,
  so the Error assertions failed.

### DEF-I-03 [MEDIUM] unguarded `int_of_string` in parse_pluc_cost — VERIFIED (fix + test)
- Citation real at pin: `src/adabasic/residual.ml:~1282` —
  `Some (int_of_string (String.sub line start (!j - start)))` on the digit run.
- Fix (e5fe43d29): `int_of_string_opt` — exactly the packet's fix.
- Regression (:139-153): 20-digit cpu field must yield `cpu = None` with
  `mem = Some 200` still parsing, plus the documented example line. Fail-before
  is structural: a 20-digit decimal overflows OCaml's 63-bit int, so the old
  code raised `Failure` out of the test. Direct call, strongest shape.

### DEF-I-04 [LOW] `List.hd parameters` in FC03 catch-all — VERIFIED (fix + test)
- Citation real at pin: `src/adabasic/basic_fc03_residual.ml:292` —
  `| _ -> error_at (List.hd parameters).span parameter_error "FC03 parameters
  are incomplete"`.
- Fix (137fd2e8d): `| parameter :: _` (first-param span, as before) + explicit
  `| []` arm using the module's pre-existing `fallback_span` (defined :110) —
  the packet's "span-free error" for the empty case.
- Regression (:161-172): calls `configured_parameters [] policy` directly;
  asserts `Error` with `parameter_error` code. Fail-before structural: `List.hd
  []` raised `Failure "hd"` out of the test. The additive `.mli` export
  (`type policy` + `val configured_parameters`) enables the direct call; the
  installed-API digest pin was updated (4afe52458) — verified: md5 of
  `basic_fc03_residual.mli` (source and `_build/install/default/lib/cabol/
  adabasic/` copy) = `190bc42ea026534b024864825aa86946`, matching the new pin
  at `test_adabasic_installed_api.ml:106`.

### DEF-I-05 [LOW] duplicate SELECT CASE literals — VERIFIED (fix + test)
- Citation real at pin: `basic_check.ml:1292-1325` `check_cases` checked each
  arm in isolation (literal_expr → type match → body) with no cross-arm
  literal comparison.
- Fix (c68a70559): threads `seen` pattern literals through the loop;
  `same_literal` compares Int/Time by `Z.equal`, Bool by `Bool.equal`, enum
  constructors by normalized name (`key`); duplicate arm refused with new
  located code `ABAS-E2252` (`duplicate_case_literal`, basic_check.ml:33-37).
  All referenced constructors verified to exist (`Basic_core.Time of Z.t`,
  `Enum_constructor of enum_constructor` with `enum_name`/`name`); `ABAS-E2252`
  verified unique across `src/adabasic/`.
- Regression (:181-230): SELECT CASE with `CASE 1` twice must be refused with
  exactly `ABAS-E2252` via `Basic_check.check_source`; distinct-literal control
  still checks. Fail-before clear: at the pin the duplicate compiled cleanly
  (Ok), so the refusal assertion failed. Note: the code is pinned as a literal
  string (not via an mli export) so the test compiles against pre-fix sources;
  the tentative mli export was dropped in 4afe52458, keeping
  `basic_check.mli`'s digest `c22e3d67…` unchanged — verified by md5.

### DEF-I-06 [LOW] misleading `no artifacts` blueprint marker — VERIFIED (fix + test)
- Citation real at pin: `adabasic_main.ml:364-380` — the `emit_blueprint`
  None branch printed the bare `{"ok":false,…,"error":"no artifacts"}` while
  the real diagnostics went to stderr.
- Fix (fde4ff471): the None branch now summarizes the first Error diagnostic
  (location, code, message) as `"compile failed: …"` via the exported
  `Adabasic.json_escape` (adabasic.mli:43), keeping `"no artifacts"` only when
  no diagnostic exists; docstring updated. The packet's "include the
  diagnostic summary" option.
- Regression `test_woi_i06_cli.ml`: drives the real `adabasic_main.exe`
  (path injected via `ADABASIC_WOI_I06_CLI` in a new dune rule, mirroring the
  sibling CLI-test pattern) on a parser-refused source with `--blueprint`;
  asserts exit ≠ 0, `"ok":false` present, `"compile failed"` present, and
  `"error":"no artifacts"` absent. Fail-before clear: the old marker was
  exactly `"no artifacts"`, so the `"compile failed"` assertion failed.

### DEF-I-07 [LOW] legacy parser trailing garbage / REJECTION — VERIFIED (fix + test)
- Citations real at pin: `surface.ml:~412-421` `parse_accept_or_reject` used
  bare `starts_with ~prefix:"REJECT"` (so `REJECTION` parsed as
  `Reject "ION"` via `String.sub line 7`); `parse_residual_for` (:815) and
  `parse_residual_map_for` (~:1186-1220) both matched `tok :: _` after `>=`
  and never inspected the tail. (Packet's line range 1186-1220 names
  `parse_residual_for` but actually points at `parse_residual_map_for`;
  both functions carry the identical defect and both are fixed — see
  Findings.)
- Fix (f73e410ba): whole-token REJECT (`ul = "REJECT" || starts_with
  "REJECT "`); `[ threshold_tok ]` exact-single-token match + `| _ :: _ ->`
  located error on both FOR RESIDUAL forms. Exactly the packet's fix.
- Regression (:240-279): 8 direct parser assertions — REJECTION refused,
  `REJECT`/`REJECT <msg>` still parse (message `"later"`/`"reject"` pinned),
  trailing tokens refused on both forms, clean forms still parse. Fail-before
  clear on the three refusal tests at the pin.

### DEF-I-08 [LOW] evaluator AND/OR right operand — VERIFIED (fix; regression is latency-pinned, judged below)
- Citation real at pin: `basic_eval.ml:438-451` — the short-circuit arms
  passed `expression … right` straight to `finish` with no Boolean
  re-validation (left operand was checked; right was not).
- Fix (f65874193): both arms now match the right operand's result —
  `Ok (Boolean v, _) -> finish`, else `fail … "AND/OR operand was not
  Boolean"` — mirroring the eager path's check, the packet's prescription.
- Latency independently verified by the reviewer: `basic_eval.mli` exports
  only `evaluate_validator` / `evaluate_validator_with_context` (plus error
  strings) — the raw `execute` is not public; both entries call
  `validate_declarations` first (basic_eval.ml:916,949), and the preflight
  requires Boolean on both operands for And/Or
  (basic_eval_validation.ml:346-348,357: "binary expression type is
  inconsistent"). So `AND(true, 5)` is refused before the evaluator runs and
  no public-API test can fail on the old code — the worker's "no public
  fails-before" claim is true, and its measured "22/22 both ways" is coherent
  (the woi_remediation suite is exactly 22 tests, counted from the suite
  declaration).
- Standard judgment: packet §4 asks for a fails-before regression, but for
  this defect such a test is impossible without exporting the unvalidated
  `execute` (or a test-only backdoor) — an API-surface expansion the
  installed-API honesty inventory exists to prevent. The worker disclosed the
  latency in the commit message, measured it, and pinned the public
  fail-closed refusal plus unchanged Boolean-right-arm behavior. For a defect
  the packet itself rates "test-support only … latent inconsistency", this is
  the honest maximum and satisfies the standard in substance. Not a REVISE.

## not_reproduced / withdrawn items

None. All 8 DEFs were fixed; no NOT-REPRODUCED claims were made. The only
honest-limitation report is DEF-I-08's latency (adjudicated above as honest
and sufficient).

## Gate-claim consistency

- Worker claims (commit messages): 8/8 fixed; new suites
  `test_woi_remediation` (22 tests) and `test_woi_i06_cli` (1 test) wired into
  `test/adabasic/dune` (OUNIT_RUNNER sequential — packet §2 rule 3); full lane
  run green except two pre-existing failures, `installed-api:0` (bytecode
  facade, missing dllcabol_common_stubs.so) and `a4g-fc05-residual:12` (source
  map references), claimed verified identical on base 54517ffa2.
- Cross-checked against the OUnit logs the run left in the worktree
  (`_build/default/test/adabasic/oUnit-*.log`, all timestamped
  2026-09-28T15:25–15:29 UTC, i.e. after the final commit 4afe52458 at
  15:25:05 UTC): `woi_remediation` 22/22 green; `woi_i06_cli` 1/1 green;
  every other adabasic suite 0 errors / 0 failures except exactly
  `adabasic-installed-api:0:supported bytecode facade compiles and runs`
  (1 failure in 34) and `a4g-fc05-residual:12:source map references`
  (1 failure in 20) — matching the claims by name. `_build/install` carries
  the new fc03 mli digest (verified above), confirming the build tree matches
  the fixed source. The two failing areas (bytecode linking, fc05 source
  maps) are untouched by the WO-I diff, consistent with "pre-existing".
- The `make test-adabasic` target exists (Makefile:410).

## Findings

1. (non-blocking, packet nit) DEF-I-07's packet citation attributes
   "parse_residual_for never checks tokens after the threshold" to
   `surface.ml:1186-1220`, but `parse_residual_for` is at :815; the cited
   range is `parse_residual_map_for`. Both functions carried the identical
   tail-dropping defect and both are fixed, so the imprecision has no impact.
2. (non-blocking, disclosed) DEF-I-08 ships no fails-before regression —
   impossible via the public API (see above); latency honestly disclosed in
   the commit message with a measured both-ways rerun, and the mechanism was
   independently verified by this review. Packet §4's literal wording is
   unmeetable here; judged met in substance.
3. (non-blocking, intra-range churn) The DEF-I-05 commit message states the
   diagnostic is "exported from basic_check.mli as duplicate_case_literal" —
   true at c68a70559, then dropped in 4afe52458 with the test pinning the
   literal string instead. The drop is documented in the digest commit's
   message; the range-head state is self-consistent (digest unchanged,
   verified by md5).
4. (note) The "pre-existing on base" property of the two remaining gate
   failures is worker-claimed; the post-fix logs and the untouched-file
   analysis corroborate it, but the reviewer did not rerun the gate on base
   (see not_checked).

## What was NOT checked

- `make test-adabasic`, `dune build -j 1`, `dune runtest test/adabasic` were
  NOT executed by the reviewer (per review constraints — read-only). If
  executed, they would be:
  `cd /Users/angerman/Projects/zw3rk/cabol-adabasic-defect-r1 && dune build -j 1 && dune runtest test/adabasic`
  and `make -C /Users/angerman/Projects/zw3rk/cabol-adabasic-defect-r1 test-adabasic`.
- The two claimed pre-existing failures were not reproduced on base
  54517ffa2 (would require a base checkout/stash run in the worktree).
- The DEF-I-08 both-ways rerun (old evaluator, 22/22) is worker-claimed;
  the reviewer verified its mechanism and suite count instead.
- No value-level pluc execution of generated UPLC was run (none required —
  no DEF in WO-I is a miscompile of generated code; the packet's value-level
  rule targets miscompiles).

## Reviewer identity

GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max. Review provider per the user's 2026-09-28 direction (fourth
substitution law, CLAUDE.md); packet §2 rule 1. Date 2026-09-28.
