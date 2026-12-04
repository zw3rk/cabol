Reviewer: codex gpt-6-astra, lane 76 review r7 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The r6 witnesses are repaired, the 1,119-row earlier-probe replay reproduces the author's artifacts, and all 22 tracked-source differences are alpha-renamings with identical FLAT bytes. Nevertheless, the new representation analysis is unsound. Six independent defects affect joins, PERFORM effects, loop tails, loop backedges, alias reads, and compilation isolation.

The new branch/loop probes contain **45 BASE-success → HEAD-runtime-fault pairs and nine BASE-success → false CBL-85 pairs**, across default, O0, and budget-0 modes. A separate same-process harness proves that a successful compilation can corrupt the next compilation's wrapper choice. Passing the existing suites does not establish the requested compiler-correctness contract.

Reviewed branch `family/data-group-20261111`, HEAD `81c2dfe7353f3e63000baae8dfea8f41f1ff7e41`, round diff `ffae7536e..81c2dfe73`, against BASE `af229f6837bc112259f0257159cc48f8fce26b92`. BASE reused the supplied clean `T/datagroup/r3/base-wt` without modifying or rebuilding it. Both worktrees remain clean. No source fixes, commits, pushes, or stash operations were made.

Here `T` is the takeover directory specified in the request. Evidence paths below are relative to `T/datagroup/review-r7/`; code locations refer to HEAD. `def` is default optimization, `O0` is `-O 0`, and `b0` is `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Every UPLC evaluation used exactly `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. Subprocesses were bounded; builds used one job.

# BLOCKING findings

## B1. IF joins resurrect facts invalidated in both arms


Locations: `src/cps/transform_context.ml:637-648`, `src/cps/transform.ml:2133-2134`; SET invalidation `src/cps/transform.ml:5105`; CALL invalidation `:3143`.

The IF implementation restores the entry map and calls join. Join visits only keys occurring in either branch-end map. If a key was removed in BOTH arms, neither end map contains it, so its stale entry fact survives. This differs from an Unknown entry: explicit Unknown remains a key, whereas invalidation removes all entries.

