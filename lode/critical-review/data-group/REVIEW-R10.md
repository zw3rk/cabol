Reviewer: codex gpt-6-astra, lane 76 review r10 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

The 60 r9 failing pairs are repaired, and the focused 423-cell suite passes. However, the new assertion that nested loops are closed against the outer exit continuation is false. A nested ordinary MOVE now produces a BASE-success → HEAD runtime fault and false CBL-85 at def/O0/b0. Nested handler bindings also escape, including through VARYING and genuinely shared performed paragraphs. The automatic gate still accepts a changed recorded fault location and an altered evaluator return code.

Reviewed branch `family/data-group-20261111`, HEAD `3c5e4fb849acaab3b8fe6829890806e4dd09a355`, round diff `1844d6c88..3c5e4fb84`, against BASE `af229f683`. Reused `T/datagroup/r3/base-wt` without modifying or rebuilding it. Here `T` is the takeover directory specified in the request; evidence paths below are relative to `T/datagroup/review-r10/` unless stated otherwise.

No source fixes, commits, pushes, or stash operations were made. All new scratch and this verdict are under the requested review directory. HEAD and BASE worktrees remain clean. Parallel read-only audits covered loop lowering, the gate, and stored sweep/fee/test evidence; their evidence is included below, not treated as a different requested reviewer identity.

# BLOCKING findings

## B1. The no-descent loop-exit collector retains stale Data facts for values that escape nested loops

### Minimal ordinary-write witness

`blocker/table.cabol`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               PERFORM 1 TIMES MOVE 42 TO MV END-PERFORM
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
```

| Consumer | BASE at def/O0/b0 | HEAD at def/O0/b0 |
|---|---|---|
| Table, as above | compile 0, pluc 0, `(program 1.1.0 (con data (I 42)))` | compile 0, pluc 6, `Type mismatch: in mkCons: element type does not match list element type` |
| Direct twin: `GOBACK RETURNING MV` | native integer 42 | native integer 42 |
| Group twin: `MOVE MV TO GD. GOBACK RETURNING GA.` | compile 0, pluc 0, native integer 7 | compile 1, located CBL-85 at **19:12** |

The direct twin establishes that the value reaching the MOVE is native integer 42, not Data. The group refusal is therefore false under the user's reaching-value decision. The table result is a real runtime regression, not a changed refusal policy. BASE table CPU/memory: def/b0 `7993767/36009`; O0 `31659603/128673`.

Locations in `src/cps/transform_perform.ml`:

- `:3451–3455` claims nested loops contribute nothing and their internal bindings never scope over the outer exit.
- `:3467` passes `include_nested_loop_bodies:false`; the nested TIMES/UNTIL/VARYING arms consequently drop their body writes.
- `:3469–3471` does not union the historical threading set T into the returned representation set.
- `:3863–3867` restores UNTIL's entry facts and invalidates only this reduced set. Unlike VARYING, it does not additionally invalidate the accumulators. MV retains the entry Data fact while the runtime continuation sees native 42.
- The stale fact selects raw DATA-table storage at `src/cps/transform.ml:2683`, or CBL-85 at `:2519`.

Nested ordinary TEST BEFORE and TEST AFTER variants fail identically. Evidence: `blocker/results.jsonl` and `loop-agent/ordinary-after-{times,before,after}-*.cabol`, with full commands/results in `loop-agent/results.jsonl`.

### Unioning T alone does not repair the underlying assumption

With the same declarations plus native counters J and K, replace the outer/inner loops with:

```cobol
           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL 1 = 1
               PERFORM WITH TEST AFTER UNTIL 1 = 1
                   ADD 1 TO K
                       NOT ON SIZE ERROR MOVE 42 TO MV
                   END-ADD
               END-PERFORM
           END-PERFORM.
