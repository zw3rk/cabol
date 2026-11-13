Reviewer: codex gpt-6-astra, lane 76 review r6 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The r5 counter, qualified-fallback and raw-Data accumulator examples are repaired. All 531 prior matrix pairs reproduce the author's evidence, and all 232 CBL-85 tests pass. However, `lane76_source_repr` still confuses a declaration or binder's initial role with the representation of the value actually read:

1. A WS `USAGE DATA` item can hold a native integer, including after `MOVE`, `CALL RETURNING`, and loop accumulation. HEAD stores that integer raw into a Data list and faults where BASE returns 1.
2. A VARYING counter can be rebound to raw Data inside its body. HEAD still classifies it as integer and removes BASE's correct CBL-85 refusal.

B1 is a remaining lane-76 regression against BASE, carried into the new classifier; B2 is introduced by the round-6 counter arm. These are violations of the representation ruling, not requests to change the public language contract.

Reviewed HEAD `cb8106e58b884a6dfec26a97bfdfb22e3c5161b5`, branch `family/data-group-20261111`; round diff `c8cfa308f..cb8106e58`; BASE `af229f6837bc112259f0257159cc48f8fce26b92`. The supplied clean `T/datagroup/r3/base-wt` was reused without modification or rebuilding. `T` is the takeover directory in the request. Evidence paths below are relative to `T/datagroup/review-r6/`; source locations refer to HEAD. `def` means default optimization, `O0` means `-O 0`, and `b0` means `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Every evaluation used exactly `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

# BLOCKING findings

## B1. WS DATA declarations and their accumulator overrides do not prove raw Data

**Locations:** `src/cps/transform_expr.ml:8124-8127` returns `ReprData` solely from `usage = Some Data`; `:8174` applies it to `R_ws`, `:8200` to qualified WS reads, and `:8156` to `H_ws_item` accumulators. The consumer at `src/cps/transform.ml:2638` chooses raw storage, passed to `ListUpdate` at `:2681-2686`.

Minimal program, `new/probes/ws-data-init.cabol`:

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
       01 MV USAGE DATA VALUE 42.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE MV TO WT(1).
           IF WT(1) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

| All three modes | BASE | HEAD |
|---|---|---|
| Compile | Exit 0 | Exit 0 |
| pluc | Exit 0, `(program 1.1.0 (con integer 1))` | Exit 6 |
| UPLC | Wraps native 42 with `iData` | Stores native 42 raw; bytes differ |

Exact HEAD fault:

```text
Type mismatch: in mkCons: element type does not match list element type
```

`Transform_perf.scalar_default` at `src/cps/transform_perf.ml:106-108` produces `VInt 42`, without a Data constructor. The WS read at `src/cps/transform_expr.ml:9995-9997` returns that variable unchanged. The declaration is therefore not a representation proof. The neighboring documentation at `:7919-7932` already describes native values in WS DATA storage; the new comment claiming every such item is raw Data contradicts the lowering.

The following independent variants all produce the same BASE-success/HEAD-fault result, with different UPLC bytes, at def/O0/b0:

| Probe under `new/probes/` | Actual source at the store |
|---|---|
| `ws-data-init` | Native integer from `VALUE 42` |
| `ws-data-move` | Native integer after `MOVE 42 TO MV` |
| `ws-data-qualified` | `MV OF REC`, a qualified WS DATA leaf initialized to native 42 |
| `ws-data-call` | Native integer 1 returned by supported `CALL "data-equals" USING MD2 MD2 RETURNING MV` |
| `accumulator-native-inside` | Native 42 written to a DATA accumulator, then read inside the loop |
| `accumulator-native-after` | The same accumulator read after the loop |

That is **18 BASE-success regressions**. The CALL case uses datum `Constr 0 [Map [(B #6b, I 42)]]`; `data_equals` explicitly returns `VInt 1`/`VInt 0` at `src/cps/transform.ml:5825-5829`. Its actual program and complete context construction are retained with the evidence. This is not a speculative CALL-result proof: BASE execution and the lowering both establish the native integer. Selecting raw storage from the destination name's DATA declaration violates the explicit CALL compatibility rule.

The after-loop variant is independently reproducible by changing the minimal program's MV declaration to `VALUE 0`, adding `01 I PIC 9 VALUE 0`, and inserting this before the existing store:

```cobol
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1
               MOVE 42 TO MV
           END-PERFORM.
```