Minimal no-LINKAGE reproducer (`if-both-set-invalidations.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
          88 FLAG VALUE 1.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           IF 1 = 1 SET FLAG TO TRUE ELSE SET FLAG TO TRUE END-IF.
           MOVE MV TO WT(1).
           IF WT(1) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

All three modes: BASE compile 0, pluc 0 `(program 1.1.0 (con integer 1))`; HEAD compile 0, pluc 6 `Type mismatch: in mkCons: element type does not match list element type`. The SET stores native integer 1; the stale pre-IF Data fact causes a raw store.

Independent CALL reproducer: `if-both-call-invalidations.cabol` writes I-DATA(42), runs `CALL "data-equals" USING MM MM RETURNING MV` in each arm, then stores MV into WT. Same BASE1/HEAD fault at all modes. The PIC9/group variant `if-both-call-false-group.cabol` returns BASE7 but HEAD refuses CBL-85 at 31:12 in all modes, even though either call returns native 1.

Evidence: `branches/if-both-set-invalidations.cabol`, `branches/if-both-call-invalidations.cabol`, `branches/if-both-call-false-group.cabol`, and `branches/results.json`. The failing consumer must receive Unknown after either invalidation; retaining Data violates both the wrapper rule and the new-refusal restriction.

## B2. PERFORM leaves stale caller facts, including shared capture

Locations: `src/cps/transform_perform.ml:4702-4723` (paragraph and THRU rest lower with unchanged context); `src/cps/transform.ml:9148-9153` (paragraph guard restores snapshot and only isolates paragraph lowering); consumers `src/cps/transform.ml:2491,2518,2682,2713`.

Minimal reproducer (`perform-data-to-int.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(42) TO MV.
           PERFORM REWRITE.
           MOVE MV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       REWRITE.
           MOVE 42 TO MV.
       END CONTRACT PROBE.
```

All three modes: BASE compile0/pluc0 integer1; HEAD compile0/pluc6 `Type mismatch: in mkCons: element type does not match list element type`. The performed paragraph overwrites MV with native 42, but lowering the caller's subsequent MOVE still sees the earlier Data fact. `perform-thru-data-to-int.cabol` and `nested-perform-data-to-int.cabol` reproduce independently.

`perform-two-calls-data-to-int.cabol` adds a second PERFORM REWRITE. In b0, BOTH compiler diagnostics explicitly report `PERFORM-CALL REWRITE params=[MV]` and `args=[var:MV]` twice. Thus the defect reaches an actual shared function/capture path, not just a request to use the budget setting. BASE returns1, HEAD faults in all modes; b0 BASE cost cpu7363056/mem32838.

`perform-false-group-refusal.cabol` changes MV to PIC9(2) and stores it into GD after the PERFORM. BASE returns7; HEAD new CBL85 at18:12 in all modes. `perform-native-witness.cabol` returns MV directly at that point: BASE and HEAD both return native integer42 in all modes, confirming the new refusal is not authorized reaching Data.

Evidence: `branches/probe.py`, `branches/results.json`, the named `.cabol`/`.uplc` artifacts, and `branches/run.log`. Paragraph isolation is not a transfer function for the executed call. The fact at the call site must reflect the callee effect, or fall back to Unknown.

## B3. Loop lowering erases facts established by its already-lowered rest chain

Minimal program (`tail-write-minimal.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE "abc".
       01 WT USAGE DATA OCCURS 1 TIMES.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE "abc" TO MV.
           IF 1 = 1
               PERFORM 1 TIMES
                   CONTINUE
               END-PERFORM
               MOVE 42 TO MV
           END-IF.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
```

All modes: BASE returns `(program 1.1.0 (con data (I 42)))`, HEAD exits 6 with `Type mismatch: Expected bytestring constant`.

The loop lowering recursively lowers the entire remaining branch (`MOVE 42 TO MV`) via `rest_stmts_fn`, e.g. TIMES `src/cps/transform_perform.ml:4314`. That updates the cell to Int. Then the lowering restores the pre-loop map for body compilation and on return restores it *again* minus only the loop-body write set. The caller receives Bytes for MV, although the emitted branch returns from the loop through a rest chain that writes native 42. IF snapshots that wrong state at `src/cps/transform.ml:2125`; its absent ELSE also has Bytes, so the join reports Bytes and the store chooses `PBData` (`transform.ml:2709`). This is an unsound non-Unknown fact, not conservative loss of precision.

All four loop forms have the defective outgoing restore:
- VARYING: `src/cps/transform_perform.ml:3560-3563` (rest lowering `:3438`).
- UNTIL: `:3787-3788` (rest lowering `:3694`).
- MAP: `:4083-4086` (rest lowering `:4015`).
- TIMES: `:4405-4408` (rest lowering `:4314`).

`tail-write-{times,varying,until,map}.cabol` each gives BASE integer 1 / HEAD `Expected bytestring constant` at def/O0/b0 (12 pairs). The MAP probe uses `Constr 0 [Map [(I 1, I 2)]]` datum; other probes use `Constr 0 []`.

`tail-write-times-data.cabol` instead initializes with `MOVE FUNCTION I-DATA(7) TO MV`: BASE integer 1 / HEAD `Type mismatch: in mkCons: element type does not match list element type`, all modes. Stale Data makes the store omit iData around native 42.

`tail-write-times-group.cabol` changes MV's declaration to PIC 9, initializes with `I-DATA(7)`, and after the IF uses `MOVE MV TO GD` where GD has GA=7. BASE returns integer 7; HEAD refuses CBL-85 at source 23:12, all modes. `tail-write-group-value-witness.cabol` independently replaces the group MOVE/return with `GOBACK RETURNING MV`: both return **native integer 42**, with byte-identical UPLC in all modes. Thus HEAD newly refuses a proven non-Data reaching value.

Evidence: `loops/results.jsonl`, `loops/matrix-out/`, and the named sources under `loops/`. The wrong state is exposed by the enclosing IF; this is not merely a harmless post-loop loss of precision.

## B4. VARYING keeps the FROM representation across a different backedge value

Minimal program (`counter-repaired-from-data.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 J PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING MV FROM FUNCTION I-DATA(1) BY 1
               UNTIL J > 1
               IF J = 1 MOVE MV TO WT(1) END-IF
               MOVE 42 TO MV
               ADD 1 TO J
           END-PERFORM.
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
```

All modes: BASE returns `(program 1.1.0 (con data (I 43)))`; HEAD exits 6 with `Type mismatch: in mkCons: element type does not match list element type`.

The counter installation at `src/cps/transform_perform.ml:3404-3405` records FROM's Data. When preparing the body, `:3447-3451` deliberately exempts the counter from invalidation, so the store uses Data for MV on every iteration. The comment `:3440-3443` asserts a Data FROM must fault on the first step, but the body can overwrite the counter to native 42 first. In the first iteration J=0 skips the store; body writes MV=42 and J=1, generated step produces native MV=43. In the second iteration J=1 the only executed store receives native 43. BASE iData works; HEAD raw store faults. The loop header must account for both entry and backedge, even when its counter is written before the backedge.

`counter-repaired-value-witness.cabol` replaces the conditional store with `GOBACK RETURNING MV`. BASE and HEAD both return **native integer 43**, with byte-identical UPLC at def/O0/b0. This directly witnesses the actual representation at the consumer, without relying only on source inspection.

Evidence: `loops/counter-repaired-from-data.cabol`, `loops/counter-repaired-value-witness.cabol`, `loops/results.jsonl`, and `loops/matrix-out/`. Entry Data and backedge Int disagree; the requested rule requires Unknown here.

## B5. REDEFINES reads use an unused alias initializer fact

Locations: `src/cps/transform_expr.ml:8140-8151`; initial record `src/cps/transform.ml:11614`; alias-base guard `:9143-9146`; actual alias binding in `Transform_perf.build_var_init_list` is not what the alias read extracts.

Minimal reproducer (`alias-whole-picx-native-int.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(2) VALUE 42.
       01 AV REDEFINES MV PIC X(2).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE AV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

All three modes: BASE returns1, HEAD faults `Type mismatch: Expected bytestring constant` (pluc6). Native42 is read through the whole alias, but lane76 consults the alias's unused PICX empty-bytes initializer before reaching the R_redefines branch. It selects bData for an integer.

`alias-partial-picx-native-int.cabol` uses MV PIC9(4) VALUE1234 and group alias AV with HI PICX(2), LO PICX(2), then MOVE LO TO WT. BASE returns1 (WT=34), HEAD same bytestring fault in all modes. The partial-window arithmetic always yields integer, but its classifier is also bypassed by the stale initializer fact.

Evidence: `branches/alias-whole-picx-native-int.cabol`, `branches/alias-partial-picx-native-int.cabol`, `branches/results.json`. Actual read resolution at `src/cps/transform_expr.ml:9957-9965` reads the base or numeric extraction. The new classifier must classify that value, not the unrelated alias default.

## B6. The cell leaks across separate compilations in one process

**Locations:** `src/cps/transform_context.ml:651,709` allocates one cell in the singleton `empty_context`; `src/cps/transform.ml:8636-8653` copies that record without allocating a fresh `lane76_value_repr`. The neighboring `string_digits_use = ref None` explicitly handles the same lifetime issue for its own cell. Initial facts are installed at `transform.ml:11614-11625`, and paragraph snapshot restoration retains them after successful lowering. The next program's SELECT read consults the stale spelling fact before resolution (`transform_expr.ml:8140-8146`). The compiler-state lock serializes calls but does not clear this cell.

Compile these two independent programs, in this order, through `Transform.transform_program_with_locations` and `Backend.Compile.compile_from_cps` in one process. Both compile successfully; no preceding error is required.

First program (`process/prime-success.cabol`):


```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. MINTING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC X(3) VALUE "abc".
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           GOBACK RETURNING 1.
       END CONTRACT PROBE.
```

Second program (`process/target-store.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. MINTING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
           SELECT MV ASSIGN TO SCRIPT-HASH
             "abababababababababababababababababababababcafe5011550100".
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
```

| At def/O0/b0 | BASE | HEAD |
|---|---|---|
| Second program alone in a fresh process | pluc exit 6, `Expected integer constant` | pluc exit 0, Data `B #abababababababababababababababababababababcafe5011550100` |
| Second program after successful first compilation | Same BASE exit 6 | pluc exit 6, `Expected bytestring constant` |

The SELECT value is raw Data, built by `PBData` in `transform.ml:9605`. Fresh HEAD correctly stores it raw. After the first program, the stale `MV = Bytes` fact selects a second `bData` around that Data value. This is an order-dependent compiler result, not a valid reaching write from the current program. This witness is **not** claimed as a BASE-working regression: BASE faults in both runs. It directly proves the separately requested compilation-isolation defect and a wrong representation claim.

Evidence: `process/process.ml` is a minimal public-pipeline harness, linked independently against BASE and HEAD installed libraries by `process/link.py`. `process/run-success.py` runs all 12 side/mode/order cases with 60-second compile bounds and 75-second outer evaluator bounds; `process/success-sequence-results.json` and `process/target-store.*.uplc` retain results. It passes `Some Opt.default`/`Some Opt.O0` to lowering and the corresponding backend level. This reproduces the lifetime relevant to tests and LSP/library use; it does not require a live LSP session.

# Nonblocking notes

## N1. Some joins are unnecessarily conservative and the “full” claim is too strong

EVALUATE TRUE/value and MATCHING fold arm-end states into the entry map even when an explicit OTHER makes the arms exhaustive (`transform_evaluate.ml:75-79,209-213`; `transform.ml:8134-8138`). This introduces an infeasible no-arm path. `branches/eval-agree-data.cabol` writes raw `I-DATA(42)` on every arm, but HEAD keeps BASE's integer wrapper and both fault. The equivalent `branches/if-agree-data.cabol` repairs BASE's fault and HEAD returns 1. This is a precision gap, not an additional BASE-success regression. It should not be described as an exact join of the executed arms. GOBACK branch exits are also conservatively included in the ordinary join; the native-path GOBACK control preserves BASE.

## N2. Twelve matrix differences are structural wrapper changes, not renumberings

The author describes 12 rows as “renumber-only.” Exact raw-deBruijn and FLAT comparison disproves that classification:

| Probe tags, each def/O0/b0 | Actual change | FLAT bytes def/b0 | FLAT bytes O0 |
|---|---|---:|---:|
| `review-r6-binding/subscript-map-shadow`, `r6-binding/subscript-map-shadow` | Removes `iData` around source | 383 → 381 | 1206 → 1201 |
| `r6-write-edges/inspect-target` | `iData` → `bData` | 361 → 361 | 1141 → 1141 |
| `r6-write-edges/occurs-picx-fn-numeric` | Removes `iData` around source | 310 → 308 | 1106 → 1102 |

Both sides still fault: the first two kinds with `Expected list constant`, the last with `Expected bytestring constant`. These are not successful repairs. They are **not** among the 22 tracked-source EVALUATE differences; the latter all pass the structural-equivalence requirement. Evidence: `alpha/extra-results.json`, `alpha/extra-*.diff`, replay values.

The other 12 byte-difference rows are the known `q3-bytes-fn-arg` / `q3-bytes-compare-int-twin` fault relocations in review-r2 and review-r3: BASE `Expected integer constant`, HEAD `unIData((B #616263)) failed`. They also remain failures, not successful runtime evidence.

## N3. Fee data uses textual UPLC size

`T/datagroup/r7/fee_r7.py` uses `.uplc` file size, not deployed FLAT byte size. Its absolute computed fees therefore are not script-size fee measurements. Its **zero-delta** result is still correct for the 535 comparable probe rows because both textual bytes and CPU/memory are identical. This is an evidence-label/unit issue, not a fee rise; actual-FLAT spot checks below also have zero delta.

# What I verified

## 1. Earlier r2–r6 probe sets, BASE versus HEAD, def/O0/b0

`replay/matrix_r7.py` reruns the author's unified manifest with output redirected entirely under this review directory. There are **373 manifest entries, 232 distinct source contents, and 1,119 comparison rows**. Content-hash coverage checks found no uncovered non-test-temporary `.cabol` probe from the earlier review-r2 through review-r6 trees. Duplicate source entries are explicitly retained in the row counts. Every compile and evaluation has a 180-second outer bound; pluc additionally uses `--timeout 60`.

All compile exits, UPLC SHA256s, evaluator exits and values reproduce the author's rows. The only literal value-string differences are output filenames in three existing O0 script-parameter parse errors; after artifact-path normalization, values and diagnostics agree. See `replay/source-coverage.json`, `replay/matrix_r7.jsonl`, `replay/matrix-out/`, and `replay/validation.json` (its three recorded raw-string mismatches are those path differences).

| Disjoint result class | Rows |
|---|---:|
| Byte-identical successful evaluations, same value/cost | 535 |
| Byte-identical evaluator faults, both exit 6 | 75 |
| Both compilers refuse, same diagnostics | 167 |
| New located CBL-85 refusal of reaching Data | 171 |
| BASE runtime fault → HEAD successful repair | 147 |
| Both evaluate unsuccessfully, structural wrapper/fault differences | 24 |
| BASE-working → changed value or new runtime fault in these old sets | **0** |
| Lost BASE compiler refusal | **0** |

The 167 preserved refusals include **60 CBL-85 rows**. Every BASE CBL-85 refusal in the old probes stays. The 171 new refusals are the raw FUNCTION/Data-constructor results, script parameters, live SELECT/UTXO/MAP Data bindings, and pure raw MATCHING fields listed below. PIC-unwrapped MATCHING controls remain accepted. These established probes support the new refusals; B1–B5 show why that cannot be generalized to all reaching paths.

The original r6 native DATA initialization/MOVE/CALL/accumulator witnesses now preserve BASE values and bytes (18 rows). The rebound-Data counter group witness again preserves BASE's refusal, while its direct return witness still returns raw Data with identical bytes. Array-native-PIC read repairs remain supported by raw Data element reads, not by declaration-based assumptions.

Every differing old probe is listed by class below. Each listed name differs at all three modes. Set labels identify duplicates; counts above include them.


### New CBL-85 refusals

r1: `fn-bdata-pasted`, `fn-constr-pasted`, `fn-head-pasted`, `fn-idata-pasted`, `fn-shared`, `map-pasted`, `map-shared`, `match-pasted`, `match-shared`, `scriptparam-pasted`, `sel-pasted`, `sel-shared`, `sel-utxo-pasted`

review-r2: `q2-sel`, `q2-sel-shared`, `q2-utxo`, `q2-map`, `q2-match`, `q2-fn-list`, `q2-fn-tail`, `q2-current-utxo`, `x-leniency-match`, `q2-current-utxo-shared-r2`, `q2-utxo-shared-r2`, `q2-map-shared-r2`, `q2-match-shared-r2`, `a-scriptparam-pasted`, `a-fn-bdata-pasted`, `a-fn-idata-pasted`, `a-fn-constr-pasted`, `a-fn-head-pasted`

review-r3: `q2-sel`, `q2-sel-shared`, `q2-utxo`, `q2-map`, `q2-match`, `q2-fn-list`, `q2-fn-tail`, `q2-current-utxo`, `x-leniency-match`, `q2-current-utxo-shared-r2`, `q2-utxo-shared-r2`, `q2-map-shared-r2`, `q2-match-shared-r2`, `a-scriptparam-pasted`, `a-fn-bdata-pasted`, `a-fn-idata-pasted`, `a-fn-constr-pasted`, `a-fn-head-pasted`, `extra-nested-match`

review-r6-arm: `function-i-data`, `function-b-data`, `function-list-data`, `function-head-list`, `function-tail-list`, `function-linkage-head-list-group`, `function-linkage-tail-list-group`

### Successful repairs

r1: `w-bytes-pasted`, `w-bytes-shared`, `w-data-pasted`, `w-picx-pasted`

review-r2: `q1-call-rewrite-elem`, `q3-bytes-dataequals`, `q3-bytes-dataequals-direct`, `q3-bytes-compare`, `q3-bytes-compare-neg`, `q3-bytes-to-picx`, `q3-picx-compare`, `q3-data-to-pic9`, `q3-bytes-shared`, `q3-bytes-shared-readafter`, `q3-loop-dyn`, `q3-mixed`, `q3-fnbytes`

review-r3: `q1-call-rewrite-elem`, `q3-bytes-dataequals`, `q3-bytes-dataequals-direct`, `q3-bytes-compare`, `q3-bytes-compare-neg`, `q3-bytes-to-picx`, `q3-picx-compare`, `q3-data-to-pic9`, `q3-bytes-shared`, `q3-bytes-shared-readafter`, `q3-loop-dyn`, `q3-mixed`, `q3-fnbytes`

review-r5-bytes: `bytes-literal`, `bytes-function`, `bytes-copy`, `corr-bytes`

review-r6-new: `array-bytes-qualified`, `array-bytes`, `array-int-qualified`, `array-int`

review-r6-bytes: `bytes-literal`, `bytes-function`, `bytes-copy`, `corr-bytes`

r6-bytes: `bytes-literal`, `bytes-function`, `bytes-copy`, `corr-bytes`

r6-write-edges: `string-target`, `occurs-element-bytes`, `occurs-picx-numeric-init`

### Both-fault structural differences

review-r2: `q3-bytes-fn-arg`, `q3-bytes-compare-int-twin`

review-r3: `q3-bytes-fn-arg`, `q3-bytes-compare-int-twin`

review-r6-binding: `subscript-map-shadow`

r6-binding: `subscript-map-shadow`

r6-write-edges: `inspect-target`, `occurs-picx-fn-numeric`


## 2. Soundness and coverage of lowering order, joins, writes and consumers

The mutable-cell design requires execution-order transfer effects at every boundary. It is not sound merely because ordinary statements lower left to right. PERFORM bodies are transformed before their call sites and later substituted; loop rest chains lower before bodies. B2 and B3 demonstrate execution/analysis-order mismatches. B1 demonstrates an incorrect join even where arm isolation itself is correct; B4 demonstrates a missed backedge input; B5 demonstrates recording the wrong storage value.

| Area | Evidence and conclusion |
|---|---|
| Straight-line MOVE / initialization | Native DATA declarations now follow their actual init terms; r6 witnesses pass. The scalar bind records the chosen unwrap result or source representation. |
| IF | Both branch-order native controls preserve BASE. Both-arm deletion is unsound (B1). A branch ending in GOBACK preserves the native surviving-path control; no general path-termination proof claimed. |
| EVALUATE TRUE / value | Native-arm and OTHER-order controls preserve BASE; lowering-order change is alpha-only for the 22 affected corpus rows. Exhaustive same-kind joins lose precision (N1). |
| MATCHING | Actual Constr probes cover WHEN and OTHER native paths; raw binder installation matches PIC unwrap versus raw field reads. Old raw-Data group probes now refuse as intended. Exhaustive join has N1's precision gap. |
| SEARCH | Hit, AT END, sibling-condition native controls all preserve BASE in three modes. Read the stepped-index installs, per-arm snapshots, and final join (`transform.ml:5257-5269,5324-5329,5414-5419`). |
| TIMES / UNTIL / VARYING / MAP | Read all affected setup/body/rest code. All four erase already-lowered tail effects (B3). VARYING also mishandles a repaired Data FROM backedge (B4). Native writes/read-after-loop controls in the earlier matrix remain correct. |
| Paragraphs, THRU, nested PERFORM | Snapshot guard isolates paragraph lowering but fails to transfer call effects (B2). Budget-0 diagnostics prove the regression occurs through actual shared calls and captured `MV`. |
| CALL RETURNING | Direct invalidation preserves the earlier native CALL witness. Both-arm invalidations can resurrect Data (B1). A subsequent proven literal rewrite correctly overrides Unknown. |
| REDEFINES | Splice writes record the base, but whole and partial reads can bypass alias resolution through unused initializer facts (B5). |
| CORRESPONDING | Qualified qdst is recorded from the qsrc actually used by TLet (`transform.ml:8434`); existing `corr-bytes` matrix witnesses are repaired. No claim of exhaustive alias/CORRESPONDING combinations. |
| Group-byte MOVE | Records every emitted destination binding according to parsed numeric/byte slice (`transform.ml:8300`); source audit, without a separate new adversarial group-byte probe. |
| STRING | Target bytes and pointer integer records accompany their emitted bindings (`transform.ml:4551-4557`). Old `string-target` repair re-executed. |
| UNSTRING | Targets are invalidated because transfer may be skipped; pointer/tally records reviewed at `transform.ml:4622-4632`. Old rejection/compatibility probes replayed; no claim that rejected fixtures prove runtime UNSTRING behavior. |
| INSPECT | Count result recorded Int (`transform_validate.ml:1588`); replacement target invalidated (`:2034`). Existing `inspect-target` remains a fault, explicitly counted, not a runtime-success witness. |
| SET | Index records its built term; 88 writes invalidate the parent. The minimal two-arm native 88 case exposes B1. |
| Separate compilations | Fresh-cell allocation is missing, and successful sequential compilations reproduce B6. |

`branches/results.json` contains 75 new BASE/HEAD pairs; `loops/results.jsonl` contains 30. Together: **45 runtime regressions, nine false refusals, three repairs, and 48 preserved full values/costs** (including three intentionally both-fault EVALUATE controls). There were no setup failures or timeouts in these retained final probe runs. Value-return twins independently establish native 42/43 at the disputed consumers. The process-isolation harness is separate from those counts.

This is a compiler review with concrete counterexamples, not an exhaustive proof. Source-only coverage is identified above; neither passing control probes nor global write invalidation justifies claiming that all possible joins/captures are sound.

## 3. EVALUATE renumbering, FLAT bytes, costs and maps

The sweep's **22 DIFF rows are 11 distinct sources at def and b0**, not 22 distinct source files. Independently recompiled all 44 BASE/HEAD artifacts. For every pair, the exact pluc `--echo --raw-debruijn` output and `--echo --output-format flat` bytes are identical. This checks binder references and structure, not only removal of numeric suffixes. The author's stored artifacts alpha-match the fresh compiles.

| Source, each def+b0 | Actual FLAT bytes, BASE = HEAD |
|---|---:|
| `examples/complex/escrow_arbitration.cabol` | 601 |
| `examples/complex/hash_preimage.cabol` | 522 |
| `examples/complex/token_voting.cabol` | 804 |
| `examples/complex/treasury.cabol` | 710 |
| `examples/family/contracts/FC06-htlc-hashlock/cabol/ref.cabol` | 520 |
| `examples/nft-minting-example.cabol` | 444 |
| `examples/plutarch/multi_validator.cabol` | 472 |
| `examples/pluts/nft_minting.cabol` | 432 |
| `examples/plutustx/auction.cabol` | 580 |
| `examples/scalus/htlc_contract.cabol` | 520 |
| `lode/critical-review/language-idiomaticity-review-2026-09-12/contracts/cabol_demo2.cabol` | 560 |

Ran **52 authentic accept/reject inputs × two modes = 104 BASE/HEAD evaluation pairs** across all 11 programs. Results, exits and CPU/memory are identical: 24 successful and 28 rejecting inputs per mode. Published-example inputs come from the existing integration fixture builders; FC06 uses the same HTLC schema; demo-vault covers CLAIM and ESCALATE with sufficient/insufficient authorization. Examples of equal successful CPU/memory: treasury APPROVE `71181994/221303`, token voting TALLY `16387453/60409`, hash-preimage CLAIM `11096930/40069`, escrow ARBITRATE `15536353/55879`.

The round diff actually repins **nine example UPLC/map pairs** (four complex examples plus five others), plus **four golden UPLC files**. All 13 old-versus-new UPLC files are exact alpha/FLAT matches. Independently decoded all nine source-map v3 VLQ maps: **10,827 mapping segments** retain the same source indices/lines/columns and generated token boundaries. Generated column shifts correspond only to renamed token lengths. Published HEAD pairs match fresh map-enabled compilation after output-filename normalization. **No structural change or span inconsistency found.**

Evidence: `alpha/check.py`, `alpha/results.json`, `alpha/maps.py`, `alpha/pin-map-results.json`, decoded map files, `alpha/costs.py`, `alpha/contexts.json`, `alpha/cost-results.json`, and `alpha/RESULT.md`. The full 799-source sweep was inspected as supplied; this review freshly compiled all of its differing rows, not all 799 sources again.

## 4. Requested ratifications

1. **Yes: the eight pure MATCHING-into-group suite conversions follow the decision.** The tested no-PIC arm variables hold raw Data fields; the new located CBL-85 refusals replace the old silent group no-op. The corresponding pasted/shared/nested probes were rerun. PIC-unwrapped native controls are distinct and remain accepted.
2. **Yes: the two CALL-rewrite-element conversions follow the decision.** The later literal MOVE is the reaching write, proves native bytes, and requires `bData`. Fresh `q1-call-rewrite-elem` matrix rows go from BASE's integer-wrapper fault to HEAD integer 1 at def/O0/b0. A CALL without that later proof remains Unknown. This ratification does not excuse B1's erroneous join of two invalidations.
3. **Yes: keeping a BASE CBL-85 refusal for a DATA-declared item holding a proven native value follows the current explicit “every BASE CBL-85 refusal stays” instruction.** It is the conservative declaration-rule exception retained at `transform.ml:2518`. The earlier r7 design-order wording was narrower, but the current review request explicitly resolves that preservation rule. No new public-contract choice is needed for this verdict. Fresh compilation of the supplied `conservative-data-declared-native-int.cabol` refuses identically on both sides (`ratification3.json`).

The changed 234-cell CBL-85 suite passed in this review, including the converted cells and lane-72 M2/N3 coverage.

## 5. Fees

Recomputed `fee_r7.json` from fresh replay artifacts and evaluator output: **535 comparable rows, 535 equal, zero rises, zero decreases**. `fee-replay.json` retains the calculation. Subject to N3's textual-size caveat, this exactly confirms the supplied result.

Actual-FLAT spot checks also have equal bytes, CPU, memory and the requested `44*bytes + 0.0577*mem + 0.0000721*cpu` expression:

| Probe / mode | FLAT bytes | CPU | Memory | Expression, BASE = HEAD |
|---|---:|---:|---:|---:|
| `r1/call-pasted`, def | 281 | 8,513,817 | 32,206 | 14,836.1324057 |
| `review-r6-new/ws-data-init`, O0 | 999 | 29,449,162 | 116,967 | 52,828.2804802 |
| `review-r6-arm/counter-written-data-return`, b0 | 254 | 6,464,007 | 29,282 | 13,331.6263047 |

See `fee-flat-spotchecks.json`. For the tracked-source sweep, the 22 textual differences also have identical actual FLAT and sampled costs (section 3); unchanged UPLC artifacts imply unchanged encoded scripts. The supplied matrix fee file itself is a probe-corpus check, not a fresh runtime fee evaluation of all 799 tracked sources. None of these equal-fee results makes a new faulty program acceptable.

## 6. Commands, focused checks and limits

- Required build: `DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`, run with a 600-second subprocess timeout: **exit 0**. `build.log` retained.
- Earlier probe replay: `python3 T/datagroup/review-r7/replay/matrix_r7.py`: **1,119 rows**, no missing source or compile/evaluation timeout. Exact CLI commands, artifacts and diagnostics are in the driver/output directory.
- New adversarial probes: `python3 T/datagroup/review-r7/branches/probe.py` and `python3 T/datagroup/review-r7/loops/probe.py`: **105 pairs** with the results above. Compiles bounded at 90/180 seconds respectively.
- Process harness link: `direnv exec . python3 T/datagroup/review-r7/process/link.py`, each OCaml link bounded at 120 seconds; execution via `process/run-success.py`. Both sides use their own installed libraries; no BASE rebuild.
- Direct focused executables via `focused/focused.py`, sequential OUnit, review-local TMPDIR and exact pluc PATH, each executable bounded at 300 seconds: `reg_CBL85_move_data_to_group` **234**, `reg_WOB_occurs_index` **25**, `reg_CBL58_perform_occurs_capture` **47**, `reg_CBL67_mixed_comparison` **14**, `reg_CBL67_binder_select_data` **85**, `reg_CBL67_bool_utxo_compare` **25**, `cps/test_located_cps` **45**: **all 475 tests pass**. Logs retained under `focused/`.
- Alpha/FLAT/source-map and authentic cost checks: commands and outputs retained in the `alpha/` scripts and JSON files; per-subprocess timeouts applied.

No full `dune test` was run. No acceptance is inferred from a setup failure, stale artifact, source-text match, or a probe that faults on both versions. HEAD's existing tests pass, but the six blocking roots above prevent acceptance of lane 76 r7.

