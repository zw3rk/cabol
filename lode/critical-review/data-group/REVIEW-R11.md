Reviewer: codex gpt-6-astra, lane 76 review r11 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

The compiler fix repairs the r10 witnesses. Fresh review of **1,947 BASE–HEAD mode pairs** found no changed runtime outcome, BASE-success → HEAD fault, or false CBL-85. The focused suite passes all **544 tests**. The remaining blocker is the exact-evidence gate: exception pins still accept changed or missing BASE evaluator evidence, and refusal comparison discards the compiler return code. The reverted-repair report also needs correction.

Reviewed `family/data-group-20261111`, HEAD `37ea6cc54988ba5447a202ecba3af8250f7d07f2`, round diff `57560e76e..37ea6cc54`, against BASE `af229f683`. Reused the clean existing BASE compiler at `T/datagroup/r3/base-wt` without rebuilding or modifying it. `T` denotes `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`. Unless explicitly prefixed otherwise, evidence paths below are relative to `T/datagroup/review-r11/`.

No code fixes, commits, pushes, or stash operations were made. HEAD and BASE worktrees remain clean. New scratch and this review are confined to the requested review directory. Read-only delegated audits covered lowering, test changes, gate mutations, and stored sweep/fee evidence; they do not represent substitution of the requested reviewer identity.

# BLOCKING B1 — exception pins still bypass complete BASE evidence

The r10 HEAD-side bugs are fixed, but `T/datagroup/r11/analyze_r11.py` does not enforce the round-11 order's complete evidence requirement on both sides of an exception.

Locations:

- `:599–605` checks that each cell has an integer `compile` field, but does not require complete evaluator evidence after successful compilation.
- `:83–85` turns an absent `eval_rc` into `EVAL(None, ...)`.
- `:132–145` ignores the evaluator code in drift equality and permits prefix equality; `coarse` also drops later diagnostic lines. This supposedly drift-only comparison becomes the only BASE evidence check on exception paths.
- `:689` accepts a `FAULT_PARITY` exception by the **HEAD** `(rc, full message)` alone.
- `:694` accepts a `REPAIR_EXPECT` exception by the **HEAD** successful value alone.
- Separately, `:81–82` converts every nonzero compiler result to `REF` with code `None`, losing the distinction between refusal and timeout.

The minimal mutation is a single field change in an otherwise unmodified recorded matrix row:

```python
# adv-top / replace-loop-table / def
row['base']['eval_rc'] = 124  # originally 6
```

The analyzer still exits **0**, with `TOTAL-FAIL=0`. Deleting that field entirely also passes. The same bypass works for a `FAULT_PARITY` row. Appending a second BASE diagnostic line containing a new fault site passes both exception paths too.

