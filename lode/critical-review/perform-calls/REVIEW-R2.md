verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent narrow round 2 of muse's DEBT-D9 fixes, 2026-10-19. Reviewed `git diff 9baa9eefa bb6f2f8d7`, with `git diff 22d387f65 bb6f2f8d7 -- src` for shared-code behavior. Worktree HEAD was `bb6f2f8d713e35da94a617db6bc5e6f29585f5a4`. F5, F7, and F10 remain open. F1-F4, F6, F8, and F9 are resolved within this requested scope.

Evidence root: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/perform-calls-r2-probes`. Probe paths below are relative to that directory. Only this dossier and round-2 probe files were written. No product/test implementation edits, builds, dune, lake, commits, or pushes. All evaluation and parse-only checks used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`; the built OUnit executable reached that exact binary through a probe-local wrapper.

**Findings**

**F5 remains open — P1: the THalt guard misses halting pasted callees, allowing caller rejection to be bypassed.** `src/cps/transform_perform.ml:1829` checks only the unresolved raw body. A raw PERFORM marker contains no callee THalt. `src/cps/transform.ml:5452` later splices that halting body into an already-selected function; terminal-unit replacement does not turn THalt into the return continuation.

`f5-transitive/goback_transitive.cabol` adds one OUTER paragraph around round 1's mutating GOBACK paragraph. MAIN performs OUTER twice and then REJECTs. With INPUT-N=1, default and the reference reject with `Encountered error term`, while forced mode succeeds with `(program 1.1.0 (con integer 37))`. This reproduces at O1 and O3. INPUT-N=2 rejects in every mode. Default artifacts equal the reference for this small case.

This also affects shipping mode: `goback_transitive_shipping.cabol` adds 1,200 neutral `ADD 0 TO WS-Z` statements to OUTER, crossing the default sharing budget. Both default and forced now accept and return 37 at O1 and O3; the reference rejects. This is an actual new default verdict/value regression, independent of the preserved old loop defects. Evidence: `f5-transitive-results.json`, `f5-shipping-results.json`.

Required revision: apply the halt eligibility rule through pasted transitive callees, or otherwise preserve the pasted continuation behavior after resolution. Add a transitive mutating-GOBACK regression, including a shipping-budget case. The current direct-body GOBACK test passes but misses this path.

**F7 remains open — P1: returned LINKAGE writes still do not supply subsequent reads or calls.** `src/cps/transform_perform.ml:1852` and `:1865` exclude directly written LINKAGE leaves from unwrapping and identity overrides, even when those leaves are also read. `build_call` at `:2192`/`:2233` reconstructs arguments from the original script-context field chain. `function_writes_in_body` at `:180` deliberately excludes LINKAGE writes from the extra loop accumulators. The comment at `:1768` explicitly describes written values as an observable no-op. Adding a parameter and a return binder does not implement the selected value-parameter contract when the reads ignore those binders.

The valid read/change/write/read programs in `f7-observe/` snapshot a LINKAGE read, MOVE 7 to INPUT-N, snapshot whether the next read sees 7, MOVE 8 to INPUT-N, and read it again in MAIN. Two calls, transitive OUTER/CHANGE calls, and a VARYING loop are tested separately. The snapshots are encoded in the integer result, avoiding arithmetic on raw LINKAGE Data. For input 6 the decided function contract requires 878: the later call reads 8, the read after MOVE 7 sees 7, and MAIN sees 8. Actual forced output is `(program 1.1.0 (con integer 666))` in all three programs at O1 and O3. Each forced artifact differs from default; O1 artifacts contain real `__cabol_perf_fn_CHANGE_*` bindings, and the transitive case also contains `__cabol_perf_fn_OUTER_*`. These are actual function paths, not punts. Input 9 returns 866 instead of 878. Default and the reference have the same old invisible-write behavior; that parity does not establish the required capability. Evidence: `f7-observe-results.json`, plus `f7-results.json` and debug/map artifacts in `f7/`.

The regressions do not close this gap. `test/reg_D9_perform_calls.ml:788` expects rejection for inputs 6/7 after MOVE 9 and acceptance only when the original input already was 9; it pins invisible writes. The read-only test at `:775` has no changed-between-reads value and no parameter-structure assertion. Re-evaluating retained round-1 `linkage_read_fixed` artifacts satisfies every new read test outcome (default A6/R7; forced A6/R7/R2), and those old artifacts are already unequal. Thus that regression does not discriminate F7's former captured-chain implementation. Evidence: `discrimination-results.json`.

Required revision: use the current typed LINKAGE bindings for reads and call arguments, return/rebind writes so subsequent reads observe them, and carry those values through transitive callers and loops. Add a changed-value regression on a verified function path. Correct the F7 completion claim in DEBT/report; preserving the legacy invisible-write result is not this selected contract.

