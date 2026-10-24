verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
author: muse
round: 1
base: e6fac905cf38c6a588a7c9f9f2052fe5dc658ae8
head: dfc8477a64fa431fbe8040b54a3f6949938363e3
branch: family/defects-review-20261022

## Findings

### R1 — Preserve the parsed buffer's diagnostic source line (medium; blocking)

The diagnostic consolidation in ae1581f3a drops source context from the public `Parse.parse_string` path. `src/parser/parse.ml:100–116` extracts the actual buffer line, then retains only the analysis produced from it. `src/parser/error_report.ml:95–111` obtains the line again exclusively from the filesystem. Consequently, `Parse.format_error` loses the source line and caret for `<string>`, untitled documents, or other nonexistent filenames. For an unsaved buffer whose filename exists, it can instead display an unrelated disk line with a caret attributed to the buffer's position.

Independent reproduction (`semantics.py`, final result `semantics.json`; also the minimal `diagnostic_buffer.py` probe): parse

```text
IDENTIFICATION DIVISION.
CONTRACT-ID. Test.
BOGUS.
```

with the nonexistent probe filename `virtual-buffer.cabol`. Both versions report line 3, column 5. Base retains `3 | BOGUS.` and a caret in the formatted message; HEAD has neither source nor caret. Then write three different disk lines, ending in `STALE_DISK_CONTENT`, and parse the same buffer again. HEAD renders:

```text
virtual-buffer.cabol:3:5: Syntax error

   3 | STALE_DISK_CONTENT
     |      ^
```

Base has the duplicate-renderer defect under review, but still retains the actual `BOGUS.` source block. HEAD removes that useful block as well as the duplicate. This is a regression in the changed diagnostic path, not a request to improve an unrelated diagnostic. The current renderer tests use real files or synthetic error records without buffer content, so they miss it.

Exact required change list:

1. Preserve the actual source-line snapshot for syntax errors produced by `parse_string` and make it available to the single renderer. Prefer that snapshot to rereading the filename. Keep summary/details separate from layout; do not restore nested formatted headers or caret blocks.
2. Add regressions through `Parse.parse_string` followed by `Parse.format_error` for both a nonexistent filename and a filename whose disk contents differ from the supplied buffer. Require the supplied line, exactly one rendered header/source/caret block, `column` spaces after the caret gutter, and retained analysis/help. Retain the existing fallback for synthetic errors that have no available source.
3. Keep the machine-readable file, line, column and code unchanged, and rerun the affected diagnostic/LSP checks.

No other code change is required by this verdict. The observations below distinguish accepted fixes, evidence limits and nonblocking documentation issues.

### CORRECTNESS-3 — Sound singleton continuation substitution

The changed arm descends into the strict subterm `arg`. For finite CPS terms it terminates; it never reconstructs a removed call or duplicates its argument. Every remaining constructor is covered by the existing traversal. Other continuation names and primitive result-continuation names are retained. For nonrecursive `TLetCont(k, ..., definition, rest)`, substitution walks `definition` and stops at the shadowed `rest`; another continuation binder permits traversal of both children. `TLocated` wrappers are retained. Rule 2A's existing primitive-use guard still protects implicit calls.

I exercised 13 independent constructor/scope cases and a depth-5000 nested singleton argument. I also ran the committed 28-case suite against installed HEAD and replayed that exact suite against the base optimizer source in the OCaml interpreter. HEAD passes 28/28; base fails exactly the two new nested-use regressions. Through the real textual code generator and reference evaluator, the unwrapped input yields `Success(1)` at HEAD while base fails code generation with `Unbound continuation: k`. The outer-shadow variant yields `Success(1)` at HEAD and `Failure("error term")` at base.

