Reviewer: codex gpt-6-astra, lane 76 review r4 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The CALL-name proof is fully deleted, and every r3 counterexample is repaired.
The requested 115-probe matrix has no unexpected differences. Nevertheless,
two additional BASE-working integer DATA-table writes fail on HEAD: an integer
CALL result in a PIC X name is wrapped with bData, and an INTEGER MAP binder
shadowing a USAGE DATA declaration is stored raw. Both violate the required
integer-write preservation. They are inherited lane-76 ITEM B defects, not
new defects introduced by the round-4 deletion; the integrated lane still
cannot be accepted against BASE.

Reviewed `family/data-group-20261111`, HEAD `1304b28fcd00a697b946302a6799517b137e43e3`,
round-4 diff `e26ab6f89..1304b28fc`, against BASE `af229f6837bc112259f0257159cc48f8fce26b92`.
The supplied clean `T/datagroup/r3/base-wt` was reused without modification.
`def` means default; `O0` means `-O 0`; `b0` means
`CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. All new findings below were independently
reproduced at all three settings. All evaluator runs use exactly
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
Relative evidence paths refer to this review directory; source locations refer
to HEAD. The header retains the requested substitution wording; its last date
is the local review date.

# BLOCKING findings

## B1. A native integer CALL result in PIC X is changed from iData to bData

**Locations:** `src/cps/transform.ml:2701-2705` chooses the DATA-table wrapper
from `cbl77_dispatch_pic`; `:2709` uses that wrapper even when the source is
not proven Data. `src/cps/transform.ml:5873-5876` binds `data-equals`'s result
as native `VInt 1/0`, without converting it to the RETURNING name's PIC.

Minimal executable probe `probes/minimal-call-int-picx.cabol`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCIC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 MV PIC X(3).
       01 WT USAGE DATA OCCURS 3 TIMES.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO WT(2).
           IF WT(2) = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
```

Datum: `Constr 0 [Map [(B #6b, Constr 3 [I 200])]]`, wrapped in the Spending
context constructed in `extra-matrix.py`.

| Result | BASE | HEAD |
|---|---|---|
| Compile, def/O0/b0 | Exit 0 | Exit 0 |
| pluc, def/O0/b0 | Exit 0, `(program 1.1.0 (con integer 1))` | Exit 6, `Type mismatch: Expected bytestring constant` |
| UPLC | iData wraps native integer 1 | bData wraps native integer 1; different bytes |

At the MOVE, MV is neither a declared DATA item, an active Data/Utxo binder,
nor a direct Data FUNCTION/builtin expression. Removing the CALL-name proof
correctly leaves `src_is_data_value=false`, but does not preserve BASE's
store. The fallback mistakes the PIC declaration for the CALL result's actual
representation. This is an integer write and a CALL-written PIC name, both
explicitly required to preserve BASE bytes and behavior.

`minimal-call-int-picx-shared` performs this body twice through M: BASE returns
1 and HEAD has the same fault, including b0. Changing only MV's declaration to
PIC 9 (`minimal-call-int-picx-pic9`) yields value 1 and byte-identical UPLC at
all three settings. `picx-int-call-element` also reproduces with an earlier
Data CALL, and `picx-int-map-element` reproduces with a native INTEGER MAP
binding shadowing PIC X. Those are the same wrapper-selection defect.

**Provenance:** `git blame` assigns the PIC-based PBData selection and its
DATA-table consumer to `b07d4c6d2` (round-1 ITEM B). BASE's corresponding
`transform.ml:2578-2583` uses the destination element wrapper, falling back
to PIData. This is not the permitted repair of a previously faulting bytes
write: this program previously succeeded. It remains blocking in the
round-4 integrated candidate even though these lines did not change in r4.

## B2. A shadowed DATA declaration overrides an active INTEGER MAP binding

**Locations:** `src/cps/transform.ml:2352-2367` looks up the bare DATA DIVISION
description without rejecting a shadowed WS declaration; `:2473-2476`
unconditionally accepts that description as a Data proof before the active
binder check; `:2707` therefore selects raw storage. Actual MAP binding kinds
are installed at `src/cps/transform_perform.ml:3889-3893`, and INTEGER values
are unwrapped to native integers at `:3973-3987`.

Minimal executable probe `probes/minimal-map-int-data.cabol`:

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
       01 MV USAGE DATA VALUE 0.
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
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO WT(2)
               IF WT(2) = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
