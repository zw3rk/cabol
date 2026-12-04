verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent round 1 review of author muse's exact diff `22d387f65..311a4477a`, on `family/perform-calls`, 2026-10-18. Implementation files were not changed. No build, dune, lake, or commit was run. All evaluator processes used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` (the built regression executable reaches that absolute path through a probe-local wrapper).

Evidence directory: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/perform-calls-r1-probes/`. Paths below that name probe files are relative to this directory. The independent programs, UPLC, contexts, scripts, and JSON logs remain there.

**F1 — P1: Transitive reads are missing from function parameters.** `src/cps/transform_perform.ml:1298`, `src/cps/transform_perform.ml:1375`. `function_params` combines free variables of the paragraph's *raw* body with transitive writes. A paragraph marker carries none of its callee's reads. Consequently, an enclosing function can capture a callee's read-only WS variable from its definition site. In `semantics/nested_read.cabol`, MAIN sets WS-X to 2, calls OUTER, changes WS-X to 5, and calls OUTER again. OUTER calls INNER twice; INNER adds WS-X to WS-Y. Default accepts INPUT-N=14 and rejects 0; forced mode rejects 14 and accepts 0. Its dumped CPS defines OUTER with WS-Y only and passes literal 0 to INNER. Both optimization levels 1 and 3 reproduce the wrong verdict. `semantics/results.json`, `semantics/additional-values.json`, `semantics/nested_read.cps`, and `semantics/O3-results.json` contain the evidence.

Required change: compute transitive reads as well as writes through both pasted and selected callees; include every required call-site value in each caller's parameters. Add the changed-between-sites nested-read regression, with an artifact-inequality assertion and both 14 and 0 verdicts. Assert that no shared closure has a free WS reference to its definition-site binding.

**F2 — P1: Marker fallback loses writes in THRU, pasted callers, and loop tails.** `src/cps/transform_perform.ml:1558`, `src/cps/transform_perform.ml:1573`, `src/cps/transform_perform.ml:1579`. Only a bare marker in a TLet RHS gets the explicit call continuation. Located markers and nested expressions take `res_nohole`; its fallback pastes a body within the existing RHS instead of splicing the enclosing sequence, confining its bindings. In `semantics/thru.cabol`, two `PERFORM CHANGE-A THRU CHANGE-B` calls should produce 8: default accepts 8/rejects 0, forced rejects 8/accepts 0. In `semantics/main_and_para.cabol`, INNER is called from MAIN and a single-site OUTER: default accepts 2/rejects 1, forced rejects 2/accepts 1. The CPS dumps show the second mutation in a scoped ignore RHS. The same hole handling leaves `semantics/varying.cabol` rejecting the expected 4 and `semantics/until.cabol` exhausting pluc's arena in forced mode when the paragraph call is the loop body's final statement. Adding CONTINUE after that call makes forced mode correctly accept 4/reject 5. The original pasted loop cases also fail in the reference compiler; those old failures are not attributed to this diff, but the newly added function-write threading does not handle this required call position.

Required change: preserve an explicit continuation and returned bindings through located markers, THRU sequences, pasted callers, and final loop-body calls. Selected paragraphs must actually use their shared function at these sites. Add regressions for THRU and MAIN-plus-pasted-caller verdict flips, and VARYING/UNTIL calls as the final body statement without an artificial direct write or CONTINUE. Evidence: `semantics/results.json`, `semantics/extra-results.json`, `semantics/additional-values.json`, and `semantics/O3-results.json`.

**F3 — P1: A function ending in a loop can discard the caller's rejection.** `src/cps/transform.ml:4619`, `src/cps/transform.ml:4772`, `src/cps/transform.ml:5433`. The new tail continuation is recognized only when the local statement-list traversal reaches a directly final loop. The PERFORM-with-rest path passes `transform_stmts`, which drops that continuation while transforming its rest. `semantics/loop_reject_rest.cabol` has CHANGE perform BUMP and then a VARYING loop. MAIN calls CHANGE twice, then accepts INPUT-N=1 and rejects 2. Default and the reference compiler reject 2; forced mode accepts 2, at O1 and O3. `semantics/call_then_tail_loop.cabol` similarly accepts both 8 and 9 in forced mode, bypassing its final equality test. This reintroduces the consequential DEF-B-01 lost-rest behavior under function lowering.

Required change: carry the function's tail continuation through recursive rest transformation and every supported tail control-flow shape. Verify a rejecting continuation actually executes after a loop-ending function, including a preceding paragraph call. Preserve the established default behavior on paths not selected for function lowering. Evidence: `semantics/extra-results.json`, `semantics/reference-results.json`, and `semantics/O3-results.json`.

**F4 — P2: Zero-write functions evaluate the caller continuation too early.** `src/cps/transform_perform.ml:1444`, `src/cps/transform_perform.ml:1459`. When `spec.results=[]`, `nest_lambdas [] rest` is just `rest`, so call-by-value evaluates it while binding kc, before the paragraph runs. `semantics/readonly_error_order.cabol` first calls a read-only rejecting paragraph, then divides by zero. With INPUT-N=2 default reports `Evaluation error: Encountered error term`; forced mode reports `Evaluation error: Division by zero`. Both exit 6, so verdict-only comparison misses the regression. O3 reproduces it too.

Required change: represent the zero-result continuation as a delayed callable, for example a fresh unit-parameter lambda, and invoke it with unit. Add an error-kind/order regression, not just success-status parity. Evidence: `semantics/edge-results.json` and `semantics/O3-results.json`.

**F5 — P1: GOBACK changes the public outcome when the paragraph becomes a function.** `src/cps/transform_perform.ml:1354`, `src/cps/transform.ml:5441`. Selection has no non-terminal/THalt guard despite the author report and `lode/DEBT.md:477` saying those bodies remain pasted. Terminal-unit replacement leaves THalt untouched, so the function never invokes its caller continuation. `semantics/goback_write.cabol` increments WS-X, then returns 37 for INPUT-N=1; MAIN performs it twice and rejects. Default and reference reject with an error term. Forced mode succeeds with `(program 1.1.0 (con integer 37))`, at O1 and O3. INPUT-N=2 rejects in both modes. A write-free GOBACK test alone conceals this because F4 eagerly runs MAIN's rejection.

Required change: preserve the established pasted-form verdict, error kind, and returned value for THalt/GOBACK paragraphs when sharing them; do not bypass the rest of the caller. Add the mutating GOBACK regression. Make the documented guards describe the implementation truthfully. `STOP RUN` is not accepted by this parser; `semantics/stop.cabol` records the syntax rejection, so no STOP RUN runtime coverage is claimed. Evidence: `semantics/extra-results.json`, `semantics/reference-results.json`, and `semantics/O3-results.json`.

**F6 — P1: Both generated-name prefixes collide with legal user identifiers.** `src/cps/transform_perform.ml:1392`, `src/cps/transform_perform.ml:1399`, `src/cps/transform_perform.ml:1455`. The comment's assertion that underscores are illegal is false: `src/parser/lexer.mll:184` includes `_` in `alphanumeric`. `fresh_var` only increments a counter; it does not reserve source identifiers. `semantics/collision.cabol` declares the legal variable `cabol_perf_fn_CHANGE_4` with value 9: default accepts 9, forced reports `Type mismatch: Expected integer constant`. `semantics/ret_collision.cabol` declares and reads `cabol_perf_ret_3`: default accepts the expected sum 18, forced produces the same type error. O3 reproduces both. Both artifacts pass the CPS free-variable/continuation checks, which cannot detect capture by an existing binder.

Required change: allocate function, return, and call-continuation names without collision with any source binding in scope, respecting identifier comparison rules. Add regressions for both prefixes and correct the false lexer claim. Evidence: `semantics/collision-results.json`, `semantics/ret-collision-results.json`, and `semantics/O3-results.json`.

**F7 — P1: The selected LINKAGE contract is not implemented.** `src/cps/transform_perform.ml:1210`, `src/cps/transform_perform.ml:1308`, `src/cps/transform_perform.ml:1365`. All LINKAGE names are excluded from parameters, and a transitive LINKAGE write disqualifies a paragraph entirely. This conflicts with the user's explicit decision that every transitively read or written WORKING-STORAGE/LINKAGE variable is passed, with every write returned and rebound. `semantics/linkage_read_fixed.cabol` accepts 6/rejects 7 in both modes, but the reads remain field-chain captures rather than the specified value parameters. `semantics/linkage_write_move.cabol` is byte-identical under budget 0 and prints the LINKAGE-write punt. Its post-call read still observes the input, accepting 9 and rejecting 6/7; the reference behaves the same, so this is not evidence that writes are supported. `semantics/large_linkage.cabol` has enough neutral WS operations to exceed the shipping budget and is still punted with no debug variable.

Required change: implement typed call-site LINKAGE value extraction, parameter overrides, and returned-write rebinding through the authentic transform path, including transitive callers and loops. Add a discriminating read/change/write/read test that actually changes to function form. Do not describe an unchanged pasted rejection or punt as the selected capability. Evidence: `semantics/extra-results.json`, `semantics/additional-values.json`, and `semantics/large-linkage-result.json`.

**F8 — P2: Successful compiles emit the new punt diagnostic without debug opt-in.** `src/cps/transform.ml:5347`. The `List.iter` printing `cabol-perform-punt` is unconditional. With all CABOL debug variables removed, compiling `semantics/large_linkage.cabol` exits 0 and writes `cabol-perform-punt para=CHANGE reason=transitively writes LINKAGE variable INPUT-N` to stderr. This violates user ruling 25. The size diagnostic itself is correctly gated by `CABOL_DEBUG_PERFORM_SIZES=1`. Existing `CPS optimizations`/`Wrote` stderr messages also occur in the reference CLI; the added unconditional punt is the finding in this diff.

Required change: gate punt output behind an explicit debug diagnostic variable, and add a successful over-budget fallback compile that asserts no `cabol-perform-*` diagnostic without opt-in. Update the corresponding DEBT text. Evidence: `semantics/large-linkage-result.json` and `semantics/edge-results.json`.

**F9 — P2: New call-site source mappings point at MAIN rather than the PERFORM.** `src/cps/transform_perform.ml:1454`, `src/cps/transform_perform.ml:1544`, `src/cps/transform.ml:5343`. Call-resolution fresh names are minted after statement transformation, without preserving the call's source location. In the non-collision `semantics/write.cabol`, the two PERFORMs are lines 26 and 27, but both generated function applications and their call continuations map to line 25 (the MAIN label). The shared body itself correctly retains ADD's line 34. Decoded maps have no out-of-bounds coordinates; this is an attribution defect, not malformed source-map encoding. `source-maps.json` gives generated columns and decoded source coordinates; the CU-229 O1 map also passes coordinate bounds checks.

Required change: preserve the original marker/call location through resolution and attach it to each new call and continuation, while retaining the callee body locations. Add assertions for two distinct call sites and the shared body, and ensure collision fixes do not merge source-name attribution.

**F10 — P2: Shipping-budget sharing can exceed the fixed evaluator's parser depth limit on a previously runnable source.** `src/cps/transform.ml:5343`, `src/cps/transform.ml:5455`. `semantics/large_nested_read.cabol` extends the nested-read probe with 800 neutral `ADD 0 TO WS-Z` statements in the leaf. With no debug variable and O1, both compilers exit 0. The reference emits 51,330 bytes, passes `pluc --parse-only`, and accepts INPUT-N=14. The candidate emits 637,538 bytes and fails the fixed pluc parser with `Parse error: Term nesting too deep (max 1024)` (exit 2). This is a regression against the supported evaluator, not a claim that the UPLC grammar itself forbids such nesting. Backend CPS/UPLC structural validation did not catch it.

Required change: ensure the selected-function path preserves parseability and evaluation for this valid source at the shipping budget, including O1; add a default-budget compile/parse/evaluate regression. Address the emitted nesting rather than relying on the backend's structural check as evidence that pluc can consume the artifact. Evidence: `semantics/edge-results.json`, `semantics/large-nested-parse.json`, and the two retained UPLC files.

The changes above, plus their focused runtime regressions and updated truthful DEBT/USAGE descriptions, are the required revision list. Existing regression coverage must remain: the current write-return canary is discriminating, but it does not cover these failures.

**Probe table**

All rows use the fixed pluc, O1, and the same contexts for both modes. “Forced” means `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. A means successful evaluation with the shown payload; R means rejection (exit 6); M means arena exhaustion (exit 4). Inputs are INPUT-N in spending datums built with `scripts/cost/contexts.py`. Every semantic row changes artifact bytes except the explicitly punted LINKAGE-write row. Eight consequential cases were repeated at O3 with the same differential outcomes (`semantics/O3-results.json`).

