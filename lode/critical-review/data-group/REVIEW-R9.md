Reviewer: codex gpt-6-astra, lane 76 review r9 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

The r8 SEARCH blocker is repaired. However, the assertion that non-threaded handler/arm/auxiliary bindings cannot reach a loop's continuation is false for `WITH TEST AFTER`. A minimal BASE-working program now faults, and its group-store twin receives a false CBL-85, at default, O0, and budget 0. The required automatic evidence gate also still accepts known runtime regressions and false refusals.

Reviewed branch `family/data-group-20261111`, HEAD `0d8b580ed715d447c92455d89b9c055f770795bf`, round diff `c81a78afa..0d8b580ed`, against BASE `af229f683`. Reused `T/datagroup/r3/base-wt` without modifying or rebuilding it. The runtime blocker is a remaining lane-76 regression against BASE; it need not have been introduced by the two r9 commits to invalidate the r9 audit's explicit safety claim.

Here `T` is the takeover directory in the request. Evidence paths below are relative to `T/datagroup/review-r9/` unless explicitly prefixed otherwise. `def` is default optimization; `O0` is `-O 0`; `b0` is `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Every evaluation and FLAT conversion used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

No source fixes, commits, pushes, or stash operations were made. All review scratch is under the requested review directory. HEAD and BASE worktrees remain clean.

# BLOCKING findings

## B1. TEST AFTER exits expose body bindings omitted from the representation effect

Locations:

- `src/cps/transform_perform.ml:2681`: handler/arm/auxiliary collection defaults to false; the ADD handler is conditional on that flag at `:2747`, and the MATCHING arm binder collection is conditional at `:2909`.
- `src/cps/transform_perform.ml:3715`: UNTIL collects `mutated` with those default flags. `:3764–3774` restores entry facts, invalidates only that incomplete set, and lowers the rest.
- `src/cps/transform_perform.ml:3822,3829`: without an explicit EXIT join, `until_exit` is the rest term itself, and TEST AFTER places it after the body, inside the body's bindings.
- VARYING has the analogous pre-rest invalidation at `:3502–3518` and post-body exit at `:3595`.
- The stale Data fact selects raw DATA-table storage at `src/cps/transform.ml:2683` or raises CBL-85 at `:2519`.

Minimal program, `minimal/minimal-table.cabol`:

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
       01 J PIC 9 VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1
               ADD 1 TO J NOT ON SIZE ERROR MOVE 42 TO MV END-ADD
           END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
```

| Mode | BASE | HEAD |
|---|---|---|
| def | compile 0, pluc 0, `(program 1.1.0 (con data (I 42)))` | compile 0, pluc 6, `Type mismatch: in mkCons: element type does not match list element type` |
| O0 | same successful value | same runtime fault |
| b0 | same successful value | same runtime fault |

BASE table costs: def/b0 CPU `6970680`, memory `30873`; O0 CPU `30184925`, memory `120969`.

The group twin, `minimal/minimal-group.cabol`, replaces the two consumer statements with:

```cobol
           MOVE MV TO GD.
           GOBACK RETURNING GA.
```

In all three modes BASE compiles and returns `(program 1.1.0 (con integer 7))`; HEAD exits 1 with located CBL-85 at **20:12**:

```text
[CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.
```

The direct twin, `minimal/minimal-direct.cabol`, instead ends with `GOBACK RETURNING MV`. Both compilers return **native integer 42**, with byte-identical UPLC in each mode. This establishes the actual reaching representation independently of the group no-op and table fault. The refusal is false under the user's decision; this is not a Data-to-group case.

The distinction the audit missed is **not threaded across recursive iterations** versus **not visible at a post-body exit**. A TEST BEFORE loop recurses before evaluating its normal exit, so an unthreaded binding may indeed be lost. A TEST AFTER loop can execute the rest immediately under the final body's TLets. Restoring the entry fact for such a name is unsound even though the accumulator ABI remains unchanged.

Additional witnesses in `new/results.jsonl` and `minimal/results.jsonl`:

- ADD, SUBTRACT, and COMPUTE NOT ON SIZE ERROR writes under TEST AFTER UNTIL all reproduce the native-42 table fault and false refusal.
- COMPUTE under TEST AFTER VARYING reproduces both failures too.
- MATCHING uses `EVALUATE MATCHING MM WHEN CONSTR 0 (MV) CONTINUE WHEN OTHER CONTINUE END-EVALUATE`, with PIC-numeric `MV` initially holding Data I7 and datum `Constr 0 [Constr 0 [I 42]]`. Its arm unwraps native 42. Both UNTIL and VARYING post-test exits reproduce the same failures; direct twins return native 42.
- STRING POINTER and UNSTRING POINTER/TALLYING writes **do** escape the post-test loop. Native-entry direct twins return 2, 3, and 2, respectively, rather than entry 1. To discriminate representation safety as well as value persistence, `minimal/handler-strptr-*`, `handler-unsptr-*`, and `handler-unstal-*` seed Data I7, initialize native 1 in a NOT ON handler, then execute the auxiliary statement. BASE succeeds; HEAD has the table fault/false refusal. The direct twins prove native 2/3/2. Thus “a Data entry always faults in the auxiliary first” is not a general defense: an earlier body binding can supply its valid native input.

Across these two new probe sets there are **30 BASE-success → HEAD-runtime-fault pairs and 30 proven false-CBL-85 pairs**. This includes reduced duplicates, not 60 independent roots. All have direct-value witnesses and reproduce at def/O0/b0.

Negative controls matter: TEST BEFORE/TIMES/explicit EXIT handler controls and the nested MAP controls can still return the original Data I7; their group refusals are authorized. ADD/SUBTRACT VARYING probes that modify the same counter used by the exit condition reach the evaluator's memory limit on both versions; they are unsuccessful exploratory controls, not correctness evidence. The successful COMPUTE and MATCHING VARYING witnesses avoid that issue.

Required correction: representation effects must account for bindings that reach the actual exit continuation, independently of the historical loop accumulator set. Simply adding every name to loop threading would change BASE semantics and is not justified by this finding. No fix was made.

Reproduce: `python3 T/datagroup/review-r9/minimal.py` and `python3 T/datagroup/review-r9/new.py`. Each compiler/evaluator subprocess is bounded at 90 seconds, with pluc's own 60-second timeout. Result files retain source, commands, complete diagnostics, values, costs, and artifact hashes.

## B2. The automatic gate still accepts the already-known r8 fault and false refusal

`T/datagroup/r9/analyze_r9.py` now exits nonzero when its failure lists are nonempty, but its classification can bypass those lists before checking the required properties:

- `:159–160`: rows with a `note`, including `MISSING-SOURCE`, are skipped.
- `:164–167`: a row without an r8 baseline is only listed as `NO-BASELINE`, even if BASE succeeds and HEAD faults.
- `:189–191`: unchanged r8 outcomes are accepted before the BASE-success safety check at `:197`. The old r8 baseline contains the very fault and false refusal this round must repair.
- `:199–200`: prior refusals are accepted by coarse refusal class. `outcome` at `:47–48` collapses all CBL-85 diagnostics to `CBL85`; this is not a semantic authorization for every old refusal.

I ran isolated copies of the analyzer, changing only their input rows and relocating outputs into `gate/`. Original author files were not modified.

| Analyzer input | Exit | Report |
|---|---:|---|
| Original 5,955 rows | 0 | `TOTAL-FAIL=0` |
| Restore r8's HEAD result for `adv-minimal/search-index-table-1/def` | **0** | **`TOTAL-FAIL=0`** |
| Restore r8's HEAD result for `adv-minimal/search-index-group-1/def` | **0** | **`TOTAL-FAIL=0`** |
| Append an unbaselined row with BASE success and HEAD evaluation fault | **0** | **`TOTAL-FAIL=0`** |
| Append a `MISSING-SOURCE` row | **0** | **`TOTAL-FAIL=0`** |
| Change a previously good, baselined r1 HEAD row to an evaluation fault | 1 | `TOTAL-FAIL=1` |

The first two mutations use the actual r8 reviewer result cells, not invented compiler outputs. Their minimal COBOL programs are in `T/datagroup/review-r8/adversarial/minimal/`, reproduced in REVIEW-R8.md: PERFORM a paragraph containing SEARCH ALL after setting IX to Data I7, then consume IX in a DATA table or group. BASE returns Data I1/integer7, while the restored r8 HEAD cells record the mkCons fault/false CBL-85. R9 currently repairs those programs, but the claimed gate would accept their recurrence.

Evidence: `gate/results.json`, and each case directory's `analyze_r9.py`, `matrix_r9.jsonl`, `analysis.json`, and `run.log`. Running the copied analyzer directly reproduces the displayed exit. The positive control shows the harness can observe a nonzero exit.