Output identity is explained by absence of the affected nested pattern in today's sampled producers, not by that pattern being harmless. The fix's own outer-shadow regression proves it is harmful. Frontend/shared-builder call sites construct continuation arguments from variables or values; CABOL constant folding also creates value arguments. In seven real CABOL programs I replayed the actual AST-to-CPS transform and O3 optimizer with a probe copy of the base substitution arm counting matching calls and nested target uses. All seven optimized CPS results are identical; `compute_multi_target_test.cabol` exercises one identity-call substitution, with zero nested target uses. The other six have zero matching identity-call substitutions. This is sample evidence, not an exhaustive frontend reachability proof.

The inherited zero/multiple-argument target arm is unchanged; the identity-continuation argument here assumes calls conform to the singleton binder's arity. I do not claim this change repairs malformed-arity IR.

### CORRECTNESS-5 / COMMENT-5 — Force behavior and the separate apply-time gap

I wrote a 78-program differential matrix against the explicitly requested store pluc, which identifies itself as 0.2.0. It covers constants, closures, delays, delayed closures, double force, monomorphic and one-/two-binder polymorphic builtins at force counts 0–3, fully forced and under-forced partial applications, saturated applications, and selected/unselected case branches. It also contains six value-level bitwise probes. The same terms run through both installed reference-evaluator entries (`run` and `run_observed`); base evaluator source is replayed independently without rebuilding.

There are 69 matching success/failure outcomes and nine mismatches. Every mismatch is an under-forced builtin application already accepted by base, including applications subsequently wrapped in `Force`. No additional observed-mode mismatch occurred. Successful integer and bytestring results were compared at value level, not just by exit status. The committed Force suite passes 7/7 at HEAD; replay against base produces the four claimed rejection failures.

For example:

```text
(program 1.1.0 (force [(builtin ifThenElse) (con bool True)]))
```

HEAD and base succeed; pluc rejects at application with `expects 1 force(s) before arguments (got 0)`. `apply_value` must enforce the instantiation count before accepting the first argument; checking only upon saturation would leave this example wrong. DEBT-DEFECTS-2 is a real, pre-existing, separate application defect, rather than a regression introduced by this Force fix. The original CORRECTNESS-5 specifically concerns forcing constants/closures, with the old builtin no-op noted separately. Deferring application enforcement is reasonable for that finding's scope.

However, “Force matches pluc exactly” is too broad without this qualification. Even a fully forced partial builtin has different error wording: forcing a two-forced `chooseList` with one argument fails in both, but HEAD says `Too many forces ...`, whereas pluc says `Cannot force polymorphic builtin that already has arguments`. These wording differences are nonblocking here. The old Delay/Force-is-unsupported header is correctly removed.

Five accepting baseline rows were cross-checked with the actual tracer and `attribute.py --pluc`: CPU/memory residuals are zero and outcomes match on all five. I did not repeat the controller's 201-row campaign.

### CORRECTNESS-4 — Arity correction only widens validator admission

The evaluator, code generator and optimizer use three arguments: Bool, ByteString, ByteString. Independent unforced calls of and/or/xorByteString with both Bool flags agree with pluc at the byte value level. For each builtin, the validator accepts two-argument partial and three-argument saturated applications, and rejects four arguments. Since its check rejects only `actual > expected`, raising the expected count from 2 to 3 introduces no new arity rejection. Installed reg_A2 passes 9/9. The new committed test uses a redundant Force on this monomorphic builtin; my value probes use the legitimate unforced form.

### RESOURCE-1 — Mutex scope is safe; the regression spawns domains

`optimize_at_level` holds `optimize_mutex` across the existing work and uses `Fun.protect` to unlock. None of the invoked passes re-enters `optimize_at_level`; they have no callback that does so. A deliberate optimizer `Stack_overflow` fault injection followed by an O3 call completes, independently exercising exception release. The synthetic cyclic input used to inject the exception is not a frontend program.