| Probe (`semantics/<name>.cabol`) | Inputs | Default results | Forced results | Interpretation |
|---|---|---|---|---|
| write | 6, 7 | A(unit) / R(error term) | A(unit) / R(error term) | Expected value and rejection preserved. |
| fresh_read | 7, 8 | A(unit) / R(error term) | A(unit) / R(error term) | Expected value and rejection preserved. |
| nested_write | 4, 5 | A(unit) / R(error term) | A(unit) / R(error term) | Expected value and rejection preserved. |
| nested_read | 14, 15 | A(unit) / R(error term) | R(error term) / R(error term) | F1; forced also accepts 0, which default rejects. |
| main_and_para | 2, 3 | A(unit) / R(error term) | R(error term) / R(error term) | F2; forced also accepts 1, which default rejects. |
| thru | 8, 9 | A(unit) / R(error term) | R(error term) / R(error term) | F2; forced also accepts 0, which default rejects. |
| varying | 4, 5 | R(error term) / R(error term) | R(error term) / R(error term) | F2; old pasted failure matches reference. |
| until | 4, 5 | M(arena limit) / M(arena limit) | M(arena limit) / M(arena limit) | F2; old pasted failure matches reference. |
| varying_direct_acc | 4, 5 | A(unit) / R(error term) | A(unit) / R(error term) | Direct ADD 0 also threads state in the old form. |
| until_direct_acc | 4, 5 | A(unit) / R(error term) | A(unit) / R(error term) | Direct ADD 0 also threads state in the old form. |
| varying_call_non_tail | 4, 5 | R(error term) / R(error term) | A(unit) / R(error term) | CONTINUE exposes a working call continuation. |
| until_call_non_tail | 4, 5 | M(arena limit) / M(arena limit) | A(unit) / R(error term) | CONTINUE exposes a working call continuation. |
| exit | 4, 5 | R(error term) / R(error term) | A(unit) / R(error term) | Old pasted state bug; forced exit keeps writes here. |
| tail_loop | 6, 7 | R(error term) / R(error term) | A(unit) / R(error term) | Old non-terminal paragraph write-loss; direct function tail works. |
| call_then_tail_loop | 8, 9 | R(error term) / R(error term) | A(unit) / A(unit) | F3: forced bypasses caller equality test. |
| loop_reject_rest | 1, 2 | A(unit) / R(error term) | A(unit) / A(unit) | F3: forced bypasses caller rejection. |
| if_loop_reject_rest | 1, 2 | A(unit) / A(unit) | A(unit) / A(unit) | Both already bypass caller; reference matches default. |
| set88_fixed | 1, 2 | A(unit) / R(error term) | A(unit) / R(error term) | Expected value and rejection preserved. |
| linkage_read_fixed | 6, 7 | A(unit) / R(error term) | A(unit) / R(error term) | Parity holds, but not the specified parameter contract (F7). |
| linkage_write_move | 6, 7 | R(error term) / R(error term) | R(error term) / R(error term) | Punted, unchanged; both accept 9 (original input). |
| readonly | 1, 2 | A(unit) / R(error term) | A(unit) / R(error term) | Expected value and rejection preserved. |
| goback | 1, 2 | R(error term) / R(error term) | R(error term) / R(error term) | No writes; eager continuation conceals THalt difference. |
| goback_write | 1, 2 | R(error term) / R(error term) | A(integer 37) / R(error term) | F5; compare returned integer as well as status. |
| readonly_error_order | 2 | R(error term) | R(division by zero) | F4: same status, different error kind. |
| collision | 9 | A(unit) | R(type mismatch) | F6: function-name capture. |
| ret_collision | 18 | A(unit) | R(type mismatch) | F6: return-name capture. |
| large_linkage | compile only | exit 0, unconditional stderr punt | not needed | F7/F8: shipping budget, no debug variables. |
| large_nested_read | 14, reference/candidate | Reference: parses, A(unit) | Candidate: parse exit 2, depth >1024 | F10: shipping budget, no forced override. |

