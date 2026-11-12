Reviewer: codex gpt-6-astra, lane 80 review r2 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

The original r1 B1 write/read probes are repaired, including the regressions introduced on main by lane 76. However, the same binding-identity requirement still fails at the SELECT exception: **a differently cased SELECT can replace a correct native-value fact with Data for a binding the read does not use**. Fresh probes demonstrate BASE-success → HEAD runtime faults at both scalar lifts and the DATA-table store, and a new CBL-85 refusal on a native integer. This is one blocking cause, independent of the accepted B2/B3 rulings.

Reviewed branch `family/repr-uses-20261112`, HEAD `62cf315bc8470b14f2b99712bd76bd13569e993b`; round-2 diff `6932e31c7..62cf315bc`, with lane context against BASE `4768927c5` and pre-lane-76 `af229f683`. Read r1 REVIEW, its probes, the r2 controller order, author report and relevant evidence. No compiler, tests, documentation, tracked files, commits, pushes or stash operations were changed. Both reference builds were reused without rebuilding/modifying them. No Lake/Lean ran.

`T` means `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`. Review-local paths below are relative to `T/repruses/review-r2/`. The primary reviewer ran the fresh programs and binding audit; a delegated read-only audit independently checked matrix/artifact hashes, FLAT conversions, smoke provenance and DEBT text.

## BLOCKING R2-B1 — SELECT's fact can describe a different binding

Minimal program, retained as `select-mixed.cabol`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
           SELECT n ASSIGN TO SCRIPT-HASH "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           GOBACK RETURNING FUNCTION LIST-DATA(N).
       END CONTRACT PROBE.