The existing 23-line program behind the repair pin is reproduced unchanged, so the mutation refers to a real source and recorded compiler/evaluator result:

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
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       01 X PIC X(4) VALUE "aaaa".
       01 NEEDLE PIC X VALUE "a".
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM 1 TIMES INSPECT X REPLACING ALL "a" BY "b" END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
```

Source: `T/datagroup/review-r8/adversarial/replace-loop-table.cabol`. Its actual unmutated r11 evidence is BASE compile 0 / pluc 6, `Type mismatch: Expected integer constant`; HEAD compile 0 / pluc 0, `(program 1.1.0 (con data (I 7)))`. The repair itself is not a new compiler defect. The blocker is accepting corrupted or absent evidence for its BASE side.

| Review-local mutation | Row | Analyzer exit |
|---|---|---:|
| BASE eval code 6 → 124 | `adv-top/replace-loop-table/def`, REPAIR_EXPECT | **0** |
| Delete BASE eval code | same | **0** |
| Append BASE second diagnostic line with a new site | same | **0** |
| BASE eval code 6 → 124 | `r8-gen/mv-bdata-none-tabcmp/def`, FAULT_PARITY | **0** |
| Delete BASE eval code | same | **0** |
| Append BASE second diagnostic line with a new site | same | **0** |
| HEAD compiler code 1 → 124, retain diagnostic | `adv-top/alias-inline-partial-bytes-direct/O0` | **0** |

The fault-pin row actually records BASE pluc 6, `Type mismatch: Expected integer constant`, and HEAD pluc 6, `Type mismatch: unIData((B #6162)) failed: expected I (integer), got major type 2 (bytestring)`. The compiler-refusal row records the same located TYPE003 diagnostic at `23:12` on both sides; changing only HEAD's compiler code to 124 remains invisible to `outcome`.

These are deliberate evidence mutations, not claims that HEAD currently times out or changes the reported fault site. They demonstrate failure to distinguish a completed pinned result from missing/changed execution evidence. The exception must validate the complete expected BASE result as well as HEAD's result; missing codes and timeouts must not become proven faults/refusals.

Reproduce with `python3 gate/run_new.py` and `python3 gate/run_pins.py`. Each case retains its copied matrix, logs and analyzer output. See `gate/new/results.json`, `gate/pins/results.json`, and `gate/findings.md`.

# Compiler rule and fresh differential verification

## R10 replay

Reran every source from r10 `blocker/`, `loop-agent/`, `loop-agent/extra/`, and `aliases/`, at default, `-O 0`, and `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`, freshly compiling both sides and evaluating with the required pluc.

| Family | Pairs | Equal successful evaluation | Equal runtime failure | Equal compiler refusal |
|---|---:|---:|---:|---:|
| Reduced blocker | 9 | 9 | 0 | 0 |
| Loop-agent | 318 | 246 | 72 | 0 |
| Loop-agent extra | 36 | 21 | 6 | 9 |
| Aliases | 576 | 288 | 288 | 0 |
| **Total** | **939** | **564** | **366** | **9** |

All **930 compiled pairs have byte-identical UPLC**. Complete evaluator outputs, including codes and costs, agree after only artifact-path/temporary-name normalization. Compiler refusals agree exactly. HEAD emits no CBL-85 in these replays. In particular, the reduced native-42 table and group witnesses now match BASE at all three modes; the nested handler and shared-paragraph witnesses also preserve BASE outcomes. The nine shared compiler refusals are unsupported MAP CYCLE controls, not successful execution evidence.

Evidence: each family's `results.jsonl`, sources and `run.log`; consolidated checking in `verify_pairs.py` and `verification.json`.

## Every loop entry and exit

Source inspection supports the implemented conservative rule:

- `src/cps/transform_perform.ml:3454` enables full descent and all relevant widening flags in R; `:3477` unions R with historical T.
- VARYING uses that union at exit `:3597–3614` and entry `:3628–3635`; its counter proofs also consult the union.
- UNTIL uses it at exit `:3867–3886` and entry `:3900–3912`, including its accumulator set.
- MAP uses it at exit `:4202–4215` and entry `:4238–4254`.
- TIMES uses it at exit `:4532–4545` and entry `:4551–4561`.
- Explicit EXIT uses the same already-lowered, invalidated rest through `prepare_exit_join` at `:3327`. CYCLE's join uses the ordinary next-iteration logic; reentry reaches a body lowered with the same invalidation. MAP CYCLE remains unsupported.
- Named and THRU paragraph collection descends transitively with a cycle guard. Paragraph-ending loops use the same dispatcher. Pasted/shared paragraph bodies have the program-wide write guard at `transform.ml:9147–9170`, with shared chunk parameters additionally invalidated at `:9415–9422`.

The MAP exemption is confined to **body entry**, where per-iteration TLets install fresh key/value bindings. Exit explicitly invalidates both names and removes their MAP binder context (`:4226–4233`). The normal empty-map exit is outside the key/value TLets (`:4356–4378`); the explicit exit join excludes those names from its accumulator parameters. I found no path in these lowerings or probes that carries the iteration key/value binding into the MAP's outer continuation. A continuation after an inner loop but still within the current MAP iteration can observe a changed key/value; that inner loop performs its own invalidation, and fresh probes cover this distinction.

## New compositions and non-loop paths

Added **336 valid-source programs / 1,008 mode pairs** beyond the replay, with native and Data seeds and direct/table/group consumers. They cover:

- Three-level nests, including TEST AFTER inside MAP inside TEST AFTER; ordinary writes, NOT ON handlers, STRING pointer writes and SEARCH.
- Inner explicit EXIT and outer CYCLE around an inner TEST AFTER.
- SEARCH and STRING inside nested loops in a two-site paragraph. b0 diagnostics confirm shared `PERFORM-CALL P` paths on both compilers.
- IF, subject EVALUATE, EVALUATE TRUE, MATCHING, and SEARCH WHEN containing nested loops, plus these arms enclosed by another TEST AFTER.
- Integer/Data MAP key/value bindings, post-MAP homonyms, fresh-iteration reads, and consumers immediately after an inner TEST AFTER, with and without inner EXIT.

Results: **826 equal successful evaluations, 128 equal runtime failures, 54 equal compiler refusals**, and no CBL-85. Of 954 compiled pairs, **846 have byte-identical textual UPLC**; the remaining **108 EVALUATE pairs differ only by alpha naming**, independently confirmed equal by raw-deBruijn conversion and actual FLAT bytes. Complete evaluator results and costs match for all compiled pairs.

Discriminating native-reaching examples include `map-middle-ordinary-idata-*`, `inner-exit-ordinary-idata-*`, `outer-cycle-ordinary-idata-*`, and `map-inner-consumer-{INTEGER-MV,DATA-VD}-*`: direct returns integer42, table returns Data I42, group accepts and returns7 on BASE and HEAD. MAP post-loop homonym controls retain the entry Data I7 on both compilers. Other deep nests retain historical dropped/unchanged values or faults; those are parity controls, not claims of corrected COBOL behavior. Unsupported nested MAP EXIT / outer CYCLE+SEARCH shapes refuse on both compilers.

Initial literal-subject `EVALUATE 1` probes were syntactically invalid. Their 36 attempted pairs remain preserved but are excluded from the 1,947 meaningful total; replacement subject-variable and EVALUATE TRUE probes all compile. No setup failure is counted as execution evidence.

Source review also checked the arm joins at `transform.ml:2123–2135` (IF), `transform_evaluate.ml:52–88,215–253`, `transform.ml:8114–8146` (MATCHING), and `:5258–5270,5325–5330,5415–5420` (SEARCH). Nested loops leave invalidated rest-end facts for these joins. The subsequent continuation-splicing machinery consumes those joined facts; no additional stale-fact hole was found. This is bounded review and runtime evidence, not a universal proof of all compositions.

Evidence: `gen_new.py`, `gen_arm_loops.py`, `new/`, `new-evaluate/`, `arm-loops/`, `verification.json`.

# Gate replay and reverted-repair report

`gate/run_author.py` relocates and reruns `run_mutations_r11.py`; `gate/run_r10.py` ports the literal r10 mutation battery to the new analyzer/matrix. Each battery has two passing controls and **all 12 mutations rejected**. The original 6,963-row matrix returns `ok=6758 authorized=177 faultparity=28 fails=0`. New moved-refusal-site, appended-refusal-line and changed-located-fault-message mutations also correctly fail. B1 concerns additional BASE-side and compiler-code mutations that these batteries omitted.

The author's reverted-repair list is **not complete or entirely accurate**. Comparing r10 and r11 matrix outcomes finds **36 rows newly reverting to exact BASE**, all with verified byte-identical BASE/HEAD artifacts. Twelve are the listed `handler-{add,compute}-{tail,next-iteration}` rows. Missing are these eight source rows, each at def/O0/b0 (**24 rows**):

- `adv-top/alias-loop-partial-data-group`
- `adv-top/alias-loop-whole-data-group`
- `adv-top/unstring-tally-loop-group`
- `r8-nesting/handler-add-group`
- `r8-nesting/handler-compute-group`
- `r9-gen/a-strptr-idata-loop-grp`
- `r9-gen/a-unsptr-idata-loop-grp`
- `r9-gen/a-unstal-idata-loop-grp`

All 24 withdraw an r10 CBL-85 and return to BASE: the two r8-nesting names return integer7; the other six names fault exactly like BASE. These sources do not byte-match the 31 listed suite-cell sources, so the suite list does not account for them.

The eight O0 alias rows were **already BASE-parity in r10**; they are not new r11 reversions. They remain equal in result/code/full fault text, but their BASE/HEAD textual UPLC differs, as the report acknowledges. The report's enumeration spells only six of the eight combinations, omitting `idata/tabcmp`. This does not establish a compiler regression, but it must not be reported as eight newly reverted r11 repairs.

The **31 suite reversions are accurate**. Thirty match witness source bytes and 90 exact BASE/HEAD outcome/hash pairs; the remaining r9 handler group was checked against its separate stored artifacts, freshly evaluated to integer7 at def/b0. All 423 old registrations and embedded source strings are retained. Exactly 31 test bodies change expectations: 16 refusal→integer7 and 15 table-success→historical-fault. All 121 new source strings byte-match the r10 reviewer probes. No unrelated old assertion was weakened.

Evidence: `gate/reverted-matrix.json`, `gate/reverted-suite.json`, `gate/reverted-artifact-hashes.json`, `gate/r9-group-reverted.json`, and `lowering/test-audit.json`.

# Sweep, fees, focused checks and limits

The sole inconclusive sweep cell, `CU-229-scalus-merkle-patricia-forestry` at default, was rerun with this review's other compiles paused, sequentially, with 300-second bounds. BASE succeeded in 94.02s; HEAD succeeded in 80.13s. Both outputs are 1,359,667 bytes with SHA256 `3fbdcb14778aa2a230c856bc5298273ddbc4c5d89063cd45e5edf9318b745a4b`. Updated totals: **SAME 1293 / BOTHFAIL 283 / DIFF 22 / INCONCLUSIVE 0**. These timings are not a performance comparison.

Independently reconverted **all 22 stored DIFF pairs**, with successful bounded required-pluc conversions: raw-deBruijn output and actual FLAT byte arrays are equal. Independently recomputed the fee formula `44*FLAT + 0.0577*mem + 0.0000721*cpu` for **all 5,263 eligible matrix rows**, checking artifact hashes and actual FLAT sizes with exact integer arithmetic: **0 rises, 0 drops, 5,263 equalities**. CPU/memory came from recorded evaluator output; this was not a fresh evaluation of the whole matrix. Evidence: `evidence/{exclusive.json,sweep.json,fees.json,fee-rows.json,check.py}`.

Commands and outcomes:

- `DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`, bounded at 600s: **exit 0**, `build.log`.
- `python3 run_all.py`, followed by review-local EVALUATE/arm-loop runners: all exited 0. Each compiler subprocess was bounded at 90s; each evaluator used the exact required pluc with `--timeout 60` and a 90s subprocess bound. Full commands, diagnostics, values, costs and hashes are recorded per pair.
- `_build/default/test/reg_CBL85_move_data_to_group.exe -runner sequential -output-file <review-r11>/suite/ounit.log`, bounded at 600s with temp/OUnit output in review scratch: **544 tests, OK**, 16.81s, `suite/run.log`.
- `python3 verify_pairs.py`: **0 differing outcomes, 0 non-equivalent FLAT pairs, 0 CBL-85**, 108 alpha/FLAT comparisons.
- `python3 gate/run_author.py`, `gate/run_r10.py`, `gate/run_new.py`, `gate/run_pins.py`: outcomes described above; no author evidence modified.

No full `dune test`, full fresh 799-source sweep, or complete 6,963-row recompile was run. The author's other focused-suite/golden/sourcemap/register checks were not independently repeated in this review. The fresh replay, new probes and 544-cell suite establish the bounded compiler findings; they do not cure B1.

Nonblocking evidence limitations:

- `T/datagroup/r11/analyze_sweep_r11.py:21–30` neither bounds conversions nor checks return codes, and `:32` compares FLAT lengths rather than bytes. This review supplies successful bounded byte comparisons. `sweep_r11.py:3–4` claims a 280s retry that its 60s runner at `:50` does not implement.
- Three added suite MAP EXIT cases use a non-map datum and fault before the body. They do not themselves prove EXIT execution; this review's valid-map controls supply separate coverage.
- The unchanged suite `check_fault` uses nonzero status plus a substring. Complete fault evidence comes from the separate differential records, not that assertion alone.
- A changed `r11-gen` `contentsha` alone is accepted by the analyzer. New generator metadata has no enforced source freeze comparable to the old-set hash check; the mutation is retained as a gate limitation, not a demonstrated compiler defect.

The r10 compiler blocker is repaired in the tested paths. Acceptance remains blocked by B1's incomplete evidence validation. Correct the reversion report as well. No code was changed by this review.

Verdict: **REVISE**.