The committed regression really calls `Domain.spawn` twice, each running 60 O1 optimizations, and joins both. Its OUnit runner being sequential does not serialize those spawned domains. Installed HEAD passes both cases, including exact single-run substitutions/result. The multi-domain assertion checks a bound, not that every unsynchronized read belongs to the caller's completed run; the mutable published record remains observable while another run executes. Output is independent of statistics, and the source diff adds no single-domain rewrite change.

The new comment incorrectly says no caller holds another mutex: `Compile.compile_from_cps` holds the existing compiler-state mutex before reaching this optimizer. The actual order is compiler-state mutex → optimizer mutex. No reverse acquisition exists in this path, so this is a comment correction, not a deadlock.

### ERROR-1/2/3 / RESOURCE-2 — Channel ownership and Result contract

After a successful open, each changed production channel is owned by exactly one `Fun.protect` finalizer using `close_in_noerr`. Open failure creates no channel. Normal completion, EOF and exceptional completion all execute that finalizer. Parsing does not independently close the same channel. The iterative line reader retains its fallback behavior and avoids recursion through a handler. Cache publication remains after the protected read, so failed reads do not publish content.

`parse_file` preserves its Result contract with explicit EOF and catch-all arms. The existing located lexer, parser, semantic and typed COPY handlers still run before those new fallbacks. Previously converted located errors retain their coordinates; newly converted outer exceptions previously escaped rather than providing a located parser Result. `parse_file_raw`'s resource protection includes `Lexer.from_channel`; its documented scope is distinct from `parse_file`'s new catch-all.

Installed channel-safety tests pass 10/10; processed-cache tests pass 4/4, including directory-read descriptor checks without skips. I did not induce a concurrent file shrink or allocator failure; those paths are supported by control-flow inspection, not claimed as dynamically reproduced.

### Diagnostic cluster / TEST-1/2/3 / DRY-3

For ordinary on-disk CABOL syntax errors, the consolidation works: one formatted location header and one caret, with exactly the reported zero-based column's padding and retained analysis/help. The CLI still emits the existing separate coded preamble from `Parse.print_error`; that preamble predates this lane. The old doubled header inside the formatted message and the second caret disappear. R1 is the remaining changed-behavior problem.

I ran two malformed programs per language through both installed HEAD compilers and the main checkout's installed compilers. All reject. PasCard, AdaBasic, Karda and CardaLog output is unchanged. CABOL preserves coordinates/help while removing the nested renderer and correcting the caret offset. The original AdaBasic repeated location/code prefix and Karda's filename-free diagnostic also remain unchanged; neither is claimed repaired here.

Main checkout source is e6fac905c. Its built copies of `parse.ml`, `error_report.ml` and `syntax_helper.ml` match that base's source bytes. I did not rebuild it or claim complete binary provenance from those copies. Binary paths/hashes are recorded in `inventory.json`. To remove dependence on that possibly stale build for the main new finding, R1 and the base CPS/Force regressions additionally use `git show e6fac905c:<path>` source in the interpreter with current unchanged lexer/parser dependencies.

The real installed LSP diagnostic path on the unsaved malformed source still produces code `CABOL-SYNTAX-ERROR`, start `(line=2, character=5)` and end `(2,6)`: LSP line numbering correctly converts parser line 3 to zero-based 2, retaining column 5. The installed eight-case compile-helper suite has only the already-recorded case-5 failure (`expected: 1 but got: 0`); no additional failure appears.

The location/caret tests now assert useful properties rather than blessing the old off-by-one. The shared OCCURS detector gives the expected missing-TIMES hint and suppresses it when TIMES is present. Parser dev tools return 0 on tiny.cabol and 1 on the invalid fixture. `test_parse` now asserts contract/paragraph/reject-reason semantics and failure status; `test_lexer` adds position checks. `test_parser` itself still has no expected-AST assertion: its changes are resource handling and exit-code integration. That part of the original TEST-3 criticism remains, although the strengthened shared-parser coverage makes it nonblocking for this batch.

### Remaining findings and deferrals