Loop plumbing at `src/cps/transform_perform.ml:3371-3387,3395-3410` carries the actual storage value; it does not wrap it as Data. `transform_identifier`'s override arm at `src/cps/transform_expr.ml:9966` simply reads the local variable. The repaired r5 accumulator example happens to write `FUNCTION I-DATA(42)`, but that does not justify classifying every DATA accumulator as raw Data.

Evidence: `new/extra-matrix.jsonl`, `new/matrix.log`, `new/extra-out/` contain exact diagnostics, evaluation exits/values, SHA256s and both UPLC artifacts for all 18 pairs. No classification here depends on a source-text assertion alone.

## B2. A counter rebound to Data loses BASE's required CBL-85 refusal

**Locations:** `src/cps/transform_expr.ml:8145-8146` unconditionally returns `ReprInt` for `B_counter | B_search`, before checking the actual resolved read or writes. `src/cps/transform_perform.ml:3392-3393` installs the counter fact. `src/cps/transform.ml:2460-2462,2475` consequently suppresses the group refusal.

Minimal program, `arm-audit/probes/counter-written-data-group.cabol`:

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
       01 GD.
          05 GA PIC 9 VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING MV FROM 1 BY 1 UNTIL MV > 1
               MOVE FUNCTION I-DATA(42) TO MV
               MOVE MV TO GD
               GOBACK RETURNING GA
           END-PERFORM.
           GOBACK RETURNING GA.
       END CONTRACT MINIMAL.