Initial syntax-invalid SET/STOP RUN attempts and arithmetic-on-raw-LINKAGE attempts remain for provenance and are not semantic evidence. SET was repaired and rerun as `set88_fixed`; valid LINKAGE comparisons were tested in `linkage_read_fixed`. STOP RUN has no parser production, so GOBACK supplies terminal-return runtime coverage.

**What I checked**

1. **Output identity:** 66/66 distinct old examples byte-identical at O1 against freshly compiled reference outputs, and 66/66 at O3 against supplied `o3perf/corpus-fix2` references. Includes all seven named examples, CU-044, and every pre-existing example with sites >=2 in the reproduced size diagnostic. The diagnostic reproduces 460 paragraph rows over 111 PERFORM-mentioning files; 29 examples have multi-site paragraphs, including CU-229, which has no old output. The old maximum is CU-044 VALIDATE-POOL-UPDATE, sites=3/pasted=5185; the shipping budget is 7000. Records: `sizes.json`, `batch/identity.json`, `batch/extended-identity.json`. CU-132's first default O1 attempt hit 180 seconds; its separate bounded retry is recorded, not counted as semantic mismatch.

2. **Cost manifest:** supplied `manifest_identity.py` reports `programs 66: identical 66, different 0, failed 0`; summed compile wall time 12.4 seconds. The command preserves manifest compiler/flags/source and redirects side artifacts into probes. `batch/manifest.log` contains the result. This is distinct from the example identity sample.

