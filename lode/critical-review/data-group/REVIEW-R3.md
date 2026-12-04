Reviewer: codex gpt-6-astra, lane 76 review r3 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

R2's specific B1–B3 regressions are fixed, but their replacement is another
program-wide name mark. It falsely refuses native values and corrupts valid
integer writes into DATA tables. It also contradicts the controller's explicit
leniency for PIC names written by earlier CALLs. The 181-test suite passes and
misses the new regressions; some CALL refusal expectations encode the wrong
round-3 contract.

Reviewed branch `family/data-group-20261111`, HEAD
`fab146b68a06dbc2bbaa8eb0bee9ccd9b3d0216b`, round-3 diff
`17a4edfa4..fab146b68`, against a fresh build of BASE `af229f683`.
`def` = default, `O0` = `-O 0`, `b0` =
`CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Unless stated otherwise, every probe
result below was independently reproduced at **all three settings**.
Paths to probes/logs are relative to this review directory; `src/`, `test/`
and `lode/` paths refer to HEAD. All runtime results use exactly
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
The header preserves the requested substitution wording; its final date is
the local review date.

# BLOCKING findings

## B1. A CALL anywhere proves a name Data before the CALL, or when it never runs

**Locations:** `src/cps/transform_expr.ml:7238` (CALL observation),
`:7269` (PERFORM edges ignored), `:7309` (all paragraphs flattened and
classified with `cond=false`), `:7328` (all-writes conjunction);
`src/cps/transform.ml:2498` (membership accepted at every identifier MOVE),
`:2713` (same proof enables raw DATA-table storage).

`lane76_data_call_names` is a flow-insensitive mark in substance. A callee's
Data result type proves the CALL's result, not an earlier read of its
RETURNING variable. The new walk neither establishes execution/dominance nor
accounts for the native initializer. Flattening every paragraph as a top-level
body also treats an unperformed or conditionally performed paragraph's CALL
as unconditional. The program below fails without any branch or PERFORM.

Minimal executable probe `probes/new-before-call.cabol`:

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
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 42.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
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
           MOVE MV TO GD.
           IF MV = 42 AND GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
```

Datum: `Constr 0 [Map [(B #6b, Constr 3 [I 200])]]`, wrapped in the Spending
context in `matrix.py`.

- **BASE:** compiles; pluc returns `(program 1.1.0 (con integer 1))`.
  This observes `MV = 42` at the MOVE and unchanged group members.
- **HEAD:** refuses at **26:12**, exit 1, with
  `[CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.`
- **DATA-table twin**, `new-before-call-element`: adds
  `01 WT USAGE DATA OCCURS 3 TIMES.`, changes the MOVE to
  `MOVE MV TO WT(2)`, and checks `WT(2) = 42`. BASE returns 1; HEAD emits
  different UPLC and pluc exits **6** with
  `Type mismatch: in mkCons: element type does not match list element type`.
  The false proof inserts a native integer into List Data without iData.

Additional successful BASE reproducers, all returning 1:

| Probe | Executed path | HEAD result |
|---|---|---|
| `new-never-called` | CALL exists only after GOBACK in `DEAD-CALL`, never performed | CBL-85 at 26:12 |
| `new-conditional-perform` | `IF K = 1 PERFORM C`, with K initially 0; C contains the CALL | CBL-85 at 27:12 |
| `new-shared-before-call` | M is performed twice before the CALL; M reads MV | CBL-85 at 31:12, including b0 |
| `new-loop-skipped-call` | Second loop iteration moves initial MV; the condition performing C is never true | CBL-85 at 30:20 |

The first three also have `-element` twins: BASE returns 1, HEAD's bytes differ
and pluc gives the same mkCons fault at def/O0/b0. Thus this is both a refusal
regression and an on-chain execution regression. The syntactically nested
CALL in the original `x-call-conditional` is now safe; moving that CALL into
a paragraph reached by the same conditional reintroduces the defect.