```

`loop-agent/nested-vary-after-after-{direct,table,group}.cabol` has the same result in all three modes: direct native 42 on both compilers, BASE table Data I42 → HEAD mkCons fault, and BASE group integer7 → HEAD false CBL-85. The outer VARYING already unions accumulators at `transform_perform.ml:3593–3599`; the handler binding is absent from T, so adding T alone cannot fix this witness. An outer TEST AFTER UNTIL with an inner TEST AFTER UNTIL reproduces it too.

The lowering explicitly permits these bindings to escape. `loop_push_needed` includes `tlet_bound` names at `:922–923`. `extend_body_with_recurse` calls `append_after_loop_exits` at `:2110–2122`; `append_tracked` enters loop exits at `:1169–1173`, and `splice_kernel` traverses the post-test completion under its TLets at `:1063–1131`. Thus a nested fix term is not a scope barrier for a continuation that this machinery pushes into its exits.

The same failure survives performed-paragraph boundaries. In `loop-agent/para-after-table/b0`, both compiler diagnostics contain two `PERFORM-CALL P` entries: this is an actual shared path. BASE returns Data I42; HEAD faults. Its direct twin returns native42 on both, and its group twin BASE returns7 while HEAD refuses. One-call b0 and default/O0 pasted table variants also regress from BASE success to HEAD fault; their BASE result is empty bytes because of an existing result-binding quirk, so those are not presented as native42 direct witnesses.

Required outcome: determine representation effects from the bindings that can reach each actual exit, including continuation splicing through nested loops. Preserve historical threading and the demonstrated MAP/explicit-exit controls. No fix was made.

## B2. The safety gate still accepts changed fault evidence

The r9 bypasses are repaired: all five r9 mutations now exit 1. However, `T/datagroup/r10/analyze_r10.py` still normalizes away or bypasses safety evidence:

- `:53` keeps only the first diagnostic line.
- `:54`, `re.sub(r'/private\S*', 'TMP', s)`, removes the path **and its `:line:column:` suffix**. This contradicts the position-preservation claim at `:99–101`.
- `:116` accepts unrestricted prefix equality, including an arbitrarily shortened fault message.
- `:660` accepts a `FAULT_PARITY` pin by message alone, ignoring the evaluator return code.

The concrete moved-site mutation uses an actual recorded pluc diagnostic, not a fabricated diagnostic format. For `adv-top/matching-no-other-9/O0`, the source's relevant statements are:

```cobol
           EVALUATE MATCHING MM
             WHEN CONSTR 9 (MB) MOVE 42 TO MV
           END-EVALUATE.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
```

MM is the datum field, supplied as `Constr 0 [Constr 0 [I 42]]`. The complete original program is `T/datagroup/review-r8/adversarial/matching-no-other-9.cabol`. The recorded BASE and HEAD both compile successfully and exit pluc 6 with their artifact path followed by `:399:69: Evaluation error`; their artifact hashes are equal. In a review-local matrix copy, changing **only HEAD's** `:399:69:` to `:999:1:` still produces exit 0 and `TOTAL-FAIL=0`. This is a gate mutation, not a claim that the current compiler moved this fault.

| Review-local analyzer input | Exit | Result |
|---|---:|---|
| Original r10, 6,315 rows | 0 | `TOTAL-FAIL=0` |
| Restore known r8 SEARCH table fault | 1 | `BASE-OK-HEAD-FAULT` |
| Restore known r8 SEARCH false CBL-85 | 1 | `UNAUTH-REFUSAL` |
| Append unbaselined fault | 1 | `NO-BASELINE` |
| Append missing-source row | 1 | `NOTE-ROW` |
| Known good baselined row changed to fault | 1 | `BASE-OK-HEAD-FAULT` |
| Authorized refusal's direct twin changed Data I7 → native7 | 1 | `BAD-AUTH-TWIN-NOT-DATA`, also `BASE-DRIFT` |
| Wrong `REPAIR_EXPECT` value | 1 | three mode failures |
| `FAULT_PARITY` offending bytes changed `#6162` → `#00` | 1 | `CHANGED-FAULT` |
| Actual located fault moved `399:69` → `999:1` | **0** | **`TOTAL-FAIL=0`** |
| `FAULT_PARITY` HEAD evaluator code 6 → 124, same pinned message | **0** | **`TOTAL-FAIL=0`** |
| HEAD fault shortened to `Type mismatch: Expected integer` | **0** | **`TOTAL-FAIL=0`** |

The last two are deliberately corrupted evidence cells. They show the gate does not fail closed on loss/change of the claimed fault evidence. None of the ten current FAULT_PARITY messages contains a position; they detect changed bytes/builtins but do not independently establish a same-site property. A separate synthetic second-line experiment exists in the evidence and is not used as proof of actual pluc formatting.