**F10 remains open — P2: an oversized nested statement bypasses the chunk limit and still produces an unparseable artifact.** `src/cps/transform.ml:5467` splits only the paragraph's top-level statement list. The single-statement branch at `:5469` emits its body without checking the 1500-node limit. The promotion/punt repair handles pasted PERFORM expansions, not a large authored IF/loop body.

`large/nested_if_1600.cabol` extends the original nested-read program with 1,600 neutral ADD statements inside one IF in INNER. At O1, both default and forced compilation succeed and emit 645,697 bytes, but fixed pluc `--parse-only` exits 2 with `Parse error: Term nesting too deep (max 1024)`. The reference emits 92,148 bytes, parses, accepts INPUT-N=14 with unit, and rejects 15 with an error term. This is the same evaluator-compatibility regression as F10 on another valid previously runnable source, under the shipping budget. Evidence: `large-results.json` and the retained source/artifacts.

The flat-body fix works: the larger 3,200-ADD leaf in `large/flat_3200.cabol` parses and accepts 14/rejects 15 in both modes at O1 and O3, matching the reference. It does not cover the indivisible nested-statement path.

Required revision: bound emitted nesting for large nested statements too, by a semantics-preserving split or appropriate fallback. Add this nested-body compile/parse/evaluate regression at O1. Retain the original flat-body regression and the working promotion/cascade checks.

**What I checked**

1. **Original probe table, both levels and modes, fresh reference comparisons.** `table.py` copies all 28 valid round-1 table sources and compiles each at O1/O3 in default, forced (`CABOL_DEBUG_PERFORM_CALL_BUDGET=0`), and reference modes: 168 successful compiles and 168 successful parse-only checks. The 348 evaluations compare status, normalized error kind, and first-line returned value; file/line prefixes in evaluator diagnostics are not treated as different error kinds. `table-results.json` retains full commands/stdout/stderr and SHA-256s; `table-summary.json` retains normalized comparisons. All default table evaluations match the reference. All 52 small-program default artifacts (26 sources × two levels) are byte-identical to it; the two inflated table programs intentionally select sharing and change bytes.

The following outcomes hold at both O1 and O3. A means exit 0 with `(program 1.1.0 (con unit ()))`; R means exit 6, `Encountered error term`, no returned value; M means exit 4, memory/arena limit, no returned value. Inputs are listed in result order. Default/reference columns agree.

| Probe | Inputs | Default/reference | Forced |
|---|---|---|---|
| write | 6, 7 | A, R | A, R |
| fresh_read | 7, 8 | A, R | A, R |
| nested_write | 4, 5 | A, R | A, R |
| nested_read | 14, 15, 0 | A, R, R | A, R, R |
| main_and_para | 2, 3, 1 | A, R, R | A, R, R |
| thru | 8, 9, 0, 4 | A, R, R, R | A, R, R, R |
| varying | 4, 5 | R, R | A, R |
| until | 4, 5 | M, M | A, R |
| varying_direct_acc | 4, 5 | A, R | A, R |
| until_direct_acc | 4, 5 | A, R | A, R |
| varying_call_non_tail | 4, 5 | R, R | A, R |
| until_call_non_tail | 4, 5 | M, M | A, R |
| exit | 4, 5 | R, R | A, R |
| tail_loop | 6, 7 | R, R | A, R |
| call_then_tail_loop | 8, 9 | R, R | A, R |
| loop_reject_rest | 1, 2 | A, R | A, R |
| if_loop_reject_rest | 1, 2 | A, A | A, A |
| set88_fixed | 1, 2 | A, R | A, R |
| linkage_read_fixed | 6, 7 | A, R | A, R |
| linkage_write_move | 6, 7, 9 | R, R, A | R, R, A |
| readonly | 1, 2 | A, R | A, R |
| goback | 1, 2 | R, R | R, R |
| goback_write | 1, 2 | R, R | R, R |
| readonly_error_order | 2 | R | R |
| collision | 9, 10 | A, R | A, R |
| ret_collision | 18, 19 | A, R | A, R |
| large_linkage | compile/parse only | success | success |
| large_nested_read | 14, 15 | A, R | A, R |

The only default/forced differences in this original table are the known pasted-form failures: VARYING/UNTIL tail and non-tail calls, EXIT, tail_loop, and call_then_tail_loop. Their default artifacts equal the reference at both levels. `if_loop_reject_rest` still accepts the rejecting input in all three modes, also byte-identical to reference in default. It is recorded as the unchanged old defect, not as a successful continuation fix. Syntax-invalid preliminary SET/STOP/arithmetic-on-raw-Data attempts were not promoted to runtime evidence.

