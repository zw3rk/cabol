Reviewer: codex gpt-6-astra, lane 76 review r5 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The eight r4 B1/B2 probes and two PIC 9 controls are repaired, all 345 required r3 matrix pairs match the reported r5 results, and all 225 CBL-85 tests pass. Nevertheless, the new active-binding guard is incomplete in both directions:

1. It removes a correct, pre-existing CBL-85 refusal when an internal loop accumulator carries the declared Data item. HEAD silently accepts the group MOVE and returns the group's unchanged member.
2. It misses a native VARYING counter shadowing a DATA declaration. A BASE-working integer DATA-table store now faults.
3. It skips qualified operands even when their actual resolution drops the qualifier and reads an integer MAP binder. Another BASE-working integer store now faults.

B1 is directly introduced by round 5. B2/B3 are remaining lane-76 raw-storage regressions against BASE, which this round's guard claims to fix. The scalar bytes helper produced no additional BASE-success regression in the targeted write probes. The retained array bytes arm has additional both-fault differences, reported separately below.

Reviewed branch `family/data-group-20261111`, HEAD `43af3b50b1876eaf733cadfdbac7b737329317bd`; round-5 diff `7268b239e..43af3b50b`; BASE `af229f6837bc112259f0257159cc48f8fce26b92`. The clean supplied `T/datagroup/r3/base-wt` was reused without building or modifying it. `T` is the takeover directory specified in the request. All relative evidence paths below are within `T/datagroup/review-r5/`; source line numbers refer to HEAD.

`def` is default optimization, `O0` is `-O 0`, and `b0` is `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Every evaluator invocation uses exactly `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. The header retains the requested substitution wording; the final date is the local review date.

# BLOCKING findings

## B1. A declaration-backed loop accumulator loses the required CBL-85 refusal

**Locations:** `src/cps/transform.ml:2489-2492` rejects every `R_override` as a declaration proof; `:2499` consequently clears `src_is_data_value`, and `:2551` no longer refuses the group MOVE. `src/cps/transform_perform.ml:3371-3387` installs accumulator overrides holding their original storage values and `:3395-3405` carries them into the statements after the loop. Existing `override_holding_of` at `src/cps/transform_expr.ml:1670-1683` distinguishes such storage from actual iteration bindings.

Minimal program, `binding/probes/minimal-accumulator-data-after.cabol`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. MINIMAL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV USAGE DATA VALUE 0.
       01 I PIC 9 VALUE 0.
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1
               MOVE FUNCTION I-DATA(42) TO MV
           END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT MINIMAL.
```

| def / O0 / b0 | BASE | HEAD |
|---|---|---|
| Compile | Exit 1; CBL-85 at line 18, column 12 | Exit 0 |
| pluc | Not run: compiler correctly refuses | Exit 0; `(program 1.1.0 (con integer 7))` |
| UPLC | No accepted artifact | Group member remains its initial 7 |

BASE diagnostic, after the filename and location:

```text
error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.
```

At the MOVE there is no active source-language binder of `MV`: the VARYING name is `I`, the loop has ended, and the declared DATA item was assigned `FUNCTION I-DATA(42)`. The compiler's storage-threading parameter does not turn this into a SELECT/MAP/MATCHING/VARYING binding of MV. There is no CALL. The controller ruling does not permit losing this refusal. Treating every implementation override as a different source binding is too broad.

`accumulator-data-group` also loses the refusal inside the loop; `accumulator-data-group-shared` loses it through a twice-performed paragraph, including b0. `accumulator-data-after` is the larger original after-loop reproducer. All return 7 on HEAD and refuse CBL-85 on BASE at all three settings. Evidence: `binding/extra-matrix-minimal.jsonl`, `binding/extra-matrix.jsonl`, and `binding/extra-out/`.

## B2. A VARYING counter still inherits its shadowed DATA declaration's raw-storage proof

**Locations:** `src/cps/transform.ml:2486-2494` checks overrides/SELECT/pattern bindings but not the counter binding; `:2499` accepts the declaration and `:2749` chooses raw storage. `src/cps/transform_perform.ml:3368-3369` excludes the counter from accumulator overrides, while `:3392-3393` records it separately as `B_counter`.

Minimal program, `binding/probes/minimal-counter-data.cabol`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. MINIMAL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV USAGE DATA VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING MV FROM 1 BY 1 UNTIL MV > 1
               MOVE MV TO WT(1)
               IF WT(1) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT MINIMAL.
```