```

At **default, `-O 0`, and `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`**, both `af229f683` and `4768927c5` compile and evaluate successfully to:

```text
(program 1.1.0 (con data (List [I 7])))
```

HEAD compiles, then required-pluc exits **6**:

```text
Type mismatch: in mkCons: element type does not match list element type
```

Reversing the case (`SELECT N`, declaration/read `n`) has the same regression in all three modes (`select-reverse.cabol`). A same-case SELECT control succeeds on all three revisions and returns the selected hash as Data inside the list (`select-same.cabol`).

The other consumers reproduce independently. `select-consumer-<route>-{forward,reverse}.cabol` retain the full variants; K is a numeric temporary, ARR a PIC-less DATA table, and GRP contains `A PIC 9 VALUE 1`.

| Read/consumer | Both baselines, all modes | HEAD, all modes |
|---|---|---|
| Direct `GOBACK RETURNING N` | native integer 7 | native integer 7 |
| `FUNCTION LIST-DATA(N)` | Data `List [I 7]` | exit6, mkCons element-type mismatch |
| `CALL "data-equals" USING N N RETURNING K` | integer 1 | exit6, `Expected data constant` |
| `MOVE N TO ARR(1)`; return element | Data `I 7` | exit6, mkCons element-type mismatch |
| `MOVE N TO GRP`; return A | integer 1 | compile exit1, **CBL-85** |

The direct witness proves the group refusal is on a native integer. The source declares `PIC 9`, **not USAGE DATA**, so this is not the retained declaration-based exception.

### Cause and locations

- `src/cps/transform_expr.ml:1080–1086`: `select_binding` uses case-insensitive `same_ident` and returns the read's spelling. Thus `N` is classified `R_select` merely because SELECT binds `n`.
- `src/cps/transform.ml:11185–11193`: the SELECT wrapper installs the authored name through `bind_script_hash name hash`; it creates `n`, not `N`.
- `src/cps/transform_expr.ml:10033–10038`: the actual read is `mk_var (lookup_var ctx id)`. In this public lowering context it reads **N**, the native VALUE binding.
- The corrected cell lookup at `src/cps/transform_expr.ml:8163–8164` finds the correct `N → Int` fact. But **`:8204–8205` discards it** in favor of the case-insensitive SELECT binder fact. The Unknown-cell SELECT arm at `:8171` uses the same unsafe identity assumption.
- Consequently `lane76_read_lift` returns Raw. FUNCTION lifting at `:10638–10640` and operand lifting at `:12451–12453` omit iData. The shared MOVE classification also drives the false refusal at `src/cps/transform.ml:2519` and raw DATA-table store at `:2683`.

O0 UPLC makes this concrete: `select-mixed.O0.head.uplc:3–4` has distinct `N_1` and `n_7514` binders; at `:363` the list item receives raw `N_1`. The BASE list item receives the integer constructor. This is not a speculative interpretation of COBOL case rules.

The SELECT special case predates the round-2 two-line fix within lane 80; round 2 leaves it unsound. My r1 SELECT conclusion was too broad: its same-spelling controls did not cover this collision. The required invariant must apply to SELECT's bypass as well as to the representation-cell key. It is not enough to classify a declaration case-insensitively when the actual emitted read still resolves by exact spelling.

### Loop and paragraph witnesses

`select-scoped-<route>-{times,para}-{forward,reverse}` repeat the four consumers inside a one-iteration loop or a twice-performed paragraph.

- TIMES: all four consumers reproduce the regression at default/O0/b0, in both case directions.
- Pasted paragraphs: default/O0 reproduce the runtime faults and false CBL-85.
- Shared b0: FUNCTION/CALL/table variants succeed. Saved compiler diagnostics contain two `PERFORM-CALL P` sites with explicit parameter/argument lists, so this is a confirmed shared route. Parameter override/invalidation avoids the SELECT fact here; this success does not cure the pasted/direct failures.
- The group paragraph refuses CBL-85 during lowering in all modes, before a shared execution can establish correctness.

`verified-results.jsonl` records commands, diagnostics, values, costs and UPLC hashes. `verified-summary.json` records **72 BASE-success regressions** across these related variants/modes: 54 runtime faults and 18 CBL-85 refusals, all this single SELECT cause. Both baselines succeed on each. These include duplicated minimal/expanded controls, not 72 independent bugs.

Reproduction using the retained review harness (all three compilers and all three modes):

```sh
cd "$T/repruses/review-r2"
python3 -B -c 'from verify import *; run_source("repro-select", (R / "select-mixed.cabol").read_text())'
```

The harness uses the r1 `spend()` Spending context, required pluc only, a 90-second bound per compile/evaluation, and pluc's own 60-second timeout. The failure depends on the native read, not on any special datum.

## Original B1 fix and binding-site audit

**Q1: yes, on the specified original rows.** Freshly reran all 17 author B1 sources across all three revisions and modes (153 side rows in `b1-results.jsonl`), and separately recompiled all seven retained r1 `blocker-*.cabol` sources as `original-blocker-*`.

| Original shape | af229f683 | 4768927c5 | HEAD |
|---|---|---|---|
| Mixed/reverse write then group MOVE | integer1 | false CBL-85 | integer1 |
| Mixed/reverse write then DATA-table store | Data I7 | mkCons type fault | Data I7 |
| Same-case Data write then group MOVE | legacy integer1/no-op | intended CBL-85 | same intended CBL-85 |
| Same-case Data write then table store | integer-type fault | Data I42 | Data I42 |
| Mixed LIST-DATA/CALL/direct/B-DATA source | successful baseline values | same | same |
| Same-case Data write then LIST-DATA/CALL | type fault | type fault | intended correct List[I42]/integer1 |

For **all 12 mixed/reverse group/table mode rows**, HEAD exactly equals af229f683 in UPLC SHA256, complete evaluation/value/cost output and FLAT length. The author correctly identified main's lane-76 regression, and the shared-cell fix restores those rows. The original B1 failures do not remain.

**Q2: the ordinary exact-key sites check out, but the complete invariant fails at SELECT above.** Relevant inspected sites:

| Site | Binding/fact correspondence checked |
|---|---|
| Scalar MOVE `transform.ml:2270–2271` | records id and emits `TLet(id, ...)` using the same exact spelling |
| VALUE/preamble `transform.ml:11704–11716` | records the actual ws_vars/index/script-parameter names; qualified initializer names remain distinct |
| COMPUTE/SET/arithmetic/string/INSPECT | installs or invalidates alongside the actual destination binding; no new case-normalized record key |
| VARYING/accumulators `transform_perform.ml:3579–3585,3610`; other loops | counter and accumulator parameters use their emitted names; entry/exit invalidations preserve authored mutation names |
| Paragraph guards/parameters `transform.ml:9222,9475`; PERFORM effects `transform_perform.ml:4703–4714` | exact-name writes invalidate scalar and composite element keys; shared parameters do not retain a call-site-specific representation |
| MATCHING `transform.ml:8133–8139` and MAP `transform_perform.ml:4190–4197` | recorded names match the arm/iteration binders; scopes snapshot/restore/join |
| Array elements `transform.ml:2755–2769`; read `transform_expr.ml:10545–10560` | exact array spelling plus literal index; dynamic writes invalidate that array's keys; Int/Bytes only select a typed unwrap |
| Qualified WS `transform_expr.ml:8227`; CORRESPONDING `transform.ml:8497–8499` | declaration-derived storage keys match the qualified read/copy bindings |

`lookup_var` does have a case-insensitive association search (HEAD `transform_context.ml:802–809`, BASE `:732–739`). However, `ctx.vars` remains empty in the production lowering: initialized empty, with no population site. Its public-route fallback is the original spelling. The record/read lookup change therefore does not canonicalize ordinary authored names. I found no public successful aliasing path through a populated `ctx.vars`; arbitrary synthetic contexts would not establish a production regression. Local loop/shared overrides inspected here are identity bindings. The SELECT failure instead occurs **after the correct exact-key lookup**.

Fresh non-SELECT coverage includes both mixed-case directions through TIMES, VARYING, UNTIL, pasted paragraphs and confirmed shared b0 calls for all four scalar consumers; qualified mixed-case reads; MATCHING and MAP binders; and typed element reads. No additional successful-baseline regression appeared there. MAP's mixed-case table-store case also restores a pre-lane-76 success that main had broken.

Typed bytes-element probes return integer3 on HEAD after mixed-case scalar writes, in straight-line, loop and performed-body forms. Not every b0 paragraph is eligible for sharing; I did not count absent `PERFORM-CALL` diagnostics as shared evidence. `element-call-boundary-{forward,reverse}` explicitly confirm shared b0 array mutation and subsequent FUNCTION-argument unwrap: BASE and HEAD both return integer8. An `arr(1)` read with only `ARR` bound is a pre-existing free-CPS-variable compile failure on all three revisions, not evidence for a runtime alias or for correctness.

## FLAT, matrix and accepted B2/B3 rulings

**Q3: confirmed for every BASE-success row of the supplied whole matrix.** Independently audited all 7,050 pairs and verified all 12,812 compiled artifact hashes: no missing artifacts or mismatches. All 5,659 BASE-success pairs have identical UPLC bytes and identical full evaluator/cost output, which establishes zero FLAT increase.

| Class | Pairs | FLAT result |
|---|---:|---|
| BASE-success | 5,659 | all equal; zero increases |
| BASE-fault → HEAD-success | 41 | 18 equal; 23 increases of 1–9 bytes |
| Remaining refusal/failure pairs | 1,350 | 14 increases are type-fault → intended error-term rejection repairs; no successful-BASE increase |

A fresh required-pluc serialization of all 66 differing artifact pairs found 37 increases (23 successful repairs plus 14 intended-rejection repairs), 27 equals, and two overbudget O0 pairs that fail pluc parsing on both sides. Those two are inconclusive serializations, not successful executions. The three g2-ba fault-site changes have equal FLAT. `fee_r2.json` correctly reports S/R; its script skips F serialization, so the 14 F increases were separately checked. No B2 blocker is reopened.

The stored sweep remains SAME1305/BOTH-FAIL283/DIFF10: exactly the five disclosed sources at default/b0. The tracked-source repairs and CU-051's moved fault remain accepted under the controller ruling. This review did not rerun all 799 sources. The matrix does not contain the new SELECT counterexample, so its valid zero-regression/zero-growth subset cannot establish the missing behavior.

## Blaster smoke and selector source

**Q4: confirmed from logs; no new HEAD theorem failure demonstrated.** Prepared and Obligations build on both sides. Theorems fails identically:

| Strict fixture | Exact matching BASE/HEAD failure |
|---|---|
| list-data-function | Theorems.lean:152:8 and :157:8, `too many variable names provided` |
| constr-data-function | Theorems.lean:152:8 and :157:8, same diagnostic |
| list-accessor-function | Theorems.lean:155:8, same diagnostic |

Evidence: `T/repruses/r2/blaster-smoke-base.log:191–192`, `blaster-smoke-head.log:492–493`; constr per-fixture base `:191–192` / head `:193–194`; accessor base `:191` / head `:193`. The failing lines are the reported `rename_i` tactics. Theorem-source hashes match per fixture. Provenance UPLC hashes match the corresponding BASE/HEAD sweep artifacts, confirming that different actual compiler subjects were used. Generator provenance names HEAD on both sides, but the relevant Blaster generator code is unchanged from BASE. These logs establish pre-existing failure, not a fresh proof of either revision.

For `test/contracts/blaster_selected_reference_input_function_filter_theorem_test.cabol`, WITH filters at `:20–26` constrain datum fields0/1/2. PRICE is field3 (`:47`); procedure `:49–51` unconditionally ACCEPTs after selection. The PRICE/start comparison appears only in the theorem at `:58`. Thus start0/PRICE100000 acceptance is consistent with the CABOL source, whose missing comparison BASE's earlier fault concealed. It is not a demonstrated lowering error. This selector fixture is distinct from the mixed-case SELECT compiler bug above. No theorem text was changed or proof qualification claimed.

CU-051 remains disclosed: its triple construction fault moves to the later PROOF-SIG unIData/bytes fault; the source's unconditional REJECT remains. No B3 blocker is reopened.

## Documentation and nonblocking notes

**Q5: four substantive corrections are accurate; the fifth is bounded but still imprecise.**

1. `lode/DEBT.md:3247–3275` now limits the DATA-element FUNCTION debt to unproven/dynamic/linkage/join cases and describes the repaired literal-index Bytes case accurately.
2. `:3334–3343` retains the historical declaration-based CBL-85 exception.
3. `:3358–3361` correctly calls q1-call-rewrite proven Bytes, not Unknown.
4. `:3295–3312` distinguishes no common reaching proof from no write, and distinguishes a dynamic destination index from the scalar source's representation.
5. `:2977–2986` now explicitly bounds CORPBACK claims, but still describes the listed miss rows as conservative fallback faults. Most actually change a type fault into the intended explicit rejection; `move-chain-performed-miss/b0` alone retains the identical `Expected data constant` among those named performed-miss modes. The blanket parenthesis “the miss texts differ” is false for that b0 row. g2-ba is a disclosed fault-site change, not proof of an unchanged fallback. This is a nonblocking precision correction, not another compiler defect.

Minor evidence reproducibility note: supplied `matrix_r2.py` still writes `matrix_r1.jsonl`, while `fee_r2.py` reads `matrix_r2.jsonl`. The retained artifacts/hashes check out, but literal regeneration needs the output rename or equivalent documented step.

## Commands, evidence and limits

- `DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`, 600-second subprocess timeout: **exit0**, `build.log`.
- Fresh author B1 replay: 17 sources × 3 modes × 3 revisions, **153 side rows**; `b1-results.jsonl`. All requested baseline restores verified exactly.
- `verify.py` probes: **105 sources / 315 three-revision mode groups / 945 side rows**, with complete compiled-artifact hash rechecks. BASE→HEAD totals: 141 both-success, 81 HEAD-success repairs, 72 SELECT regressions, 21 both-refuse. The 21 refusals include six superseded numeric-to-PIC-X setup variants and the free-variable mixed-array control; they are not runtime evidence. Corrected bytes variants are retained separately. Earlier exploratory `focused-results.jsonl` contains parser/setup controls and is excluded from these totals.
- Every fresh compiler invocation uses a 90-second subprocess bound. Evaluation uses only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc --timeout 60`, with a 90-second subprocess bound. Stored commands/results and source files are review-local. No fresh timeout occurred.
- `_build/default/test/reg_ws_databind_flows.exe -runner sequential -no-cache-filename -output-file <review>/ws.ounit.log`, 180-second bound, review-local TMPDIR, HEAD CLI, required-pluc PATH and existing pinned `859baa83d` reference: **42/42 pass**, `ws.log`. These six added B1 regressions pass but do not cover the SELECT mismatch.
- No full suite, fresh whole matrix, fresh whole sweep, golden/map/register rerun, or Lake/Lean invocation was performed. The author's other check outcomes remain supplied evidence.
- Final Git status on HEAD and both reused reference worktrees: clean.

The required change is to make SELECT's representation decision describe the exact binding actually read, preserving both ordinary case-collision repairs and same-case SELECT behavior. No fix was made in this review.

Verdict: **REVISE**.