Reproduce with `python3 gate/run_mutations.py` from the review directory. Each case retains its copied analyzer/matrix, `run.log`, and analysis output; see `gate/results.json` and especially `gate/located-fault-moved-site/`. Author inputs were not modified.

# Deviation check and REDEFINES

The narrow-set deviation is not uniformly wrong. It matches the tested scope of ordinary TEST BEFORE/TIMES/MAP exits. The unsupported part is the blanket no-descent proof and UNTIL's loss of nested T writes.

| Path | Lowering/evidence conclusion |
|---|---|
| TEST BEFORE UNTIL/VARYING | Normal exit is outside the current body bindings. Handler direct controls retain entry Data I7. No stale-reaching-fact counterexample found in these controls. |
| TIMES | Counter-test exit precedes body scope; `:4512–4515` invalidates mutated/accumulator names. Direct handler controls retain Data I7. |
| MAP | Empty-list exit is outside per-iteration key/value TLets; `:4188–4191` invalidates key/value, mutated names and accumulators. R9 nested MAP controls replay with Data I7. TEST AFTER MAP is unsupported. |
| Explicit EXIT PERFORM | Exit join is outside the fix (`:3330`). It carries T/current parameters, not omitted handler bindings. Direct controls retain Data I7. |
| EXIT PERFORM CYCLE | Cycle join is inside parameter lambdas but outside body bindings (`:3377`). BEFORE and AFTER controls retain Data I7 for unthreaded handler writes. AFTER table controls preserve BASE's fault under Unknown. |
| GOBACK in body | Fresh direct/table controls return42 on both compilers; no continuation read executes after the halt. HEAD can diagnose the unreachable trailing Data-to-group statement in BEFORE/TIMES variants. This is not evidence that a native value reaches that dead MOVE. |
| Nested loops | Handler AFTER-inside-BEFORE and BEFORE/TIMES-inside-AFTER controls retain Data I7. AFTER-inside-AFTER exposes native42. Ordinary nested writes expose native42 in all three inner loop forms under AFTER UNTIL: B1. |
| Loops in paragraphs | One-site b0 is pasted; two-site b0 is confirmed shared by compiler diagnostics. Both paths expose B1 as described above. |
| MAP EXIT/CYCLE controls | EXIT direct retains Data I7; group refusal is authorized; table is the existing BASE-fault → HEAD Data I7 repair. MAP CYCLE direct/table is refused as unsupported on both; group HEAD can report CBL-85 first. These are not successful CYCLE execution proofs. |

Fresh loop evidence comprises **354 pairs**: `loop-agent/results.jsonl` (318) and `loop-agent/extra/results.jsonl` (36), plus the nine reduced pairs in `blocker/results.jsonl`. This table is a bounded lowering audit and discriminating probe set, not a universal proof of all loop compositions.

REDEFINES mapping itself is corrected: `transform_perform.ml:3097–3106` adds the base from `ctx.redefines` for each collected alias; `:4677` enables that mapping for PERFORM effects, and `:3466` enables it in the TEST AFTER exit collector. It agrees with the actual splice binding in `transform_expr.ml:12223`. Before/TIMES/MAP retain the historical T behavior; the nested no-descent limitation in B1 remains applicable to the general collection claim.

Fresh alias probes cover MOVE, ADD, SUBTRACT and single-target COMPUTE, whole and partial aliases, native and Data entry on the **base**, BEFORE/AFTER/TIMES, and two-call paragraphs, with direct/table/group reads through the base at def/O0/b0. All **576 pairs** are retained in `aliases/results.jsonl`: 288 success/success with equal values and byte-identical UPLC; 240 shared runtime faults; 48 BASE-fault → HEAD CBL-85. No additional BASE-success regression was found. The Data-entry numeric splices frequently fault on BASE already and cannot prove successful representation transitions. Two-call b0 diagnostics confirm shared calls. The author's alias generator changes MV while consuming B9, so its idata/native setup distinction alone does not test a conflicting entry fact on B9.

# Verification and nonblocking notes

## R9 replay