- DEAD-1/2/3 and YAGNI-1/2/3/4: searches across `src`, `test`, `scripts` (including `src/tools` and `src/lsp`; no separate root `tools`/`lsp` directories) find no remaining executable user of the removed helpers/field/constructors. Remaining names are historical comments or the unrelated TOTAL-PRICE inlay example. Implementations and relevant interfaces are removed together. No new semantic validator capability is claimed.
- DRY-2: environment rereading is aligned with CPS; an in-process empty → disabled → empty sequence passes. The duplicated implementation remains, but the reported behavioral drift is repaired.
- DRY-4: invalid arities are rejected before cursor mutation; valid 1/4/5-field handling agrees with the reader's arity rule. The two focused decoder tests pass.
- CORRECTNESS-2: `None` cannot collide with a legitimate zero mtime and bypasses both cache lookup and cache insertion. Three current tests pass. Those tests do not independently reproduce a successful read during a failed stat; I do not treat their new exported `get_mtime` signature as runtime failing-before evidence.
- COMMENT-1/2/4: changes correctly describe the existing extra CardaLog handler, O3-only statistics silence, and integer-to-bytestring padding. No executable code changes accompany those comment fixes.
- DEBT-DEFECTS-1 is a separate trailing-whitespace hint defect, not unfinished DRY-3 or removed YAGNI table behavior. Its description is inaccurate: `\s*` is literal `s` repeated zero or more times, so `IDENTIFICATION DIVISION` already fires the hint. `IDENTIFICATION DIVISION ` fails, while `IDENTIFICATION DIVISIONs` fires. `more_checks.json` records all three. Correct “never fires” in the debt note; replacing the class remains a separate bounded fix.
- DEBT-DEFECTS-2 is accurately a pre-existing apply-time defect. Qualify exact-pluc statements as described above. Neither debt entry is needed to explain a new compiled-output change.

The author's blanket “every fix verified failing-before” is stronger than what I independently established: CPS, Force and RESOURCE-1 have exact source-replayed failing regressions; some other cases, especially ERROR-3's initialization exception, are explicitly structural. No setup failure is counted as runtime proof.

## What I checked