This does not establish a hidden runtime regression in the author's present 5,955 rows. It establishes that the specifically required automatic rejection of **any** BASE-success → HEAD fault or false CBL-85 is not implemented. Known-bad historical outcomes must not be grandfathered as “same”; authorized refusals need an explicit semantic expectation, and missing/unbaselined evidence cannot silently pass.

# Collector audit against lowering

R means the ctx-bearing, widened representation feed used at `transform_perform.ml:4560` and `transform.ml:9153`. T means the historical loop threading set. The two feeds have different purposes; preserving T does not prove R/loop-exit soundness.

| Statement arm | Lowering's user-storage bindings | R collector audit |
|---|---|---|
| ADD / SUBTRACT | ordinary destination, or array base; NOT ON handler writes; REDEFINES writes the alias's base | Ordinary/array destinations and NOT ON recursion covered. ON handler is dropped. **REDEFINES base exception below.** |
| COMPUTE | destination and extras; without extras, REDEFINES may splice into base; NOT ON handler writes | Dest/extras and NOT ON recursion covered. **REDEFINES base exception below.** |
| MOVE | scalar destination, array base, group-copy leaf bindings; REDEFINES may write base | Ordinary/array/group-copy cases covered, with group name an allowed over-approximation. Qualified destinations outside supported paths refuse. **REDEFINES base exception below.** |
| MOVE CORRESPONDING | matched destination leaf storage bindings | Uses `corr_match_pairs` / `corr_storage_binding`, consistent with lowering. |
| SET index | raw index identifier | Covered. |
| SET condition | resolved parent storage name, or raw id for fallback | `set_condition_write_name` follows the same parent/qualification rule as lowering. Covered for the reviewed forms. |
| STRING | target, optional pointer | Covered with `include_string_aux:true`. |
| UNSTRING | targets, optional pointer and tally | Covered with `include_string_aux:true`. |
| INSPECT TALLYING | tally target | Covered; inspected source is not written. |
| INSPECT REPLACING | target | Covered. |
| SEARCH BASIC / ALL | position bindings selected by `search_stepped_indices`; WHEN / AT END body writes | **R9 fix is correct:** ctx-bearing R calls that exact helper, with BASIC's varying argument or ALL's None; recurses into bodies. |
| CALL RETURNING | returning variable | Covered; representation remains Unknown. |
| IF / EVALUATE | arm writes | Recursive union covers them. |
| EVALUATE MATCHING | non-wildcard arm binds and arm writes | Covered with `include_arm_binders:true`; including `_` is conservative. The T/default omission is unsafe for post-test exits, B1. |
| PERFORM VARYING | counter plus body writes | Declared counter covered; undeclared counters retain the established local scope. |
| PERFORM UNTIL / TIMES | body writes | Recursive coverage in R; T/default omissions do not justify entry facts, B1. |
| PERFORM TEST AFTER | wrapped UNTIL/VARYING counter/body | R recurses. Unsupported MAP/TIMES/etc. wrapper forms refuse before meaningful lowering. The runtime placement of the exit, not the wrapper recursion, causes B1. |
| PERFORM VARYING MAP | iteration key/value binders, body writes | Covered with `include_map_binders:true`. Nested MAP probes did not establish an escaping binder regression. |
| PERFORM paragraph / THRU | expanded paragraph/body writes | ctx-bearing recursion and declaration-order range expansion cover the reviewed ordinary/transitive writes, with a cycle guard. |
| GOBACK / ACCEPT / DISPLAY / EXIT / CYCLE / CONTINUE / VALIDATE / ASSERT / REJECT | no user-storage write | Empty collection appropriate. |
| MOVE WITH DISCLOSURE | rejected for this target | Empty collection appropriate. |

**The table's universal “at least every lowering binding” claim is also too strong for REDEFINES.** The collector's plain destination arms (`transform_perform.ml:2733`, `:2755`, `:2769`, `:2809`) collect the written alias spelling, whereas MOVE/ADD/SUBTRACT/single-target COMPUTE can call `redefines_splice_write` and bind the base (`transform.ml:2261`, `:2810`, `:2917`, `:3067`; helper `transform_expr.ml:12223`). The paragraph-entry guard separately drops all REDEFINES bases at `transform.ml:9161`, but `lane76_invalidate_perform_writes` does not add that blanket set. This is a static under-approximation of the claimed binding set. Existing native alias probes retain BASE behavior; conflicting raw-Data numeric splice probes fault on BASE first. I did not establish an additional successful-BASE runtime counterexample for this exception, so it is not asserted as a second compiler blocker.