`lode/DEBT.md:3193` describes this exact order blindness as "lenient". It
actually **fires** the proof. It cannot be accepted as a leniency gap.

## B2. A CALL's name proof bypasses the active MAP/MATCHING binding

**Locations:** `src/cps/transform_expr.ml:7141` explicitly discards binder
installs; `:7253` traverses MAP bodies without recording key/value binds;
`:7279` ignores MATCHING arm binds. `src/cps/transform.ml:2498` then ORs in
the CALL proof without requiring the resolved binding to be that CALL's
binding, even when `lane34_binder_kind` supplies no Data proof.

Minimal executable probe `probes/new-call-shadow-map.cabol`:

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
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3) VALUE 0.
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX.
          10 FILLER PIC X.
       05 RDM.
          10 FILLER PIC X.
       05 SCRIPT-INFO.
          10 DATUM.
             15 MD2 MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           PERFORM VARYING KI, MV IN MI
               MOVE MV TO GD
               IF MV = 42 MOVE 1 TO L ELSE MOVE 9 TO L END-IF
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
```

Datum: `Constr 0 [Map [(B #6b, Constr 3 [I 200])], Map [(B #6b, I 42)]]`.

- **BASE:** compiles and returns 1. The active MV is the integer 42 from MI.
- **HEAD:** refuses at **29:16**, CBL-85, exit 1.
- `new-call-shadow-map-shared` puts the loop in M and performs M twice:
  BASE returns 1; HEAD refuses at **33:16**, including b0.
- `new-call-shadow-map-element` stores MV into `WT(2)` and checks it against
  42. BASE returns 1. HEAD emits different UPLC and faults with the same
  mkCons mismatch, exit 6, at def/O0/b0.
- `new-call-shadow-match` uses a PIC 9 MV in
  `EVALUATE MATCHING MM WHEN CONSTR 0 (MV) ...`. Its arm unwraps I 42 into
  a native integer (`transform.ml:7918`), but HEAD refuses the group MOVE
  at **30:20**. BASE returns 1 at all three settings.

The comment that in-region reads are governed by lane-34 is false: the
independent CALL-name disjunct overrides that analysis. Ignoring a shadow
because it does not modify the *post-scope* value does not justify a proof
*inside* the shadow's scope.

## B3. Even an executed Data CALL into a PIC name must remain lenient under the ruling

**Locations:** `src/cps/transform.ml:2447` and `:2498`,
`src/cps/transform_context.ml:447`, `lode/DEBT.md:3174`,
`test/reg_CBL85_move_data_to_group.ml:902,915,1371,1408,3566,3646`.

This is a contract violation independent of B1/B2's unsoundness. The r3 order
expressly says that a PIC-declared name written earlier by CALL RETURNING Data
keeps BASE behavior. It does not condition that carveout on a competing write.
The author substituted "every write is an unconditional Data CALL" for the
required direct-expression proof, and narrowed the accepted leniency.

Minimal executable probe `probes/new-call-no-competing.cabol`:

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
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3).
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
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
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE MV TO GD.
           IF GA = 0 AND GB = "abc"
               MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT Q2CALL.
```

Same datum as B1. **BASE returns 1**, observing that the group MOVE is a silent
no-op. **HEAD refuses at 27:12**, CBL-85, at def/O0/b0. The source at that MOVE
is a PIC identifier, not a direct Data expression or an active proven binder.
`q2-call` and `q2-call-shared-r2` likewise return 7 on BASE and are refused by
HEAD. The undeclared-map and `data-constr-field-data` variants reproduce this
contract violation too (`new-callee-map-undeclared`: BASE 7;
`new-callee-constr-data`: BASE 1; HEAD CBL-85 at 27:12).

The CALL-returning-PIC refusal cells cited above must follow the r3 ruling.
Their current passing result is not evidence of compliance. Replacing this
registry with more elaborate dominance checks would still not implement the
explicit PIC-name carveout; the requested change was to remove this form of
name-history proof from both consumers.

# Nonblocking notes

## N1. Pure MATCHING refusal cells were correctly converted

`lane34_binder_kind` (`transform_expr.ml:8173`) has an active MAP override
case, a SELECT case, and declaration/storage cases. It has no pure MATCHING
arm-bind Data case. `transform.ml:7931` installs `pattern_binders`, not a
MAP fact on `lane34_binder_stack`. The raw Data mark installed during arm
lowering is exactly the proof the controller removed.

Therefore `test_match_data_to_group_ok` and its shared-b0 twin
(`test/reg_CBL85_move_data_to_group.ml:862,879`) correctly remain lenient
under rule (b). This is not a missed existing lane-34 proof. Independently,
`q2-match`, `q2-match-shared-r2`, and `q2-match-picx` all return 7 with
byte-identical UPLC; `x-leniency-match` and `extra-nested-match` return 1 with
byte-identical UPLC. The latter nests two MATCHING binds of the same name.
This conclusion does not excuse B2's CALL-name override.

## N2. Existing limitations are not new regressions

- `q3-fn-arg-linkage` remains byte-identical and faults with unIData on
  bytes Data; `q3-fn-arg-wsdata` returns 1 on both. `q3-bytes-fn-arg` faults
  at the BASE write and at HEAD's FUNCTION argument read, as previously
  documented in DEBT-CBL85-DATA-ELEM-FUNCTION-ARG.
- `x-match-ws-elsewhere` and `x-rebind-bytestring-element` fault identically
  with identical bytes on BASE/HEAD. They are not successful baseline cells.
- `q1-map-after` is byte-identical and returns 7 at def/b0; O0 refuses with
  the same BE-CPS-WF free-variable diagnostic on both.
- BASE's SCRIPT-PARAMETERS probe returns 7 at def/b0; O0 still hits pluc's
  `Unknown data constructor: i` textual parser error. The nested CONSTR-DATA
  and HEAD-LIST baseline probes still fault `Expected integer constant`.
- `new-loop-before-call` observes MV numerically again after the first
  iteration's Data CALL, so BASE itself faults. It is retained as a failed
  exploratory probe, not evidence for B1; `new-loop-skipped-call` is the
  successful later-iteration counterexample.

## N3. Evidence and test coverage descriptions need precision

The author's `matrix_r3.jsonl` contains 342 paired rows: **81 r2 probes and
33 r1 probes**, each in three modes, totaling 114. The report says 82 r2 /
32 r1. All **81** `.cabol` files actually present in review-r2/probes are
listed in its datums file and were independently rerun here.

`gen_cells.py` chooses expectations from HEAD's default-mode result; it does
not validate those expectations against the controller ruling. The generated
acceptance cells compare the real pluc value, but their "byte-identical"
comments are not byte-identity assertions. Their helper compiles at
`Opt.default`, with shared-name cells selecting budget 0; the generated
cells do not execute a full def/O0/b0 matrix themselves. The external matrix
provides that separate coverage. Exact CBL-85 helpers do correctly pin code,
full message, filename, line and column; success helpers pin status 0 and
the complete first output line. Fault helpers pin nonzero status and a fault
substring, not an exact evaluator exit code or full diagnostic.

# What I verified

## 1. R2 B1–B3 and all r2 probes

`matrix.jsonl` contains all 81 r2 probes at def/O0/b0 against freshly built
BASE and HEAD, plus the initial 29 new probes (330 paired rows total).
`matrix-new-.jsonl` reruns the new probes with two additional CALL controls;
`matrix-extra-.jsonl` adds three scope/write controls. Across these files,
there are **115 distinct probes / 345 distinct paired mode cells**, with
retained compiler diagnostics, UPLC, evaluator output and exit codes in `out/`.

R2 B1: `x-rebind-integer`, `x-rebind-bytestring`, both shared variants and
both holds controls return 1, byte-identical. The integer-element variant
also returns 1, byte-identical. R2 B2: `x-call-integer-call`, its holds and
integer-element variants return 1, byte-identical. R2 B3:
`x-call-conditional` and its holds twin return 1, byte-identical.
All these results hold at def/O0/b0.

The earlier `q1-call-rewrite{,-shared,-para}`, MAP/WS and MATCHING/WS homonym
probes (including the shared-r2 twins) return 7 with identical bytes. Their
holds controls, `x-call-paragraphs`, and `z-match-ws-after-paragraph` return 1
with identical bytes. The original integer DATA-table controls
`q3-int-compare`, `q3-int-to-pic9`, `q3-int-shared`, `q4-data-int-only`, and
PIC table controls also remain identical and return 1.

This repairs the specific previous reproducers, not the general property:
B1/B2 supply new BASE-working integer cases which fail. CALL-written PIC
refusal probes additionally violate the narrowed r3 contract (B3).

## 2. CALL proof, callee types, and write forms

**Yes, this is a new flow-insensitive name mark.** The source code and B1/B2
runtime evidence establish both initial-value/dominance and shadow-binding
failures. Conditional CALL syntax itself is excluded; conditional execution
through PERFORM is not. Shared paragraphs and later loop iterations are
covered by the new successful counterexamples.

The **callee table itself matches the implemented return representations**
for its listed callees:

| CALL | Evidence in `src/cps/transform.ml` |
|---|---|
| `read-input-datum-field-data` | 5723: lookup with `unwrap_op:None` |
| `read-reference-input-datum-field-data` | 6607: lookup with `unwrap_op:None` |
| `read-output-datum-field-data` | 6654: lookup with `unwrap_op:None` |
| `data-constr-field-data` | 5826: raw Data list head |
| `own-script-credential` | 6119: credential Data lookup |
| `reward-credential` | 6244: credential Data lookup |
| `map-value-of-key` | 5917: INTEGER unIData, BYTESTRING unBData, otherwise raw Data |
| `data-equals` (correctly excluded) | 5864: native VInt 1/0 |

`map_decl_of_operand` is the same declaration resolver used by the actual
map lookup. Data maps and undeclared maps really do yield raw Data; an I 42
Data value is still Data, unlike native integer 42. New INTEGER/BYTESTRING
map controls return 1 with identical bytes. The undeclared-map and Constr
reader probes verify BASE success, while B3 explains why refusing their PIC
result at a later MOVE is nevertheless wrong. The other credential/datum
reader entries were checked in their lowering code, not each independently
exercised with a fresh ledger fixture.

Write-form probes at all three settings:

| Form | Observed outcome |
|---|---|
| 88-level `SET` after Data CALL (`new-set88`) | Both return 1, identical bytes; parent MV is correctly invalidated |
| `MOVE CORRESPONDING HOLDER TO HOLDER` (`new-corresponding-self`) | Both return 1, identical bytes; group remains unchanged |
| Two-group CORRESPONDING (`new-corresponding`) | Both reject the ambiguous bare CALL RETURNING name with identical CBL-77; not runtime evidence |
| Qualified rewrite (`new-qualified-write`) | Both reject `Qualified field assignment in MOVE not yet implemented` |
| Subscripted rewrite (`new-subscript-write`) | Both reject the earlier bare RETURNING target with CBL-62 (leaf under OCCURS) |
| `INITIALIZE MV` (`new-initialize`) | Both give the same parser error; INITIALIZE is not an implemented AST statement here |

The new walker records qualified destinations by leaf spelling, records
CORRESPONDING paired leaves, and records the 88 parent. It ignores
subscripted destinations (`transform_expr.ml:7153`). The latter is not a
sound exhaustive write model, but my attempted CALL/table case is already
rejected on BASE; I do **not** assert another successful-program regression
from that omission. No unsupported syntax/setup failure is counted as proof
that runtime invalidation works.

## 3. Declaration and active-binder proof rules

- Declared WS DATA scalar/element controls and LINKAGE dynamic element
  (`a-ctrl-wsd-pasted`, `a-ctrl-wsel-pasted`, `q2-elem-dyn`) retain the
  existing located refusal on both compilers. The 181-test suite also passes
  its qualified and nested OCCURS DATA source cases. SCRIPT-PARAMETERS Data
  refuses at the MOVE on HEAD in all modes (`a-scriptparam-pasted`), with
  the BASE O0 evaluator limitation noted above.
- SELECT KEY-HASH, SELECT UTXO-REFERENCE, MAP Data binder and their shared
  variants refuse at the intended MOVE on HEAD; their BASE probes return 7.
  SELECT bindings are program-scoped, so there is no separate local
  END-SELECT/out-of-scope form in these probes. `q2-utxo-isdata` returns 1
  with identical bytes, confirming the UTXO reference is Data.
- `new-q2-sel-rebound{,-shared}` shadows a SELECT name with an INTEGER MAP
  binder: both return 1, identical bytes. `extra-q2-sel-rewrite` does the
  same for a plain write. The corresponding UTXO rebinding/rewrite probes
  have identical bytes but both fault `Expected data constant`; they prove
  no new refusal/byte change, not successful UTXO rewrite semantics.
- `new-nested-map{,-shared}` reuses a binder name in nested DATA/INTEGER
  loops: both return 1, identical bytes. Sequential rebindings are covered
  by the repaired r2 probes. Outside-scope WS homonyms and shared paragraphs
  also stay byte-identical. An unrelated CALL to that spelling breaks this
  result, as B2 shows.
- Pure/raw and PIC-converted MATCHING, nested same-name MATCHING, and
  outside-scope homonyms are covered by N1 and the r2 matrix. Shared pure
  MATCHING stays lenient. CURRENT-SPENDING-UTXO and direct Data FUNCTION
  refusals remain; CURRENT-POLICY-ID and LENGTH-BYTESTRING remain unchanged.

## 4. Dropped MATCHING cells

**Consistent with rule (b)**, for the precise reason in N1. Both converted
cells pass in the suite, and the equivalent independent probes preserve BASE
values and bytes. Other CALL cells should also have been converted under the
explicit PIC-name leniency; they were retained instead (B3).

## 5. DEBT text and silent no-ops

**No**, DEBT-CBL85-MARK-FLOW-LENIENCY does not describe exactly the accepted
forms. It narrows the PIC-name carveout to competing/conditional writes,
asserts soundness despite B1/B2, and calls cross-paragraph false proof
"leniency". `lode/DEBT.md:3193` even says the CALL proves a MOVE which may
run first, contradicting `:3177`'s "never a false refusal" claim.

Verified actual lenient examples are byte-identical on BASE/HEAD:
`q1-call-rewrite` (plain rewrite), `x-leniency-call` (dead-paragraph competing
write), `x-call-integer-call` (integer CALL), `x-call-conditional`
(conditional-only CALL), and `x-leniency-match` / `q2-match` (pure MATCHING).
The x-leniency probes observe unchanged GA/GB as well as their value result.
B1's probes show that the claimed cross-paragraph leniency instead refuses
BASE's silent no-op. `new-call-no-competing` independently observes the silent
no-op which the ruling requires HEAD to preserve but HEAD rejects.

## 6. Author sweep and independent spot check

I counted the author's 799 source rows / 1598 cells directly:
**SAME 1314, DIFF 0, BOTHFAIL 284, MIXED 0**. I independently sampled
22 tracked files spanning examples, corpus programs, contract tests and one
Midnight fixture, at def and b0: **38 SAME, 0 DIFF, 6 BOTHFAIL, 0 MIXED**.
All six failures have identical exit codes and diagnostics: CU-230 b0 and
CU-018 b0 (PERFORM restrictions), CU-085 def/b0 (CBL-67), and the Midnight
fixture def/b0 (runtime environment unavailable, exit 4). The environment
failures establish neither compilation nor runtime correctness.

Evidence: `sweep-files.txt`, `sweep-results.json`, `sweep.log`, `sweep-out/`.
This is a byte comparison, not a runtime census or a rerun of all 799 files.
The clean sample is consistent with the stored sweep and does not cover the
new counterexamples, which are outside the tracked corpus.

## 7. Round-3 diff, suite semantics, and commands

I reviewed all seven changed files, the relevant lowering/helper callers,
r1/r2 reviews and r2 probe definitions, the controller order, author report,
`gen_cells.py`, stored matrix and sweep. W_call removal restores the old
unproven-write classification in the other joins; no independent blocker was
established there. The two semantic consumers share the unsound new registry.
`git diff --check 17a4edfa4 fab146b68` passes. Exact diagnostic checks over
96 HEAD CBL-85 results (including erroneous refusals) all match the full
expected message format and the MOVE token's location; see
`diagnostic-validation.txt`. Correctly located errors can still be false
errors.

The suite uses the real parser → CPS → compile_from_cps pipeline and exact
pluc; its value checks are meaningful. N3 records what it does and does not
assert. The all-green result does not establish the required proof boundary.

Build/run record (no full `dune test`):

- HEAD: `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 @install`
  — exit 0.
- BASE: same build, cwd `base-wt`, using
  `direnv exec /Users/angerman/Projects/zw3rk/cabol-datagroup` for the existing
  shell — exit 0; `base-build.log`.
- Focused test executables rebuilt with `DUNE_CACHE=disabled timeout 300
  direnv exec . dune build -j 1` for these targets:
  `test/reg_CBL85_move_data_to_group.exe`, `test/reg_WOB_occurs_index.exe`,
  `test/reg_CBL58_perform_occurs_capture.exe`,
  `test/reg_CBL67_mixed_comparison.exe`,
  `test/reg_CBL67_binder_select_data.exe`,
  `test/reg_CBL67_bool_utxo_compare.exe`, `test/cps/test_located_cps.exe`.
  Build output: `head-test-build.log`.
  An initial command used shortened nonexistent target names and failed;
  the corrected target list built successfully.
- Direct, sequential test runs use scratch TMPDIR and prepend the exact
  required pluc's bin directory to PATH for legacy test helpers.
  CBL-85: 181/181; WOB OCCURS: 25/25; CBL-58: 47/47;
  located CPS: 45/45. The first CBL-67 invocations stopped at setup because
  the test driver variable was unset. `focused-cbl67.py` supplies the HEAD
  CLI as required by their Dune actions and reruns those three executables.
  Corrected CBL-67 results: mixed 14/14, binder/SELECT 85/85, Bool/UTXO
  25/25. All seven focused executables pass. Logs: `focused.log`,
  `focused-cbl67.log`, and the individual suite logs.
- `timeout 900 python3 matrix.py`, `timeout 300 python3 matrix.py new-`,
  `timeout 300 python3 matrix.py extra-`: exit 0; each compile/evaluator
  subprocess is bounded, with pluc `--timeout 60`.
- `timeout 600 python3 sweep.py`: exit 0. No additional full corpus sweep or
  make golden/source-map/register gates were rerun; the author's stored
  reports are not presented as my independent executions.

The required initial `git worktree add --detach <review-r3>/base-wt af229f683`
was blocked by the sandbox because the shared Git metadata is outside writable
roots. I used `git clone --shared --no-checkout . <review-r3>/git-host`, then
`git -C <review-r3>/git-host worktree add --detach <review-r3>/base-wt af229f683`.
This built the exact BASE using scratch-local metadata.
The detached BASE worktree was removed after verification; the probes,
UPLC, diagnostics, runtime outputs, scripts and logs remain here.
No source, tests, tracked documentation or existing work was changed in the
reviewed checkout. No push, stash operation, alternate evaluator or code fix.

Final verdict: **REVISE**.