| def / O0 / b0 | BASE | HEAD |
|---|---|---|
| Compile | Exit 0 | Exit 0 |
| pluc | Exit 0; `(program 1.1.0 (con integer 1))` | Exit 6; mkCons type mismatch |
| UPLC | Wraps native counter with iData | Stores native counter raw; different bytes |

Exact HEAD fault:

```text
Type mismatch: in mkCons: element type does not match list element type
```

The VARYING fixpoint parameter holds the native integer 1. Its ordinary declaration resolver still answers `R_ws`, so the new guard misses the active binding even though the lowering explicitly records `B_counter`. Rule (b) does not prove Data for that counter. The declaration disjunct incorrectly overrides this fact. This violates both active-binding rule (a) and the integer-write preservation requirement.

The larger `counter-data` reproduces at all settings. `counter-data-shared` reproduces the fault at def/O0; at b0 both return 1, but UPLC still differs. That b0 success is not a counterexample to the unshared reproducer, which faults in all modes. Evidence: the two binding matrices and `binding/extra-out/`.

## B3. Qualified-name fallback bypasses the guard and stores an INTEGER MAP binder raw

**Locations:** `src/cps/transform.ml:2494` unconditionally permits non-identifier operands. The description fallback at `:2369-2378` can select the same-spelled LINKAGE DATA declaration. Actual qualified resolution at `src/cps/transform_expr.ml:1496-1505` / `:1538-1548` can return `D_bare R_override`; lowering at `:10126-10132` drops the qualifier and reads that override. The raw-store consumer is `src/cps/transform.ml:2749`.

Minimal executable probe, `binding/probes/qualified-fallback.cabol`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. Q2CALL.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MI MAP-OF BYTESTRING TO INTEGER.
             15 MV USAGE DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, MV IN MI
               MOVE MV OF BOGUS TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