The “UNCHANGED BY DESIGN” rows require narrower conclusions:

- **`transitive_writes` without ctx (`transform_perform.ml:5015`)** feeds the historical shared-function result/threading model, not the R invalidation directly. SEARCH has a separate ctx-aware `transitive_search_indices` path at `:5071` and the loop `collect_search_stepped_indices` union at `:3730` (and other loop forms). Keeping the historical result set is not itself a new r9 regression. It also does not establish the loop-exit claim.
- **`program_bound_names` without ctx (`transform.ml:11466`)** is the undeclared-comparison exemption, not a reaching-representation feed. It already widens handler/arm/map/search spelling collection, retains the historical auxiliary exclusion, and declared INDEXED BY names are separately collected at `:11488`. Widening an exemption cannot substitute for a representation effect.
- **`direct_linkage_writes_of` (`transform_perform.ml:5809`)** remains a shared-function selection guard using the historical set. It is not the new R feed. No independent r9 regression was established there.
- **T and loop pre-rest invalidation:** the same incomplete T set is used to retain entry facts. This is the consequential error. Fresh TEST AFTER handler/arm/auxiliary probes refute the report's “never escape the fix” statement. Native auxiliary probes alone refute its value-persistence assertion even where no representation change occurs.
- **MAP:** fresh nested TIMES, post-test UNTIL, and post-test VARYING controls return the original Data I7, so I do not generalize the handler/arm/auxiliary finding to every MAP binder. Their table repair and group refusal are consistent with that actual Data value.
- **SEARCH inside loops and nested performed paragraphs:** fresh direct and single-nested-call cases return native index 1 and table Data I1 with BASE parity. Two nested calls also pass def/O0; the b0 nested-shared shape is refused by both compilers and is not successful shared-path evidence.

# Generator and analyzer evidence

The new SEARCH/AUX expected values in `T/datagroup/r9/analyze_r9.py:249–286` and `gen/gen.py` / `gen/gen_ext.py` are literal, source-family-based rules. They do not read HEAD outputs to derive expectations. Fresh replay of **all 132 new programs × three modes = 396 pairs**, rather than only a sample, reproduces the author's outcomes and costs: 270 equal successes, 117 shared runtime faults, and nine BASE-fault → authorized CBL-85 auxiliary cases. These are not 396 successful semantic proofs.

Three coverage/description defects remain:

1. **All 32 SEARCH `grp` programs target the wrong identifier.** `gen/gen.py:421` and `gen/gen_ext.py:58` define `TAIL_S_GRP` with `MOVE {v} TO G`, while the headers declare `GD`. For example, `s-mv-idata-all-para-grp.cabol:20` writes undeclared scalar `G`; `GA` remains 7 independently of group-store correctness. This invalidates the claimed group-consumer coverage, not the independence of its literal expected value. In review-local copies I changed only this target to `GD` and added direct-MV twins: **64 programs / 192 pairs**, 144 equal successes and 48 shared BASIC/Data-input faults. The corrected cases expose no additional compiler regression. Evidence: `corrected-search.py`, `corrected-search/results.jsonl`.
2. **One PERFORM at b0 is still pasted.** The generator's para and THRU forms have one site each; `transform_perform.ml:6051` requires at least two sites. Fresh diagnostic compilation of `s-mv-idata-all-para-direct` reports `para=P sites=1`, with no shared call. Evidence: `gen-shared/head-size.log`. Existing r8 two-call tests do exercise shared behavior, but the report's claim that the new performed family automatically covers it at b0 is false.
3. **The IX-copy metadata/comment is not a runtime proof of Data.** The generator calls the IX-to-MV group/table copy Data (`val=D`), but the fresh direct-MV twins return native integer 1 for successful ALL/int cases. The analyzer hardcodes the resulting consumer value and does not validate that intermediate representation. Do not use that metadata as evidence of a Data-to-group rule.

The analyzer defects in B2 are separate from these generator limitations. Literal expectations can be independent of HEAD while testing the wrong destination or missing a control-flow shape.

# Verification performed

## R8 replay and B1 repair

Freshly replayed all **214 r8 adversarial/nesting/binder programs / 642 mode pairs**, including minimal and more, supplementary numeric INSPECT, direct CORRESPONDING bytes, and handler-value twins. `replay.py` covers 609 old pairs plus the 396 new-generator pairs; `replay-extra.py` covers the remaining 33 old pairs. The author's 21-set matrix omits those three supplementary r8 directories; this review reran them directly.