3. **Measured forced-mode coverage:** 682 paths attempted; 658 successful pairs; 33 artifacts change UPLC bytes.

| Group | Sources | Successful pairs | Changed bytes |
|---|---:|---:|---:|
| Non-Midnight examples | 247 | 247 | 29 |
| `test/contracts/*.cabol` | 356 | 354 | 3 |
| Recursive `test/**/*.cabol`, includes preceding row | 435 | 411 | 4 |

There are no `.cabol` files directly at the test root. The recursive census also visits sourcemap copies and out-of-lane Midnight/environment-negative fixtures. The 24 remaining unsuccessful pairs have identical nonzero compile statuses; they establish no runtime claim. `batch/forced-final.json` records every source/status/output and preserves CU-132's initial timeout. Four test paths change: three contract fixtures plus the sourcemap copy of perform_backward_test.

The pluc integration script names 686 contexts over 154 distinct UPLC programs. Only 6/154 programs (3.9%) change: curve_stableswap, hydra_channel, opyn_covered_call, perform_backward_test, vaa_consumer, and vaa_consumer_secp256k1. I evaluated all 40 contexts for those six newly compiled program pairs with fixed pluc: every verdict and returned payload matches. `integration/records.json`, `integration/sources.json`, and `integration/changed-evaluations.json` retain the census/results. A probe-local script copy records compiler/test arguments without invoking dune or modifying goldens. I do not claim a fresh 684/2 full-suite run. Most of the author's differential is inert for this change; the independent probes above supply discriminating coverage.