All probes and command records are under:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/defects-probes/r1/
```

`commands.jsonl` records exact argv, working directory, explicit timeout, relevant environment overrides, return code, stdout and stderr for each probe subprocess. `run.py` supplies the existing install tree through OCAMLPATH; `ocaml_env.json` supplies the existing stubs. OCaml source replays run in the interpreter; no compiler/build command was used. Early probe setup/type errors and one initially unsuitable synthetic cyclic-input timeout are preserved in the journal; corrected probes, not those attempts, supply the results above.

Exact driver commands (from this worktree; set P to the directory above):

```sh
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/defects-probes/r1
timeout 20 git status --short --branch
timeout 20 git diff --stat e6fac905c dfc8477a6
timeout 20 git diff e6fac905c dfc8477a6
timeout 20 git diff --check e6fac905c dfc8477a6
timeout 700 python3 "$P/checks.py"
timeout 100 python3 "$P/base_regressions.py"
timeout 60 python3 "$P/base_regressions.py" base_resource
timeout 70 python3 "$P/semantics.py"
timeout 60 python3 "$P/diagnostic_buffer.py"
timeout 70 python3 "$P/cps_corpus.py"
timeout 180 python3 "$P/differential.py"
timeout 70 python3 "$P/force_followup.py"
timeout 450 python3 "$P/samples.py"
timeout 230 python3 "$P/nontrivial_samples.py"
timeout 450 python3 "$P/diagnostics.py"
timeout 180 python3 "$P/more_checks.py"
timeout 70 python3 "$P/lsp_probe.py"
```

The full diff was inspected in path-grouped invocations of the displayed diff command; no diff whitespace errors. Searches included:

```sh
timeout 20 rg -n 'syntax_patterns|get_keyword_suggestions|error_context|get_context_help|to_position_tracker_mappings|dead_code_eliminated|InefficientPattern|InvalidScottEncoding|UnguardedRecursion|< TOTAL-PRICE|format_syntax_error' src test scripts
timeout 20 rg -n 'optimize_at_level|with_compiler_state|with_.*lock' src/backend/compile.ml src/cps/transform*.ml src/common/phase_timings.ml src/cps/optimize.ml
```

Each installed OUnit binary below was invoked as `_build/default/<path> -runner sequential -no-output-file -no-cache-filename`, with TMPDIR=P and a 50-second subprocess timeout:

| Path | Outcome |
|---|---|
| test/cps/test_located_cps.exe | 28/28 |
| test/backend/test_eval_force.exe | 7/7 |
| test/backend/reg_A2_validate_forced_builtins.exe | 9/9 |
| test/reg_RESOURCE_optimizer_stats.exe | 2/2 |
| test/reg_ERROR_channel_safety.exe | 10/10 |
| test/reg_C13_processed_cache.exe | 4/4 |
| test/test_cache_mtime.exe | 3/3 |
| test/test_error_ranges.exe | 6/6 |
| test/reg_C01_column0_error.exe | 4/4 |
| test/reg_C06_copy_diagnostics.exe | 4/4 |
| test/reg_L5_comment_cliff_hint.exe | 3/3 |
| test/tools/test_vlq_decoder.exe | 2/2 |
| test/lsp/test_compile_helper.exe | 7/8; only known case 5 fails |

`base_regressions.py` source-replays the committed CPS and Force suites with the optimizer/evaluator replaced by base source; their expected nonzero test exits are evidence of the regressions, not harness failures. The separate resource replay is recorded in `base_resource.json`: it fails exactly the concurrent case with snapshot 1783 > 400, while the installed HEAD test passes.

Ten compiler outputs were freshly generated, FC00 and FC03 for all five languages, using `_build/install/default/bin/<language> compile <source> -o <probe-output>`, each bounded by 40 seconds. All ten SHA-256 hashes equal their baseline-r6 measure-row `uplc_sha256`. The original sample rows and exact commands are in `sample_rows.json`, `sample_results.json`, `nontrivial_sample_results.json` and the command journal. No golden files were rewritten.

`samples.py` also ran this exact command shape for each of the five saved FC00 accepting rows, with the paths/context IDs expanded in the journal:

```sh
python3 -B scripts/cost/attribute.py --uplc BASELINE_ARTIFACT --context CONTEXT_ID --pluc /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc --timeout 15 --json-out PROBE_JSON
```

Each has a 40-second outer subprocess timeout. CABOL (`fc00_byte`) gives CPU 7954499 / memory 42592; the other four (`spending_empty`) give CPU 5010547 / memory 17543. All report `d_cpu=0 d_mem=0 outcome_match=True`.

`diagnostic_buffer.py` intentionally exits 1 at this HEAD: both nonexistent-file and stale-disk assertions fail while the asserted machine position remains 3:5. This is the minimal R1 regression, not a setup failure.

The differential pluc command is `pluc --timeout 5 PROBE.uplc`, with a 10-second outer timeout. The plain/observed/base outcomes and raw pluc output are in `force_differential.json`. Malformed compiler comparisons and binary identities are in `diagnostic_results.json`, `diag_*.json` and `inventory.json`.

Limits: no full campaign rerun, no build, no release qualification, and no claim to have dynamically triggered every exceptional channel path or proved every possible frontend term unreachable. No stash operation or commit. Only this dossier and probe files were written.

## Backlog

Pre-existing, nonblocking observations: AdaBasic repeats its location/code prefix; Karda syntax diagnostics omit the filename; `test_parser` still lacks an expected-program oracle. These do not expand the required R1 change list. The existing DEBT-DEFECTS entries remain the place to track their respective separate defects.