```

| All three modes | BASE | HEAD |
|---|---|---|
| Compile | Exit 1, located CBL-85 at `16:16` | Exit 0 |
| pluc | No artifact: correctly refused | Exit 0, `(program 1.1.0 (con integer 7))` |

Exact diagnostic after the filename/location:

```text
error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.
```

The counter initially holds native 1, but the intervening MOVE binds raw `I 42`. `bind_scalar` at `src/cps/transform.ml:2245-2251` installs the source term with `TLet`; the subsequent identifier read observes that binding. The unconditional counter fact is stale.

To verify the representation independently, `arm-audit/probes/counter-written-data-return.cabol` replaces the group MOVE/return with `GOBACK RETURNING MV`. **BASE and HEAD both return `(program 1.1.0 (con data (I 42)))`, with byte-identical UPLC at def/O0/b0.** Thus the failure is a lost refusal of an actual Data source, not an inference from the declaration. Early GOBACK also ensures the witness does not depend on trying to increment a Data-valued counter afterward.

Evidence: `arm-audit/extra-matrix.jsonl`, `arm-audit/extra-out/`. The demonstrated case is VARYING; I do not claim a separate SEARCH reproducer merely because SEARCH shares this arm.

# Nonblocking notes

## N1. Array reads and the two new repair pins are justified

The nominal PIC does not make an OCCURS read native. `src/cps/transform_perf.ml:41-62,124-140` initializes supported WS arrays as `List Data`, wrapping integer elements with `iData` and bytestring elements with `bData`. `lower_flat_occurs_element_from` at `src/cps/transform_expr.ml:11508-11645` returns `headList` without unwrapping the element. The MAP lookup arm likewise returns raw `sndPair` Data (`:10144-10149,10172-10182`); direct/nested LINKAGE traversal also returns Data fields.

New bare and qualified PIC 9/PIC X probes (`new/probes/array-{int,bytes}{,-qualified}.cabol`) all compile in all modes: BASE faults with `Expected integer constant`; HEAD returns integer 1. These **12 pairs** support the raw-store decision. They are proven ITEM B repairs, including the PIC 9 case: the source operand is Data containing an integer, not a native integer write that must retain BASE's erroneous wrapper.

The existing r5 probes `occurs-element-bytes` and `occurs-picx-numeric-init` similarly change BASE exit 6 to HEAD value 1. Independent links against BASE and HEAD libraries verify that the new HEAD-only pins are justified. The pins are not misrepresented as BASE artifacts in their cell comments.

Two old both-fault programs still have changed bytes at all modes: `write-edges/occurs-picx-fn-numeric` faults `Expected bytestring constant` on both; `binding/subscript-map-shadow` faults `Expected list constant` on both. These are explicitly counted as differences, not successful repairs. The invalid shadowed array faults before a successful element read; it is not evidence of a successfully returned native array element.

## N2. Evidence labels and setup limits

The generic `check_accept_hash` assertion label at `test/reg_CBL85_move_data_to_group.ml:213` still says `UPLC md5 (BASE byte identity)` for the two intentionally HEAD-only pins. Their comments and independently checked provenance are correct; the label is misleading but does not weaken the assertion.

The author's bytes-matrix summary says “same 36 documented repair pairs.” The actual separate 60-row bytes matrix contains **15** repair pairs; the **36** count belongs to the r3 matrix. The underlying JSON/artifacts agree with the fresh executions; the precise table below supersedes that wording.

The r3 matrix includes pluc exit-2 failures, including the O0 SCRIPT-PARAMETERS artifact's `Unknown data constructor: i`. Several write-edge probes reject unsupported BY REFERENCE syntax or numeric-to-PIC-X validation. These results establish preservation of failures, not successful runtime behavior. Two initial new HEAD-LIST/TAIL-LIST probes likewise fault on BASE because of their input construction; subsequent valid LINKAGE-list witnesses independently establish the result representation.

# What I verified

## 1. All earlier probe sets at def/O0/b0

`all-old.py` sequentially ran the r3 matrix, r4 extras, and r5 binding/write-edges/bytes matrices: **531 BASE/HEAD pairs**. Sources are the original earlier probes; the output roots alone were redirected. Each compile/evaluator subprocess has a 120-second outer bound; pluc additionally receives `--timeout 60`.

| Set | Pairs | Identical bytes, successful value | Identical bytes, evaluator failure | Both refuse | HEAD CBL-85 difference | Proven repair | Other byte/fault difference |
|---|---:|---:|---:|---:|---:|---:|---:|
| r3, 115 probes | 345 | 206 | 30 | 22 | 45 | 36 | 6 |
| r4 extras, 10 probes | 30 | 30 | 0 | 0 | 0 | 0 | 0 |
| r5 binding, 13 probes | 39 | 21 | 0 | 15 | 0 | 0 | 3 |
| r5 write-edges, 19 probes | 57 | 3 | 15 | 27 | 0 | 9 | 3 |
| r5 bytes, 20 probes | 60 | 18 | 6 | 21 | 0 | 15 | 0 |

All BASE-working programs **in these earlier sets** retain BASE's values and bytes except the authorized Data-to-group refusals. The new B1 probes show why that statement cannot be generalized to all programs. The 30 identical r3 evaluator failures comprise 27 exit-6 faults and three exit-2 failures.

Every differing name in these earlier sets is listed here; each occurs at all three modes:

- **r3 CBL-85 refusals (45):** `a-fn-bdata-pasted`, `a-fn-constr-pasted`, `a-fn-head-pasted`, `a-fn-idata-pasted`, `a-scriptparam-pasted`, `q2-current-utxo`, `q2-current-utxo-shared-r2`, `q2-fn-list`, `q2-fn-tail`, `q2-map`, `q2-map-shared-r2`, `q2-sel`, `q2-sel-shared`, `q2-utxo`, `q2-utxo-shared-r2`.
- **r3 repairs (36):** `q3-bytes-compare`, `q3-bytes-compare-neg`, `q3-bytes-dataequals`, `q3-bytes-dataequals-direct`, `q3-bytes-shared`, `q3-bytes-shared-readafter`, `q3-bytes-to-picx`, `q3-data-to-pic9`, `q3-fnbytes`, `q3-loop-dyn`, `q3-mixed`, `q3-picx-compare`.
- **r3 other differences (6):** `q3-bytes-compare-int-twin`, `q3-bytes-fn-arg`: both exit 6; BASE `Expected integer constant`, HEAD `unIData((B #616263)) failed: expected I (integer), got major type 2 (bytestring)`. These are the existing N2 fault relocations, not successful values.
- **binding other differences (3):** `subscript-map-shadow`, same exit-6 list fault, changed bytes.
- **write-edge repairs (9):** `occurs-element-bytes`, `occurs-picx-numeric-init`, `string-target`.
- **write-edge other differences (3):** `occurs-picx-fn-numeric`, same exit-6 bytestring fault, changed bytes.
- **bytes repairs (15):** `bytes-copy`, `bytes-function`, `bytes-literal`, `corr-bytes`, `shared-bytes`.

No additional difference in these 531 pairs was found. All compile/hash/eval/value fields match the author's r6 rows after normalizing the artifact filename embedded in the one SCRIPT-PARAMETERS parse error. See `matrix-validation.txt`; matrices/artifacts are `matrix_r5.jsonl` and `out_r5/` (the copied driver's historical filenames), `extra-matrix.jsonl` and `extra-out/`, plus each of `binding/`, `write-edges/`, `bytes/`.

The old r5 B1 raw-Data accumulator cases now refuse identically to BASE. Old B2 native counters and B3 qualified MAP-fallback examples now return BASE's values with identical bytes. The new failures distinguish raw-Data storage from native storage, and original counter bindings from counter reassignments.

## 2. Arm-by-arm comparison against actual reads

| Classifier arm | Actual read / evidence | Assessment |
|---|---|---|
| `B_counter` / `B_search`, `:8145-8146` | VARYING installs native counter parameters, but subsequent MOVE binds another value without removing this fact. | **Unsound: B2.** Nested unwritten counter shadows are correct; reassignment is not covered. |
| `R_override` + MAP iteration, `:8149-8153` | `lane34_binder_kind` checks live MAP facts and writes/rebinding at `:7989-8003`; MAP lowering unwraps INTEGER/BYTESTRING and binds DATA raw (`transform_perform.ml:3855-3893`). | No new mismatch established. New nested shadow probes pass. |
| `H_ws_item`, `:8156` | `transform_identifier :9966` reads the accumulator variable; initialization and writes determine its representation. | **Unsound: B1.** DATA is a declaration, not a wrapper. |
| `H_alias`, `:8157-8158` | Holding provenance comes from `override_holding_of :1633-1683`; whole aliases carry base storage, partial windows originate in numeric extraction. | Recursing on whole base is structurally appropriate but inherits B1. Partial-window direct/loop controls preserve BASE; no separate new failure established. |
| `H_linkage_item`, `:8159-8162` | Resolved/cached LINKAGE DATA leaf holds the raw field-chain result; `lane37_linkage_leaf_of_decl` follows that provenance. | No new mismatch established for DATA leaves. Other leaves stay conservatively Unknown. |
| `H_other`, `:8163` | Arbitrary override variable, including unproved pattern/storage layers. | Unknown is appropriate; old compatibility probes retain BASE behavior. |
| `R_select`, `:8164` | Actual read returns the SELECT variable (`:9991-9994`); live SELECT facts track writes/rebinding, and SELECT values/TxOutRef are Data. | No new mismatch established. |
| `R_script_param`, `:8165` | Leading lambda is applied to raw deployment Data (`:9980-9986`). | ReprData agrees; prior matrix covers refusal and existing parse limitation. |
| `R_redefines`, `:8166-8169` | Actual read recursively reads the base (`:9967-9972`) or calls numeric extraction (`:147-185`). | Whole recursion inherits any base classification defect; successful partial extraction is native integer. |
| `R_linkage`, `:8170-8173` | `field_access_from_result` returns the resolved raw Data field (`:9987-9990`). | DATA leaf claim agrees. Non-DATA leaves are conservatively Unknown, not a false native claim. |
| `R_ws`, `:8174` | Variable read unchanged (`:9995-9997`), with native scalar initialization and arbitrary supported writes. | **Unsound: B1.** |
| `R_unknown` CURRENT-SPENDING-UTXO, `:8175-8190` | Spending preamble binds the raw ScriptInfo TxOutRef (`transform.ml:9907`); ordinary MOVE sees writes, so the drop guard is relevant. | Purpose/declaration/write guards agree for reviewed paths; old CURRENT probes pass. |
| `D_linkage_qual`, `:8197-8199` | Qualified resolved field chain (`:10208-10220` and corresponding multi-qualifier branch). | DATA claim agrees for resolved DATA leaf. |
| `D_ws_qual`, `:8200` | Reads the qualified WS binding (`:10221-10248`), not a conversion. | **Unsound: B1 qualified reproducer.** |
| Qualified `D_bare`, `:8201-8205` | Actual qualified fallback calls `transform_identifier` on the bare field (`:10263-10269`, multi-qualifier equivalent). | Correct delegation; original B3 and new nested qualified shadows pass. Inherits bare-read defects. |
| Qualified fault arms, `:8206` | Actual read raises its existing located error. | Unknown preserves diagnostics. |
| Array forms, `:8207-8211` | MAP values, flat WS/LINKAGE elements and nested/direct Data fields return Data without element unwrap. | Supported by code and new PIC 9/PIC X, bare/qualified runtime probes; see N1. Faulting fake arrays are not native-element witnesses. |
| Literal/integer, `:8212-8213` | Explicit `VByteString` / `VInt` at `:10042-10048`. | Agree. |
| Bool, `:8214` | Explicit `VBool`; no Data/Int/Bytes claim. | Unknown preserves the old wrapper/fault behavior. |
| FUNCTION, `:8215-8223` | Inspected result-kind mapping against lowering. I-DATA/B-DATA/CONSTR-DATA/LIST-DATA construct Data; HEAD-LIST returns a Data element; TAIL-LIST rewraps the native tail with `PListData` (`:11074-11097`). Native bytes/int function paths match their declared result categories. | No new mismatch established. Valid HEAD/TAIL return witnesses confirm raw Data, including the often-suspect TAIL-LIST case. |

This is a read-path audit with discriminating runtime probes, not a proof that all future writes preserve these facts. The two demonstrated contradictions are enough to reject the classifier's universal representation claims.

## 3. New probes and coverage

Added only scratch probes, no compiler/test-source fixes. `new/extra-matrix.jsonl` contains **30 pairs**: the six B1 programs (18 regressions), and four PIC 9/PIC X array programs (12 repairs). `arm-audit/extra-matrix.jsonl` and `extra-matrix-function-linkage.jsonl` contain **57 further pairs**:

- Counter rebound to Data: three lost refusals, plus three byte-identical raw-Data return witnesses.
- Six nested MAP/VARYING shadow programs: outer INTEGER/BYTESTRING/DATA MAP values, bare/qualified fallback reads, all **18 pairs** return integer 1 with identical bytes.
- Direct and loop partial REDEFINES windows: **six pairs** byte-identical. Direct returns 1; loop returns 9 on both, preserving its existing behavior rather than proving the intended alias update.
- I-DATA/B-DATA/LIST-DATA group sources correctly refuse on HEAD. Initial HEAD-LIST/TAIL-LIST inputs fault on BASE; these are retained as failures, not representation witnesses.
- Four valid LINKAGE-list HEAD/TAIL programs: **12 pairs**. Return witnesses give raw `I 42` / `List []` identically; group variants change BASE value 7 to the required HEAD CBL-85 refusal.

Total new evidence: **87 pairs**. Every BASE-success difference among them is either B1/B2 or an explicitly identified Data-to-group refusal. The array successes repair BASE faults. Original and qualified LINKAGE/SELECT/script-parameter/current-builtin paths are also exercised by the rerun earlier matrix; not every internal holding category has an independently instrumented reachability trace.

## 4. Removed code and retained bytes helper

The executable `decl_is_active_binding`, rule-(a)/(b)/(c) disjunction, and `PUnBData`-keyed array-wrap arm are removed. Remaining mentions are explanatory comments. `div_is_group_or_table` is also removed. The public representation type/interface is added; no second lowering path is introduced.

`lane76_ws_picx_holds_bytes` remains at `src/cps/transform_expr.ml:6978-7001`, consumed at `src/cps/transform.ml:2652`. It does not merely trust PIC X: it requires WS resolution plus a surviving bytes storage proof, rejects override/SELECT/pattern bindings, and CALL RETURNING destroys the proof. The prior write-edge and bytes probes, plus the r4 CALL/MAP integer cases, establish no new BASE-success fault from this helper. The new counter arm takes priority over its result, avoiding a stale PIC-X wrapper for an ordinary native counter.

Keeping this proof for approved PIC-X ITEM B repairs is sound in the reviewed cases. Strictly, the surrounding comment “ReprUnknown is BASE byte-for-byte” needs qualification: this helper supplies an additional positive bytes proof and deliberately changes BASE's `iData` to `bData` for those repairs. It is not evidence that an actually unproved source may use `bData`. This terminology issue does not explain or excuse B1/B2.

## 5. Seven new cells and assertion strength

All **225 old registrations and pre-r6 test function definitions are byte-identical**. Seven registrations/functions were added; their source literals exactly match the cited r5 probes. No existing assertion was weakened.

Independent scratch links used the actual committed functions against immutable BASE libraries and freshly built HEAD libraries, following the suite's transform/backend path. HEAD's seven original new cells pass **7/7**. BASE passes **7/7** using the five compatible cells and exact historical fault assertions for the two repaired cells. This independently establishes pin provenance rather than trusting the author's generator.

- B1 accumulator refusal matches BASE.
- B2/B3 value 1 and BASE-identical md5s: `a831cadc870112bfaa6da42b5a4cd53d`, `5236f98d7f73c0d2bb48e075d20bae6d`.
- N1 repairs: BASE exit 6, `Expected integer constant`; HEAD value 1 with pins `013ded90ba265229322eb82d5f4f4463`, `25e824d6b78b03b15dccb3c27503178f`.
- N1 fault twins retain exact exit 6 and bytestring/list diagnostic heads; their changed bytes are reported above.

These are suite-path pins, not CLI-default hashes. Evidence: `cells-sweep/pin-results.json`, linked scratch harnesses, logs and retained BASE/HEAD artifacts. The independent full HEAD CBL-85 executable also passes **232/232**.

## 6. Sweep audit and fresh spot check

The stored r6 sweep was independently audited: exactly **799 tracked `.cabol` files**, **1,598 unique file/mode rows**, **SAME 1,315 / BOTHFAIL 283 / DIFF 0**. Every SAME artifact pair is byte-identical; every BOTHFAIL pair has identical status and diagnostic; every stored log matches its row. CU-229 default is the sole retried row, with successful identical retry artifacts. This is an evidence audit, not an inference from reported totals.

Independently recompiled the same 24-source sample used in r5 at def/b0: **48 pairs, SAME 40 / BOTHFAIL 8 / DIFF 0 / MIXED 0 / INCONCLUSIVE 0**. Every failure status/diagnostic pair matches. CU-132 and CU-229 both freshly compile byte-identically at default; b0 identically refuses `PERFORM EXECUTE-OPTION` and `PERFORM INIT-NULLS`, respectively. Command: `timeout 1200 python3 R/cells-sweep/sweep.py`; each compiler bounded to 120 seconds, CU-229 to 280 seconds. Evidence: `cells-sweep/sweep-results.json`, `sweep-out/`, `stored-evidence-audit.txt` and `REPORT.md`. This was not a fresh full 799-file sweep or an execution of every contract; Midnight setup failures remain setup limitations.

## 7. Commands, boundaries and remaining diff

Read the r5 review/probes, r6 controller order, author report/evidence, all four changed files, and the affected resolution, initialization, assignment, loop, alias, function and array paths. No additional blocking finding beyond B1/B2 was established.

Independent commands/outcomes (`R = T/datagroup/review-r6/`):

- `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 @install` — exit 0, `build.log`.
- `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 test/reg_CBL85_move_data_to_group.exe test/reg_WOB_occurs_index.exe test/reg_CBL58_perform_occurs_capture.exe test/reg_CBL67_mixed_comparison.exe test/reg_CBL67_binder_select_data.exe test/reg_CBL67_bool_utxo_compare.exe test/cps/test_located_cps.exe` — exit 0, `test-build.log`.
- `timeout 1200 python3 R/focused.py` — sequential direct executables, scratch TMPDIR, required CLI and exact pluc; CBL-85 **232/232**, WOB **25/25**, CBL-58 **47/47**, CBL-67 mixed **14/14**, binder/SELECT **85/85**, Bool/UTXO **25/25**, located CPS **45/45**; all exit 0, `focused.log` and individual logs. Each executable bounded to 300 seconds.
- `timeout 2400 python3 R/all-old.py` — all five drivers exit 0, **531 pairs**. Per-compile bound 120 seconds, pluc timeout 60 seconds.
- `timeout 600 python3 R/new/matrix.py` — exit 0, **30 pairs**, final supported CALL probe included. Arm-audit drivers add **57 pairs** with the same compile/evaluation bounds.
- Scratch BASE/HEAD pin links bounded at 120 seconds; direct sequential pin executables bounded at 600 seconds — **7/7 each**.
- `git diff --check c8cfa308f cb8106e58` — exit 0. Worktree and BASE status checked clean; HEAD unchanged.

No compiler fix, source-test edit, full `dune test`, BASE rebuild, push, stash operation, or unrelated-process signal was performed. Scratch and this verdict are confined to `T/datagroup/review-r6/`. The author's golden/source-map/register-number gates are not claimed as independent reruns. The sweep checks bytes and compiler outcomes, not all contracts' runtime semantics. Passing old tests and the sweep do not cover the demonstrated new counterexamples.

Final verdict: **REVISE**.