4. **CU-229:** both shipping-budget CLI compiles succeed and pass fixed-pluc parse-only checks.

| Optimization | Bytes | Wall seconds | Child CPU seconds | Parse | Context verdict |
|---|---:|---:|---:|---|---|
| O1 | 5,211,291 | 42.576 | 9.217 | exit 0 | reject, exit 6, error term |
| O3 | 3,446,545 | 71.242 | 19.399 | exit 0 | reject, exit 6, error term |

The contexts come from `scripts/cost/contexts.py:spending_context`: a default redeemer plus structurally shaped membership/nonmembership redeemers with empty proofs; all reject at both levels. Arguments/results are in `cu229-plain/`. There is no earlier CU-229 reference verdict and no established accepting forestry witness. These rejections do not prove the forestry translation or full function-path coverage. They demonstrate that this formerly non-finishing path now emits parseable artifacts on these invocations.

The final runs in the table were serialized after the other review jobs finished; both artifacts are byte-identical to the initial outputs. The reported wall times and O1 CPU figure were not reproduced, so no exact timing equivalence is claimed. Earlier overlapping runs took O1 104.422 wall/9.859 CPU seconds and O3 144.715 wall/19.391 CPU seconds; those wall measurements are inconclusive for a comparable speed claim. The built regression's separate O1 compile measured 8.4 CPU seconds. An additional O1 source-map compile succeeded (1,196,494 compact UPLC bytes, 97.17 wall/13.989 CPU seconds); an additional O3 source-map run hit the review's 180-second wall cap and is inconclusive. See `cu229-serial/results.json`, `cu229-plain/results.json`, `cu229/results.json`, and `regression/results.json`.