```

Datum: `Constr 0 [Map [(B #6b, I 42)], I 0]`, in the Spending context constructed by `binding/extra-matrix.py`.

| def / O0 / b0 | BASE | HEAD |
|---|---|---|
| Compile | Exit 0 | Exit 0 |
| pluc | Exit 0; `(program 1.1.0 (con integer 1))` | Exit 6; `Type mismatch: in mkCons: element type does not match list element type` |
| UPLC | iData wraps active integer 42 | Native 42 stored raw; different bytes |

The comment at `transform.ml:2482-2485` is false: a qualified source can successfully read a same-spelled flow-local binder through the existing qualifier-dropping fallback. These qualifiers are unresolved, but BASE deliberately accepts and evaluates this program; the requested BASE-working preservation contract applies. No new qualifier semantics are needed to demonstrate the regression.

`qualified-multi-fallback` uses `MV OF BOGUS OF XYZ`; `qualified-fallback-shared` executes through a twice-performed paragraph. Both reproduce in all three modes. `qualified-bare-control`, differing only by using bare MV, returns 1 with byte-identical UPLC in all three modes. Evidence: `binding/extra-matrix.jsonl`, sources and artifacts alongside it.

# Nonblocking notes

## N1. Three extra OCCURS probes have unlisted both-fault byte differences

These do not demonstrate a new acceptance or a BASE-success regression. They do disprove the retained array arm's blanket claim that its bData input is proven bytes.

All rows below compile on both sides at def/O0/b0; all evaluations exit 6 and UPLC bytes differ:

| Probe in `write-edges/probes/` | BASE fault | HEAD fault |
|---|---|---|
| `occurs-element-bytes` | `Expected integer constant` | `Expected bytestring constant` |
| `occurs-picx-numeric-init` | `Expected integer constant` | `Expected bytestring constant` |
| `occurs-picx-fn-numeric` | `Expected bytestring constant` | `Expected bytestring constant` |

The first declares `XT PIC X(3) OCCURS 2 TIMES` and `WT USAGE DATA OCCURS 3 TIMES`, then executes `MOVE "aaa" TO XT(1)` and `MOVE XT(1) TO WT(2)`, observing WT(2). The second gives XT `VALUE 123` instead. The third first writes `FUNCTION LENGTH-BYTESTRING("aaa")` into XT(1), which already faults on both sides.

`src/cps/transform.ml:2711-2716` selects PBData from `array_elem_unwrap_primop = Some PUnBData`. That describes an available unwrap, not the value actually passed to this store: `src_term` at `:2159` is an array Data read (`transform_expr.ml:10035-10042,10069-10073`), and `transform.ml:2768-2774` passes it directly to ListUpdate, bypassing the scalar unwrap at `:2255-2259`. Thus the first two HEAD probes apply bData to Data. The assertion at `:2740-2743` that this arm is already proof-shaped is too strong.

This arm originates in round-1 ITEM B (`b07d4c6d2`) and is unchanged in r5. These nine pairs are additional differences beyond the original matrix's named N2 relocations; they are explicitly retained in `write-edges/extra-matrix.jsonl`, not counted as SAME or as successful bytes repairs. They do not implicate the new scalar write-fixpoint helper.

## N2. Validation and evaluator failures are not successful runtime evidence

Some requested write forms are rejected before lowering: numeric literal/item MOVE into PIC X is TYPE004; COMPUTE into PIC X, including extra destinations, is TYPE005; numeric SET of PIC X is TYPE006. BY REFERENCE is unsupported syntax: `src/parser/parser.mly:3324-3325` accepts USING operands, not USING BY REFERENCE; `src/cps/transform.ml:8603` documents that refusal. The READ-style BY REFERENCE probes refuse identically, including RETURNING variants. They establish preservation of an unsupported form, not runtime reference-write safety.

The required r3 matrix also includes evaluator exit-2 failures, including the BASE O0 SCRIPT-PARAMETERS artifact's `Unknown data constructor: i`. These were retained exactly, not relabeled as accepted values or runtime-correctness evidence.

# What I verified

## 1. Required r3 and r4-extra matrices

Freshly ran all 115 r3 probes at def/O0/b0 against BASE and HEAD: **345 paired cells** in `matrix_r5.jsonl`, with UPLC, SHA256s, diagnostics and exact pluc outputs in `out_r5/`.

| Outcome | Paired cells |
|---|---:|
| Byte-identical successful values | 206 |
| Byte-identical pluc exit-6 faults | 27 |
| Byte-identical pluc exit-2 failures | 3 |
| Both compile-refuse | 22 |
| Rule (a)/(b)/(c) refusal differences | 45 |
| Proven ITEM B repairs: BASE faults, HEAD succeeds | 36 |
| Original N2 fault relocations | 6 |
| Total | 345 |

No unexpected difference occurs **within this required matrix**. All 345 rows match the author's r5 rows after artifact-path normalization, including hashes and evaluator output (`matrix-validation.txt`). Relative to my r4 matrix, only `q1-call-rewrite-elem` changes at the three modes: it now has BASE-identical bytes and faults. The total differing pairs therefore falls from 90 to 87.

The 15 refusal-difference names are `q2-sel`, `q2-sel-shared`, `q2-utxo`, `q2-map`, `q2-fn-list`, `q2-fn-tail`, `q2-current-utxo`, `q2-current-utxo-shared-r2`, `q2-utxo-shared-r2`, `q2-map-shared-r2`, `a-scriptparam-pasted`, `a-fn-bdata-pasted`, `a-fn-idata-pasted`, `a-fn-constr-pasted`, and `a-fn-head-pasted` (three modes each).

The 12 successful repair names are `q3-bytes-dataequals`, `q3-bytes-dataequals-direct`, `q3-bytes-compare`, `q3-bytes-compare-neg`, `q3-bytes-to-picx`, `q3-picx-compare`, `q3-data-to-pic9`, `q3-bytes-shared`, `q3-bytes-shared-readafter`, `q3-loop-dyn`, `q3-mixed`, and `q3-fnbytes`. The two N2 names remain `q3-bytes-fn-arg` and `q3-bytes-compare-int-twin`. Their first fault moves from iData on bytes to the subsequent unIData on B Data, as in r4.

All **54 HEAD CBL-85 diagnostics**, including existing common refusals, point at the source MOVE token; checked filename/line/column in `diagnostic-validation.txt`.

Freshly reran all eight r4 B1/B2 probes and both PIC 9 controls: **30/30 byte-identical, exact value 1, evaluator exit 0** in `extra-matrix.jsonl`. Names: `minimal-call-int-picx`, `minimal-call-int-picx-shared`, `minimal-call-int-picx-pic9`, `picx-int-call-element`, `picx-int-call-only-element`, `picx-int-map-element`, `wsdata-int-map-element`, `minimal-map-int-data`, `minimal-map-int-data-shared`, and `minimal-map-int-data-pic9`.

Every other observed difference from the supplemental probes is listed in B1-B3, N1, or the proven bytes repairs in section 3 below. The broad preservation claim fails because of B1-B3 even though the required old matrices pass.

## 2. Active declaration proof, binding lifetime and refusal preservation

**Not complete; it also removes previously correct refusals.** B1-B3 supply value-level counterexamples covering loop storage, counters and qualified fallback, with shared-paragraph variants. The assumption that all active binders appear as R_override/R_select is false; the converse assumption that all R_override values represent unrelated source bindings is also false.

The old matrix exercises SELECT, Data/INTEGER MAP binders, nested same-name MAP loops, pure and nested MATCHING arms, rewritten SELECT names and shared paragraphs. Those rows keep their specified outcomes. The new pattern check uses the active pattern-binder context, and genuine qualified declaration reads remain distinct from bare pattern bindings. This bounded positive evidence cannot establish the general guard because the explicit counterexamples defeat it.

Two additional subscript controls were run at all three modes (`binding/extra-matrix-subscript.jsonl`): `subscript-accumulator-data-group` retains BASE's CBL-85; `subscript-map-shadow` retains byte-identical `Expected list constant` faults. They do not reproduce B1's scalar refusal loss or establish a new subscript regression. Rules (b)/(c) and the deleted CALL-name proof have no separate new code change in r5.

## 3. Scalar bytes proof and write families

No false Bytes result from the **new scalar helper** was demonstrated. It resolves the item, excludes override/SELECT/pattern reads, and asks the lane-37 storage fixpoint for Bytes (`transform_expr.ml:6978-7000`). Initial candidacy and all-write intersection are in `:7270-7303` and `:7052-7105`; storage identity/REDEFINES keys are in `:5018` onward. The r4 CALL-result and INTEGER-MAP PIC X failures are now preserved as BASE integer stores.

Added **39 write-family probes × three modes = 117 paired cells** (`bytes/extra-matrix.jsonl`, `write-edges/extra-matrix.jsonl`): 21 byte-identical successes, 21 byte-identical faults, 48 identical compile refusals, 18 proven bytes repair pairs, and the nine additional N1 both-fault differences. Every BASE-success pair in these write matrices preserves its exact value and UPLC bytes.

- Numeric MOVE/item and COMPUTE/SET forms: ordinary invalid PIC X targets refuse TYPE004/005/006 identically. The valid `MOVE FUNCTION ADD-INTEGER(0, 1) TO MV`, its PIC X copy-chain, numeric VALUE initialization, numeric 88 condition SET, and shared-paragraph numeric write all return 1 with BASE-identical bytes. `SET MV TO TRUE` keeps the identical integer-wrapper fault on both sides. The write walk records copied kinds or Int/Bool rather than inferring bytes from PIC (`transform_expr.ml:6134-6216`).
- MOVE CORRESPONDING: matched numeric source leaf into PIC X destination returns 1 with identical bytes; matched bytes leaf is a permitted bytes repair. The walk uses the lowering's matched leaf pairs (`:6138-6171`).
- STRING INTO: the successful lowering builds bytes and the walker records Bytes (`:6218-6224`). HEAD's bData repair succeeds. Literal, bytes FUNCTION and bytes-copy writes, including a shared paragraph, likewise correctly repair the BASE iData fault. These account for the 18 new successful repair pairs, not unlisted regressions.
- UNSTRING INTO and INSPECT REPLACING are conservatively invalidated (`:6225-6228`, `:6393-6400`); the probes keep BASE-identical faults. INSPECT counting a numeric table into a PIC X tally produces a native integer and returns 1 with identical bytes in all modes, showing that the tally Int write drops Bytes.
- An unperformed paragraph containing `CALL ... RETURNING MV` invalidates the otherwise literal-initialized PIC X name program-wide: both compilers retain identical iData faults. Shared-paragraph integer and bytes writes were separately exercised at def/O0/b0. The write collection visits every paragraph/entry body (`:7242-7249`), and CALL RETURNING records W_never (`:6292-6300`).
- REDEFINES overlay writes share the ultimate storage key and invalidate the bytes proof conservatively; tested base/alias stores preserve BASE failures. OCCURS numeric literals and unsubscripted/inherited-column invalid forms refuse identically; actual element-to-element execution is reported separately in N1.
- READ-style BY REFERENCE forms are unsupported, as detailed in N2. Actual supported CALL RETURNING writes are included in the write walk and the original extra matrix.

Thus the reviewed scalar fixpoint use is more conservative than the old PIC-only rule and passed these probes. The global assertion that every bData selection proves its actual operand is bytes is still overstated for the unchanged array arm (N1).

## 4. Withdrawn repairs and DEBT

The two conversions, `test_r2_q1_call_rewrite_elem` (`test/reg_CBL85_move_data_to_group.ml:1318`) and `test_call_rewritten_to_data_elem_ok` (`:3207`), follow the ruling. Both CALL-write MV, then overwrite it with `"xyz"`; whole-program W_never deliberately prevents a last-write bytes proof. Both now use the unchanged fault helper (`:360`).

Independently compiled both committed programs through the suite's actual transform/backend path against BASE and HEAD installed libraries. Each yields identical UPLC md5 **`74f0ba3155d27dd30b5b92e9d0c18c7a`**, pluc exit **6**, and **`Type mismatch: Expected integer constant`**. Artifacts are in `cells-sweep/base-artifacts/` and `cells-sweep/head-artifacts/`.

`DEBT-CBL85-ITEMB-UNPROVEN-BYTES` (`lode/DEBT.md:3166-3193`) accurately describes this specific casualty and its duplicate, including the conservative CALL exclusion. It describes the retained named repair set correctly; the required matrix corroborates that set. Its broader prose should not be taken as proof against the separate active-binding blockers or the array caveat above.

## 5. Ten new cells, md5 pins and assertion strength

All ten new source literals exactly match the corresponding r4 probes. All 215 old registrations remain; ten were added. No assertion changed beyond the two authorized fault conversions.

Independently linked scratch copies of the committed ten hash/value cells plus the two withdrawn faults against immutable BASE libraries and HEAD libraries: **12/12 pass on each**. All ten committed md5 pins match BASE; HEAD produces identical UPLC and exact integer 1. Evidence: `cells-sweep/cell-validation.txt`, `base-pin-tests.log`, `head-pin-tests.log` and retained artifacts. The full fresh HEAD CBL-85 executable independently passes **225/225**.

These are suite-path pins: the transform receives no optimization argument and the backend uses Opt.default. They are not CLI-default hashes. Linking against BASE establishes provenance without trusting the author's pin generator. The existing fault helper asserts nonzero exit and fault substring; the independent executions additionally retain exact exit 6 and full diagnostic.

## 6. Stored sweep and independent spot check, including CU-229

Audited the author's full stored evidence: its file list is exactly the **799 tracked `.cabol` files**, with no duplicates or omissions; **1,598 rows = SAME 1,315 + BOTHFAIL 283**. Every SAME artifact pair is byte-identical, every logged string matches its artifact, and every BOTHFAIL pair has identical status and diagnostic. No evidence mismatch. CU-229's successful default retry artifacts are present and its row is flagged `retried:true`; CU-132's successful default artifacts are also present. This resolves r4's evidence-count note. See `cells-sweep/stored-evidence-audit.txt`.

Independently recompiled 24 tracked sources at def/b0 (r4's 22-source sample plus CU-132 and CU-229): **48 pairs, SAME 40 / BOTHFAIL 8 / DIFF 0 / MIXED 0 / INCONCLUSIVE 0**. CU-229 default independently compiles on both sides to identical UPLC; b0 identically refuses `PERFORM INIT-NULLS`. CU-132 default matches; b0 identically refuses `PERFORM EXECUTE-OPTION`. All eight failure status/diagnostic pairs match. Files, logs and artifacts are under `cells-sweep/`.

This is a compilation/byte-comparison spot check, not execution of all sweep contracts or a fresh full 799-file sweep. The Midnight setup failures in the sample remain setup limitations, not runtime-correctness evidence.

## 7. Remaining diff, checks and limits

Read all five changed files, the r4 review/probes, controller r5 order, author report, relevant resolver/loop/store/write-fixpoint code and stored r5 evidence. No additional blocking finding beyond B1-B3 was established. Passing old tests, pins and sweep do not cover the new binding counterexamples.

Commands and outcomes (`R` denotes this review directory):

- `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 @install` — exit 0, `build.log`.
- `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 test/reg_CBL85_move_data_to_group.exe test/reg_WOB_occurs_index.exe test/reg_CBL58_perform_occurs_capture.exe test/reg_CBL67_mixed_comparison.exe test/reg_CBL67_binder_select_data.exe test/reg_CBL67_bool_utxo_compare.exe test/cps/test_located_cps.exe` — exit 0, `test-build.log`.
- `timeout 1200 python3 R/focused.py` — direct sequential executables, scratch TMPDIR, required CLI and exact pluc: CBL-85 **225/225**, WOB **25/25**, CBL-58 **47/47**, CBL-67 mixed **14/14**, binder/SELECT **85/85**, Bool/UTXO **25/25**, located CPS **45/45**; all exit 0, `focused.log` and individual logs.
- `timeout 1200 python3 R/matrix.py` — 345 pairs, exit 0. `timeout 600 python3 R/extra-matrix.py` — 30 pairs, exit 0. Per-compiler timeout 120s; pluc `--timeout 60`.
- `timeout 600 python3 R/bytes/matrix.py` and `timeout 600 python3 R/write-edges/matrix.py` — 60 and 57 pairs, exit 0. Binding harness runs retain 27 original, six minimized and six subscript pairs; each compiler is bounded to 120s and evaluator to 60s.
- `timeout 150 direnv exec . python3 R/cells-sweep/build_pins.py` and corresponding `build_head_pins.py` — exit 0, scratch links bounded at 120s. Direct BASE/HEAD pin executables with `-runner sequential`, scratch artifacts/TMPDIR and timeout 600 — **12/12 each**, exit 0.
- `timeout 1200 python3 R/cells-sweep/sweep.py` — 48 pairs, exit 0. Each compiler bounded 120s, CU-229 280s.
- `git diff --check 7268b239e 43af3b50b` — exit 0. HEAD unchanged; HEAD and BASE Git status clean at final checks.

No source fix, full `dune test`, BASE rebuild, push or stash operation was performed. Scratch and this verdict were written only under `T/datagroup/review-r5/`. The author's golden/source-map/register-number gates are not claimed as independent reruns here. The original r1 matrix was not rerun in this round; the explicitly requested r3 and r4-extra matrices were.

Final verdict: **REVISE**.