Reran **all 153 programs / 459 BASE–HEAD pairs** in r9 `minimal/` and `new/`, at def, `-O 0`, and `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Scripts are review-local copies with only the output directory relocated. Every BASE outcome matches the recorded r9 BASE result.

| Outcome | Pairs |
|---|---:|
| Equal successful value, byte-identical UPLC | 345 |
| BASE success → retained Data-to-group refusal, supported by direct controls | 45 |
| BASE runtime fault → successful Data-table repair | 45 |
| Shared evaluator memory-limit failure | 18 |
| Shared compiler refusal | 6 |

All **30 old table faults and 30 old false CBL-85 pairs** now succeed with BASE's value. Direct twins remain included. The 45 retained refusals have Data-reaching controls; they are not counted as false refusals. The 18 shared memory-limit failures are unsuccessful controls, not correctness evidence. See `replay-summary.json`, `minimal/results.jsonl`, and `new/results.jsonl`.

## Authorization, sweep, fees, generator, suite

- Inspected all **57 api authorizations** against their named source programs; independently matched source hashes to all three-mode matrix rows. These are explicit source-specific hand expectations for lane-31 Data surfaces, not a coarse CBL-85 class. No false api authorization was found. Evidence: `gate/api-audit.json`.
- Two authorization explanations are inaccurate without invalidating their Data conclusion: `analyze_r10.py:398,408` describes SP-PARAM (declared USAGE DATA in SPENDING SCRIPT-PARAMETERS) as minting CURRENT-POLICY-ID; `:419–420` describes a SELECT UTXO-REFERENCE binding as a datum field.
- Independently reconverted **all 22 stored sweep DIFF pairs**, with successful bounded pluc conversions. Both raw-deBruijn output and actual FLAT byte arrays are equal. This verifies the recorded differences, not a fresh 799-source compilation sweep. Evidence: `evidence/sweep.json`.
- Recomputed fees for **all 4,685 eligible matrix pairs** using actual FLAT bytes, checked artifact SHA256 against matrix rows, and performed 1,572 unique bounded conversions. With recorded CPU/memory costs and the author's formula `44*FLAT + 0.0577*mem + 0.0000721*cpu`, every delta is exactly zero. Costs were not independently reevaluated for this whole stored matrix. Evidence: `evidence/fees.json`, reproducible through `evidence/check.py`.
- Generator expectations at `T/datagroup/r10/gen/gen_ta.py:81–102` are literal; O0 alias behavior is separately pinned at `:136–146`. All stored **360 generator rows** match their BASE expectations and equal HEAD output: 312 success pairs and 48 fault pairs. Expectations are not derived from HEAD. This was inspection of stored matrix/source evidence, not a fresh full generator replay.
- The suite diff adds 6,139 lines and deletes none. All prior 270 cells/helpers remain. All 153 added source strings byte-match r9 minimal/new sources. Exact acceptance/refusal/fault assertions remain; no existing assertion was weakened. Fresh execution: **423 tests, OK**, 16.62 seconds, `suite/run.log`.
- Fifteen new table-cell comments incorrectly claim `HEAD == BASE`, for example `test/reg_CBL85_move_data_to_group.ml:11017` and `:12158`. BASE faults with `Expected integer constant`; HEAD returns Data I7 as an intended earlier repair. The header at `:10546` similarly overstates parity. Assertions are correct; provenance comments should be corrected.

## Commands and limits

The build ran with `DUNE_CACHE=disabled direnv exec . dune build -j 1 @install` inside `subprocess.run(..., timeout=600)` and exited 0 (`build.log`). No full `dune test` was run. The focused executable was `_build/default/test/reg_CBL85_move_data_to_group.exe -runner sequential -output-file <review-r10>/suite/ounit.log`, bounded at 600 seconds, with OUnit/temp output directed into review scratch.

Fresh compiler/evaluator harnesses: `python3 minimal.py`, `python3 new.py`, `python3 aliases.py`, `python3 blocker.py`, and `python3 loop-agent/run.py` / the extra harness. Each compiler/evaluator subprocess is bounded at 90 seconds; evaluator invocations use `--timeout 60`. Only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` was used for evaluation and serialization. Detailed source, command, diagnostic, value/cost and hash records are retained beside each probe family.

The review freshly evaluated **1,398 mode pairs** (459 replay + 576 alias + 354 loop + 9 reduced witnesses) and ran the focused 423-cell suite. It did not rerun the author's complete 6,315-row matrix, full tracked-source sweep, or unrelated suites. The fresh counterexamples and failed gate mutations are sufficient to block acceptance despite the passing focused suite and stored sweep/fee evidence.

Verdict: **REVISE**.