2. **Per-finding resolution.** F1 now gets 14 rather than 0 through nested reads. F2 gets correct THRU, pasted-caller and loop-tail results. F3 executes the caller rejection in both reported new failing shapes, with old default defects preserved as above. F4 now reports the paragraph's error term before division by zero. F5's direct case is fixed, but the transitive case above is not. F6, F8, F9 pass the independent checks below. F7/F10 remain open for the demonstrated paths.

3. **F6/F9: names and maps.** `maps_names.py` compiles a nested source with maps at O1/O3 and decodes VLQ segments. OUTER applications map to PERFORM lines 27/29, INNER applications to 36/37; O1 call continuations map to their respective call lines, and the shared ADD retains line 39. No coordinate bounds errors. At O3 some call-continuation bindings are optimized away; remaining call mappings retain their sites. Function-definition binders may map to their definition region; they are not mistaken for applications. All five tested generated prefix families (`__cabol_perf_fn`, `ret`, `chunk`, `unit`, `uw`) are rejected in source declarations with `CABOL-SYNTAX-ERROR`, consistent with lexer `identifier = letter alphanumeric*`. The old collision probes now preserve values in both modes. Evidence: `maps-names-results.json`.

4. **F8/ruling 25.** All 112 default/forced table compiles have no `cabol-perform-*` stderr with diagnostics unset. An independent 1,200-statement halting fallback compiles successfully and emits none at O1/O3. Setting `CABOL_DEBUG_PERFORM_PUNTS=1` produces the expected halt punt, with identical output bytes to its no-debug compile. Existing older CPS optimization/file-write messages remain. Evidence: `silence-results.json`.

5. **Default corpus identity.** Independently compared the already-produced controller directories `o3perf/corpus-fix2` and `o3perf/corpus-perform-fix1`: all 246 common UPLC files are byte-identical; CU-229 is the sole candidate-only UPLC. This reuses supplied compile evidence and performs fresh byte/hash comparison, not another corpus compilation. Evidence: `corpus-identity-results.json`. It does not exclude the new shipping-budget F5/F10 counterexamples above.

6. **Regression execution and discrimination.** Ran the already-built `reg_D9_perform_calls.exe` sequentially with only cases 4-20 selected: 17 pass, four original cases deliberately skipped, exit 0. No rebuild. The wrapper delegates only to fixed pluc. `regression-results.json` includes the exact command. Re-evaluated retained round-1 artifacts with the relevant new assertions: nested-read, THRU, pasted-caller, loop tails, rejection-after-loop, error-order, GOBACK, old-prefix capture and original large-body parser failures are discriminating. Source/binder and retained map inspection establish the old-name and old-call-location failures; old punt evidence establishes the original diagnostic leak. The read-only F7 test also passes the old artifacts, as detailed in the finding. The two left-as-is cases are characterizations and already passed in round 1. I did not rebuild round-1 libraries or claim a fresh execution of the new test executable linked to old code. Thus the report's blanket statement that every new regression fails on round 1 is not independently confirmed and is false for the read-only F7 assertions. Evidence: `discrimination-results.json`, round-1 dossier/artifacts, current test source.

7. **Larger programs.** `large.py` checks the original nested structure with a 3,200-statement flat leaf, a 1,600-statement nested IF, and a large halting-callee promotion/punt cascade in all three compiler modes at O1/O3. The nested IF passes at O3 in all modes (A14/R15), but fails parsing at O1 in both candidate modes as detailed above. The halting-callee cascade parses and rejects 14/15 with an error term in all modes at both levels. Candidate modes are byte-identical to each other; they have the same size as reference but different hashes (the first difference is a fresh binder suffix). This synthetic over-budget case establishes verdict/error parity, not reference byte identity. Complete compile, parse, evaluation, size and timeout records are in `large-results.json`. The O1 nested-statement failure above is decisive; successful flat-body results do not qualify that path.

Reproduction from this worktree, using the existing installed compiler and reference compiler supplied in the request:

```sh
PROBES=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/perform-calls-r2-probes
python3 -u "$PROBES/table.py"
python3 -u "$PROBES/f5_transitive.py"
python3 -u "$PROBES/f5_shipping.py"
python3 -u "$PROBES/f7_observe.py"
python3 -u "$PROBES/large.py"
python3 "$PROBES/maps_names.py"
python3 "$PROBES/silence.py"
python3 "$PROBES/corpus_identity.py"
python3 "$PROBES/regression.py"
python3 "$PROBES/discrimination.py"
```

`table.py` records every full compiler/evaluator invocation. Compiler subprocesses are bounded at 180 seconds; parse-only checks at 30 seconds; evaluations use pluc `--timeout 10` and an outer 15-second bound; the selected regression run has an outer 180-second bound. The reference is the supplied `a50423328` compiler, whose CPS matches the pre-change base. No performance claim or broad assurance milestone is made. Author reports are claims to check, not substitute runtime evidence.