5. **CPS/source maps:** read `cps_validator.ml` and `src/backend/compile.ml:413`. Free variables and free continuations are checked unconditionally after CPS optimization, before codegen. Every successful probe compile passed that production seam; nested selected functions bind callees outside callers. The observed semantic/name-capture failures also pass it. Decoded maps for write, collision, and CU-229 O1 contain 963, 963, and 92,731 mapped segments, without source/generated coordinate bounds errors. The callee ADD retains its source line; F6/F9 describe name and call-location defects.

6. **stderr:** `common.py` removes all `CABOL_DEBUG_*` and `CABOL_PHASE_TIMINGS` variables for normal compiles. Size lines require the size flag; the shipping-budget LINKAGE fallback proves the unconditional punt leak. Reference CLI compiles also emit older CPS optimization/file-write messages. No claim of completely silent stderr is made.

7. **Tests discriminate:** the already-built `reg_D9_perform_calls.exe`, sequential runner, exits 0 with 4/4 tests passing. A probe wrapper copies temporary UPLC handed to pluc, then substitutes integer 0 for outgoing return values, retaining continuation applications/arities. Both copies pass the fixed parser. Both selected tests (forced-chain and parity) fail on their expected accepting context with evaluator exit 6; two unselected cases are skipped. This is a valid-artifact mutation showing write-return discrimination, not a rebuilt source mutant or setup failure. Logs: `regression/results.json`, `regression-mutation/results.json`, `regression-mutation/mutations.jsonl`, `regression-mutation/parse-results.json`. The tests compare rejection status/stdout, not error kinds, and omit the failures above. The nested chain observes LVL-A's WS-X result but never asserts the WS-Y/WS-Z writes of LVL-B/LVL-C.

8. **Attribution/limits:** reference compiler provenance is the supplied a50423328 (same CPS as 22d387f65). Thirteen default small-probe artifacts were also checked against that compiler to separate old failures from this change; all match with equal flags (`semantics/reference-results.json`). A first collision comparison used inconsistent pretty/compact flags; it was corrected and rerun. The author report was treated as a claim, not independent runtime evidence.

Reproduction commands, from this worktree (probe scripts use the already-built binaries):

```sh
PROBES=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/perform-calls-r1-probes
python3 -u "$PROBES/batch.py"
python3 "$PROBES/size_census.py"
python3 -u "$PROBES/extended_identity.py"
python3 "$PROBES/probes.py"
python3 "$PROBES/extra.py"
python3 "$PROBES/collision.py"
python3 "$PROBES/edge.py"
python3 "$PROBES/o3_probes.py"
python3 "$PROBES/cu229-plain.py"
python3 "$PROBES/cu229-serial.py"
python3 "$PROBES/regression.py"
python3 "$PROBES/mutate_regression.py"
python3 "$PROBES/integration_extract.py"
python3 "$PROBES/integration_check.py"
python3 "$PROBES/source_maps.py"
```

Compiler/evaluator subprocesses have review wall limits: normally 180 seconds per compile, 600 seconds for CU-132's retry, and usually 10 seconds per evaluator probe. The supplied manifest script is additionally wrapped in a 900-second review bound. The built regression is bounded externally by 180 seconds. Its probe wrappers delegate with exec/execv to the fixed absolute pluc path. No build, commit, implementation edit, or golden update was performed; setup failures were never treated as semantic rejection evidence.