```

Datum: `Constr 0 [Map [(B #6b, I 42)]]`, in the same Spending context.

| Result | BASE | HEAD |
|---|---|---|
| Compile, def/O0/b0 | Exit 0 | Exit 0 |
| pluc, def/O0/b0 | Exit 0, `(program 1.1.0 (con integer 1))` | Exit 6, `Type mismatch: in mkCons: element type does not match list element type` |
| UPLC | iData wraps native integer 42 | Native integer 42 inserted directly into List Data; different bytes |

The MOVE reads the loop's native INTEGER binding, not the shadowed WS DATA
binding. The active lane-34 MAP fact is Int (`transform_expr.ml:7960`), so
rule (b) does not prove Data. The independent declaration disjunct nevertheless
forces `src_is_data_value=true`. A DATA declaration for another binding of
the same spelling cannot justify storing this native integer raw. This is a
source-binding/representation error, not a request to reject or redesign
MAP shadowing.

`minimal-map-int-data-shared` reproduces through a twice-performed paragraph,
including b0. Changing only the shadowed WS declaration to PIC 9
(`minimal-map-int-data-pic9`) restores BASE-identical bytes and value 1 in all
three modes. `wsdata-int-map-element` is the larger initial reproducer.

**Provenance:** the declaration lookup predates r4; the new raw-storage
consumer is lane-76 ITEM B, `b07d4c6d2`. BASE wrapped the active integer and
succeeded. This is not an allowed Data-store fix. It also shows why a
correct active binder helper does not establish correctness of the enclosing
OR predicate. I do not claim a new group-refusal regression from this probe;
the demonstrated regression is DATA-table execution.

# Nonblocking notes

## N1. The stored sweep does not substantiate the reported final count

`T/datagroup/r4/sweep-results.json` and `sweep_r4_full.log` actually contain
799 files / 1598 cells: **SAME 1313, BOTHFAIL 283, INCONCLUSIVE 2**,
DIFF 0, MIXED 0. The inconclusive default-mode cells are CU-132 and CU-229;
both sides timed out at 60 seconds. Their expected `sweep-out/148.def.*.uplc`
and `204.def.*.uplc` files are absent. The report says 280-second retries
resolved them, but the supplied sweep evidence retains neither those results
nor the claimed SAME 1315 total. Preserve/reconcile the retry evidence before
quoting that total as verified. I have not rerun these two heavyweight cells
on the contended host.

The supplemental r1 report also says 39 SAME / 15 BOTHFAIL. Both its stored
matrix and my rerun instead have **42 byte-identical successful pairs,
12 identical compile-failure pairs, 33 refusal differences, 12 ITEM B
differences**. The actual compiler statuses and hashes agree; this is a
report-count issue, not another compiler finding.

## N2. Fault relocation is real, but acceptable for the two reported probes

For `q3-bytes-fn-arg` and `q3-bytes-compare-int-twin`, at def/O0/b0:

- BASE tries iData on native bytes during `MOVE "abc" TO WS-T(2)` and exits
  6 with `Type mismatch: Expected integer constant`.
- HEAD correctly stores B #616263 via bData, then later tries unIData on
  that bytes Data. It exits 6 with
  `Type mismatch: unIData((B #616263)) failed: expected I (integer), got major type 2 (bytestring)`.
- The FUNCTION argument path still uses the DATA-element integer fallback;
  the integer comparison twin asks to compare that bytes element numerically.
  Neither program becomes accepted.

All six HEAD UPLC files and evaluator outputs are exactly equal to the
retained r3 HEAD artifacts. The write change originates in round-1 ITEM B
(`b07d4c6d2`, now `transform.ml:2684`), not r4. Thus "pre-existing" is true
relative to r3, but not relative to the lane's BASE: lane 76 relocates the
fault by repairing the write. The read limitation already existed, as
`q3-fn-arg-linkage` independently demonstrates with byte-identical BASE/HEAD
faults, and is recorded in DEBT-CBL85-DATA-ELEM-FUNCTION-ARG.

These six rows are acceptable under the requested reject/fault boundary:
both versions fault, no new acceptance occurs, and the write-side change is
the intended ITEM B behavior. They do not excuse B1/B2, where BASE succeeds.

# What I verified — answers to the eight questions

## 1. Full r3 matrix and every remaining difference

Independently reran **all 115 probes at def/O0/b0: 345 paired cells**, retained
in `matrix_r4.jsonl` and `out_r4/`. Counts:

| Classification | Rows |
|---|---:|
| Both compile, byte-identical UPLC and matching evaluator results | 233 |
| Both fail compilation with identical diagnostics | 22 |
| Permitted rule-(a)/(b)/(c) refusal differences | 45 |
| ITEM B write repairs, BASE faults and HEAD returns 1 | 39 |
| ITEM B fault relocations described in N2 | 6 |

No other difference occurs in this original matrix. Compiler statuses,
UPLC SHA-256s and evaluator results agree with the author's stored matrix;
only output-file paths require normalization (including pluc's O0
SCRIPT-PARAMETERS parse-error path).

The complete 15 refusal probe names (each in three modes) are:
`q2-sel`, `q2-sel-shared`, `q2-utxo`, `q2-map`, `q2-fn-list`, `q2-fn-tail`,
`q2-current-utxo`, `q2-current-utxo-shared-r2`, `q2-utxo-shared-r2`,
`q2-map-shared-r2`, `a-scriptparam-pasted`, `a-fn-bdata-pasted`,
`a-fn-idata-pasted`, `a-fn-constr-pasted`, `a-fn-head-pasted`.
BASE's O0 SCRIPT-PARAMETERS cell still hits pluc's textual parser limitation;
the CONSTR-DATA and HEAD-LIST probes already fault on BASE. They are not
counted as BASE-working successes.

The complete 13 successful ITEM B repair names (each in three modes) are:
`q1-call-rewrite-elem`, `q3-bytes-dataequals`, `q3-bytes-dataequals-direct`,
`q3-bytes-compare`, `q3-bytes-compare-neg`, `q3-bytes-to-picx`,
`q3-picx-compare`, `q3-data-to-pic9`, `q3-bytes-shared`,
`q3-bytes-shared-readafter`, `q3-loop-dyn`, `q3-mixed`, `q3-fnbytes`.
The two remaining differing names are precisely N2's fault relocations.
The CALL-written bytes rewrite in `q1-call-rewrite-elem` is an ITEM B bytes
repair; B1 instead stores an actual native integer and loses BASE success.

All r3 B1/B2/B3 counterexamples now retain BASE bytes and results, including
before-CALL, never-called, conditional PERFORM, shared-before-CALL,
skipped-loop-CALL, MAP/MATCHING shadowing and no-competing-write probes.
All 34 new/extra r3 probes are preserved, including their baseline failures.

Additional independent probes are in `extra-matrix.jsonl` (12 rows) and
`extra-matrix-minimal.jsonl` (18 rows), with UPLC/diagnostics/evaluation in
`extra-out/`. Every unexpected difference outside the requested matrix is
accounted for by B1/B2: these eight names differ in all three modes:
`picx-int-call-element`, `picx-int-call-only-element`,
`picx-int-map-element`, `wsdata-int-map-element`,
`minimal-call-int-picx`, `minimal-call-int-picx-shared`,
`minimal-map-int-data`, `minimal-map-int-data-shared`.
All return 1 on BASE and fault on HEAD as specified above. The two `-pic9`
controls are byte-identical and return 1 in all modes. No additional
unexplained difference was found.

I also reran the 33 r1 probes in three modes (99 rows), beyond the required
115-probe matrix: `matrix_r4_r1.jsonl`, `out_r4_r1/`. Actual counts are in N1;
there are no additional unexpected differences there.

## 2. CALL-name proof deletion and remaining program-wide facts

**Yes, the CALL-name proof is fully gone.** The context field, callee-return
classifier, statement/write walk, proof-set builder, tuple component and
both consumers have been deleted. Remaining mentions of the deleted
identifiers in `src/cps/` are explanatory comments. The CALL arm of the
ordinary storage-write walk is back to BASE's `W_never`
(`transform_expr.ml:6292-6300`). The functional implementation of
`transform_expr.ml` is otherwise identical to BASE apart from tuple
formatting and comments.

`src_is_data_value` (`transform.ml:2472`) and `raw_store` (`:2707`) do not
consult `Utils.is_data_bound`, `lane76_data_mark_live`, a CALL-name set, or
another positive CALL-history mark.

It would be inaccurate to say they consult *no* flow-insensitive information:
`lane34_binder_kind` retains program-wide write spellings and rebind counts
(`transform_expr.ml:7927-7952`) to invalidate binder/SELECT facts;
CURRENT-SPENDING-UTXO uses `lane38_builtin_dropped` (`:8229`); the WS
DATA/BINARY classification has its old storage join (`:7988`). These are
existing conservative checks, not a replacement CALL proof. The Data join
includes native Int/Bytes initial values (`:7187-7200`), so it cannot produce
a spurious all-Data join from a CALL. B2 is instead an unconditional
same-spelling declaration lookup bypassing the active-binding proof.

## 3. Rule (b)/(c) and binding lifetime

I found no independent false Data result from the surviving lane-34 or
FUNCTION-result helpers themselves. The complete MOVE/store decision is
still unsound because of B2, and B1 changes native stores even without a
Data proof.

Verified byte-identical successful controls include sequential INTEGER and
BYTESTRING rebinding (`x-rebind-*`), nested same-name DATA/INTEGER loops
(`new-nested-map{,-shared}`), SELECT names shadowed by INTEGER MAP binds
(`new-q2-sel-rebound{,-shared}`), rewritten SELECT names
(`extra-q2-sel-rewrite`), pure/nested MATCHING and outside-scope WS homonyms,
and shared-paragraph variants. These all keep their BASE values. The UTXO
rewrite/rebind variants are byte-identical but fault on both sides with
`Expected data constant`; they establish no new refusal/byte change, not
successful rewritten-UTXO semantics.

The active helper requires a resolved override plus an innermost MAP fact,
no targeting write and at most one binder occurrence. SELECT facts require
no writes and no binder occurrences. Nested/rebound spellings therefore
lose the proof conservatively. The direct Utxo fallback uses the same
resolution and invalidation; CURRENT-SPENDING-UTXO has the Spending purpose
and no-homonym/no-write checks (`transform_expr.ml:8210-8229`).

The FUNCTION Data result table (`src/validation/type_checker.ml:497-508`)
matches lowering: I-DATA/B-DATA construct Data; LIST-DATA and CONSTR-DATA
construct Data; HEAD-LIST selects from unListData; TAIL-LIST rewraps its
result with listData (`transform_expr.ml:10828-10916`). Wrong arguments can
fault, but these successful results are Data. No FUNCTION name history is
involved. CURRENT-POLICY-ID and LENGTH-BYTESTRING controls keep BASE bytes.

All 54 HEAD CBL-85 results in the required matrix match the exact message
and the MOVE token's filename/line/column (`diagnostic-validation.txt`).
This includes existing BASE refusals; it is not a count of new refusals.

## 4. Six fault-relocation rows

Answered in N2: all six are independently reproduced, byte-identical to r3
HEAD, caused by round-1 ITEM B's write repair, and acceptable as continuing
faults. They are not a round-4 regression or a newly accepted transaction.

## 5. Six converted cells, 34 additions and md5 pins

The six conversions now assert BASE values and hashes:

| Cell (`test/` file location) | Value |
|---|---:|
| `test_call_data_to_group`, `:961` | 0 |
| `test_call_data_to_group_shared_b0`, `:1008` | 0 |
| `test_r1_call_pasted`, `:1503` | 7 |
| `test_r1_call_shared`, `:1551` | 7 |
| `test_r2_q2_call`, `:3719` | 7 |
| `test_r2_q2_call_shared_r2`, `:3810` | 7 |

Locations above are in `test/reg_CBL85_move_data_to_group.ml`. All 34 added
source literals exactly match the corresponding r3 probe files. There are
26 hash+value cells, four runtime-fault cells, three exact transform-diagnostic
cells and one exact parser-diagnostic cell (`cell-validation.txt`). Refusal
cells for rules (a)/(b)/(c) were retained. I found no assertion weakened
beyond the ruling: the older unasserted byte-identity comments were honestly
changed to value-only descriptions; their value assertions remain.

**The pins are meaningful and independently verified.** The suite transforms
with optimization `None` (`:74`), which keeps all D2 checks
(`transform.ml:11030-11049`), then runs the backend with `Opt.default`.
The CLI passes its effective optimization to the transform. These can produce
different bytes; a suite hash is not a CLI hash.

To verify provenance without trusting the author's repinning, I extracted
all 32 hash+value cells (26 new + six converted), kept their committed source,
helper, md5 and value assertions, and linked that scratch test program
against the supplied BASE's installed libraries using `ocamlfind ocamlopt`.
**32/32 pass on BASE** (`base-pin-tests.log`), while the full HEAD suite
passes **215/215**. No BASE file was edited. Thus the committed pins match
BASE at the compilation path they actually test, and HEAD matches those
pins. The independent CLI matrix supplies the separate CLI-level check.
MD5 is being used as a deterministic regression checksum, not as an
adversarial integrity or security primitive.

The suite's fault helper checks nonzero exit and the fault substring; it does
not pin exact exit code/full stderr. The independent matrices record those.
The passing tests do not cover B1/B2's declaration/active-value combinations.

## 6. DEBT-CBL85-MARK-FLOW-LENIENCY

The rewritten section (`lode/DEBT.md:3166` onward) lists the three requested
categories: CALL RETURNING names declared PIC or undeclared; pure MATCHING
arm binds into groups; PIC names with other writes. The contradictory
positive CALL-proof / cross-paragraph wording is removed.

Its cited group-MOVE examples are silent no-ops on BASE and remain
byte-identical: `new-call-no-competing` observes unchanged GA/GB and returns
1; `new-callee-map-undeclared` returns 7; `extra-nested-match` observes
unchanged group members and returns 1; `q1-call-rewrite` returns 7;
`x-leniency-call` observes unchanged GA/GB and returns 1. This matches the
requested lenient **group-MOVE** forms. It is not evidence for the universal
DATA-table preservation claim: B1 disproves that claim for a CALL-written
PIC X name. B2 likewise prevents accepting the global “proven at the MOVE”
claim without correcting the shadowed-declaration case.

## 7. Sweep spot check

Independently recompiled 22 tracked sources at def and b0: **38 SAME,
6 BOTHFAIL, 0 DIFF, 0 MIXED, 0 INCONCLUSIVE** (`sweep-files.txt`,
`sweep-results.json`, `sweep.log`, `sweep-out/`). The sample covers examples,
corpus contracts, contract tests, golden/Midnight and shared-paragraph cases.
Both-failure exit codes and diagnostics match exactly: CU-230 b0 and CU-018
b0 (PERFORM restrictions), CU-085 def/b0 (CBL-67), and Midnight def/b0
(runtime environment unavailable). The last two are setup limitations,
not runtime-correctness evidence.

I also checked that the author's 283 stored BOTHFAIL cells have identical
statuses/diagnostics. N1 records the unsupported retry/count claim. This was
a byte-comparison spot check, not a fresh 799-file execution census.

## 8. Remaining round-4 diff and verification limits

Read all seven changed files, relevant lowering/helper callers, the r3
review and probes, r4 controller order, author report, cell generator,
stored matrices and sweep. The deletion and test conversions implement the
controller's specific CALL-proof ruling. I found no additional blocker
introduced by the r4 textual diff. B1/B2 are nevertheless consequential
regressions of this lane against the specified BASE, and cannot be waived
as unrelated existing defects or expected ITEM B repairs.

Commands/outcomes (paths abbreviated by this directory as R):

- `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 @install`
  — exit 0, `build.log`.
- Same bounded, cache-disabled `dune build -j 1` for
  `test/reg_CBL85_move_data_to_group.exe`, `test/reg_WOB_occurs_index.exe`,
  `test/reg_CBL58_perform_occurs_capture.exe`,
  `test/reg_CBL67_mixed_comparison.exe`,
  `test/reg_CBL67_binder_select_data.exe`,
  `test/reg_CBL67_bool_utxo_compare.exe`, `test/cps/test_located_cps.exe`
  — exit 0, `test-build.log`.
- Direct sequential runs via `timeout 1200 python3 R/focused.py`, with
  scratch TMPDIR, required CLI driver and exact pluc on PATH:
  CBL-85 **215/215**, WOB **25/25**, CBL-58 **47/47**, CBL-67 mixed
  **14/14**, binder/SELECT **85/85**, Bool/UTXO **25/25**, located CPS
  **45/45**. All exit 0 (`focused.log` and individual logs).
- `timeout 1200 python3 R/matrix.py` — 345 paired cells, exit 0;
  `timeout 600 python3 R/matrix-r1.py` — 99 paired cells, exit 0;
  `timeout 300 python3 R/extra-matrix.py` and its `minimal` filtered run
  — retained 30 additional paired cells. Per-process compiler timeout 120s;
  pluc `--timeout 60`.
- `timeout 600 python3 R/sweep.py` — 44 paired cells, exit 0.
- `timeout 150 direnv exec . python3 R/build_pins.py` — links scratch
  tests against BASE's existing libraries, exit 0; direct sequential
  `R/base_pin_tests.exe` with scratch TMPDIR — 32/32, exit 0. Initial
  linking attempt replaced rather than prepended OCAMLPATH and could not
  locate ounit2; the corrected script preserves the existing search path.
- `git diff --check e26ab6f89 1304b28fc` — exit 0. HEAD and BASE Git status
  were clean before the review; HEAD remains clean. BASE was not rebuilt or
  modified. No full `dune test`, new full golden/source-map/register gate,
  push, stash operation, source fix, or alternate evaluator was run.

Only scratch review material was written, under `T/datagroup/review-r4/`.
The author's other reported gates are not claimed as independent executions.

Final verdict: **REVISE**.