| R8 replay BASE → HEAD | Pairs |
|---|---:|
| success → same successful value | 335 |
| compile refusal → compile refusal | 90 |
| runtime fault → runtime fault | 169 |
| runtime fault → success | 21 |
| success → authorized Data-to-group CBL-85 | 12 |
| runtime fault → CBL-85 | 15 |

There is **no BASE-success → HEAD-runtime-fault, successful-value change, or newly false CBL-85 in these old sets**. Direct-value twins establish the Data values for the retained handler-loop refusals. 481 old pairs have byte-identical UPLC. The 609 overlapping old pairs plus all 396 new-generator pairs reproduce the author's compile statuses and hashes; six failed-evaluation text cells differ only in the review output path/truncation, not result or artifact.

The r8 one-call minimal SEARCH twins now return native1 / Data I1 / group7 at all three modes; paragraph and THRU-more witnesses also recover. The two-call b0 caveat remains: its direct value is Data I7 and its table consumer faults on **both** versions. It is not a successful index-update proof.

All 270 BASE-CBL-85 rows in the supplied complete 5,955-row matrix remain CBL-85 in HEAD. That is an inspection of supplied records; those rows are outside this fresh r8/new-family replay, which contains no BASE-CBL-85 rows. I did not rerun the full historical 5,955-row matrix.

## Sweep and actual FLAT fees

Read the supplied 799-source × def/b0 sweep: **1,293 SAME, 283 BOTHFAIL, 22 DIFF**, no MIXED or inconclusive rows. Freshly recompiled **all 22 DIFF pairs / 44 artifacts**, representing 11 sources. Every artifact matches its stored r9 counterpart. All 22 pairs have exactly equal `pluc --echo --raw-debruijn` output and exactly equal FLAT byte sequences, not merely equal lengths.

Equal FLAT lengths by source, each at def and b0: escrow_arbitration 601; hash_preimage 522; token_voting 804; treasury 710; FC06 HTLC 520; nft-minting-example 444; multi_validator 472; pluts/nft_minting 432; plutustx/auction 580; scalus/htlc_contract 520; cabol_demo2 560.

Independently encoded **1,374 distinct stored scripts** to FLAT and recomputed all **4,373 comparable successful matrix rows** with `44*flat_bytes + 0.0577*mem + 0.0000721*cpu`: **4,373 equal, zero rises, zero decreases**. CPU/memory come from recorded evaluator output, corroborated by the fresh replay for the overlapping sets. This is not a fresh runtime evaluation of every tracked sweep source. New B1 failing pairs cannot be included as comparable successful fees.

Evidence: `audit.py`, `audit.log`, `evidence-audit/sweep-results.json`, `evidence-audit/fee-results.json`.

## Build, focused suites, and limits

- `DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`, bounded at 600 seconds: **exit 0**, `build.log`.
- `python3 T/datagroup/review-r9/focused/focused.py`: sequential direct executable runs, review-local TMPDIR, exact pluc PATH, each bounded at 300 seconds. **All 545 tests pass**: CBL85 270; SEARCH indexed 34; WOB OCCURS 25; CBL58 47; CBL67 mixed 14; CBL67 binder/SELECT 85; CBL67 Boolean/UTXO 25; located CPS 45. Individual logs under `focused/`.
- `python3 .../review-r9/replay.py` and `replay-extra.py`: 1,038 total BASE/HEAD pairs (642 r8 + 396 new-generator), two small compiler workers, each subprocess bounded at 180 seconds and pluc at 60 seconds.
- `python3 .../review-r9/new.py` and `minimal.py`: 153 new/reduced programs, 459 pairs, including the 30 runtime-fault and 30 false-refusal pairs described in B1; bounds stated above.
- `python3 .../review-r9/corrected-search.py`: 192 pairs with review-local corrected group destinations/direct twins, bounded at 90/60 seconds.
- `python3 .../review-r9/audit.py`: fresh compilation of all sweep DIFFs and full stored-matrix FLAT fee recomputation, subprocesses bounded at 180 seconds.
- Isolated `gate/*/analyze_r9.py` executions: bounded at 30 seconds; outcomes above.
- `git diff --check c81a78afa 0d8b580ed`: **exit 0**. Final HEAD and BASE `git status --short`: empty.

No full `dune test` was run. The author's golden/source-map/register checks were read as supplied evidence, not independently rerun here. Passing focused tests, alpha-equivalent sweep differences, and flat fees do not override a demonstrated BASE-success runtime regression or false compiler refusal.
