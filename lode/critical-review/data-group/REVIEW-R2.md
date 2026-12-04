Reviewer: codex gpt-6-astra, lane 76 review r2 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The original round-1 B1 examples are fixed, but the replacement mark rule is
still unsound. Three additional classes of BASE-working programs are falsely
refused; two also produce new runtime faults when writing integers into DATA
tables. The 67-test suite passes on HEAD but misses these cases.

Reviewed HEAD `a79f72218892166fea74774f17b3182f982938bc`, branch
`family/data-group-20261111`; runtime comparison BASE `c81482db2`; round-2
code diff `4400ee1e0..a79f72218`. All paths below are relative to this review
directory unless prefixed `src/`, `test/`, or `lode/` (the reviewed checkout).
`def` means default settings; `b0` means
`CABOL_DEBUG_PERFORM_CALL_BUDGET=0`; `O0` means `-O 0`.
All reported runtime values come from real CLI compiles and the exact requested
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
The header date is the local execution date; the requested substitution wording
is preserved verbatim.

# BLOCKING findings

## B1. A later INTEGER/BYTESTRING loop inherits an earlier Data binder's mark

**Locations:** `src/cps/transform_expr.ml:8073-8083`, especially line 8079;
consumer `src/cps/transform.ml:2477`. The MAP binder installs at
`src/cps/transform_perform.ml:3865-3870` mark Data names but do not clear the
mark for a subsequent non-Data binding.

`lane76_data_mark_live` tests whether the name is inside *any* iteration/pattern
binder scope. It does not establish that this is the binding that installed the
Data mark, nor inspect the current binding's kind. The earlier
`lane34_binder_kind` correctly declines its proof for a multiply-bound name;
the new mark arm then incorrectly reinstates it.

Minimal reproducer with an explicit value check (`probes/x-rebind-integer.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. XRB.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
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
             15 MD MAP-OF BYTESTRING TO DATA.
             15 MI MAP-OF BYTESTRING TO INTEGER.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING KD, V IN MD
               MOVE 1 TO K
           END-PERFORM.
           PERFORM VARYING KI, V IN MI
               MOVE V TO GD
               IF V = 42 MOVE 1 TO K ELSE MOVE 0 TO K END-IF
           END-PERFORM.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XRB.
```

Datum payload: `Constr 0 [Map [(B #6b, Constr 3 [I 200])], Map [(B #6b, I 42)]]`,
inside the valid Spending context constructed by `matrix.py`.

- BASE: compiles and evaluates to `(program 1.1.0 (con integer 1))` at
  def/O0/b0. Thus the second `V` is the integer 42.
- HEAD: refuses at `x-rebind-integer.cabol:30:16` with CBL-85, claiming this
  integer is a USAGE DATA value. The exact same failure occurs at def/O0/b0.
- `x-rebind-integer-shared` performs the containing paragraph twice; BASE
  returns 1 at all three settings, HEAD refuses at `35:16`, including b0.
- `x-rebind-bytestring{,-shared}` repeats the case with `TO BYTESTRING` and
  checks `V = "abc"`: BASE returns 1; HEAD falsely refuses, all three settings.
- The `*-holds` controls replace only the group MOVE with CONTINUE. Both
  compilers return 1 with byte-identical UPLC at all three settings.

This also breaks ITEM B: `x-rebind-integer-element` adds
`01 WT USAGE DATA OCCURS 3 TIMES.`, writes `MOVE V TO WT(2)`, and checks
`WT(2) = 42`. BASE returns 1 at def/O0/b0. HEAD compiles but pluc exits 6:
`Type mismatch: in mkCons: element type does not match list element type`.
The false Data proof sets `raw_store` (`src/cps/transform.ml:2692`) and inserts
a native integer into List Data, bypassing iData. This is a runtime regression,
not merely a conservative diagnostic.

## B2. Every CALL RETURNING is treated as preserving Data, including integer-returning calls

**Locations:** `src/cps/transform_expr.ml:6297-6300` and `7096-7103`;
consumer `src/cps/transform_expr.ml:8073-8083` /
`src/cps/transform.ml:2477,2692`. The comments at
`src/cps/transform_context.ml:451` and `src/cps/transform_expr.ml:7091` assert
that a CALL RETURNING binds Data or faults. That premise is false:
`data_equals` explicitly returns native `VInt 1`/`VInt 0`
(`src/cps/transform.ml:5859-5862`).

Minimal reproducer (`probes/x-call-integer-call.cabol`):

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
       01 K PIC 9(3) VALUE 0.
       01 MV PIC 9(3).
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
           CALL "data-equals" USING MD2 MD2 RETURNING MV.
           MOVE MV TO GD.
           IF MV = 1 MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCIC.
```

Datum payload: `Constr 0 [Map [(B #6b, Constr 3 [I 200])]]`.

- BASE: compiles and pluc returns 1 at def/O0/b0; `MV = 1` is observed.
- HEAD: falsely refuses `x-call-integer-call.cabol:28:12` with CBL-85 at
  def/O0/b0. Both writes are `W_call`, so neither kills the old Data mark.
- `x-call-integer-call-holds`, replacing the group MOVE with CONTINUE,
  returns 1 on both compilers with byte-identical UPLC, def/O0/b0.
- `x-call-integer-call-element`, replacing the group MOVE with a DATA-table
  write and comparing that element with 1, returns 1 on BASE but faults with
  the same `mkCons` diagnostic on HEAD, exit 6, def/O0/b0.

CALL invalidation must distinguish the returned representation. Exempting the
entire statement class cannot establish the required Data proof.

## B3. An unexecuted conditional Data CALL marks a native initial value as Data

**Location:** `src/cps/transform_expr.ml:8073-8083` (especially the no-binder
count-zero branch), used at `src/cps/transform.ml:2477`. No-plain-write does
not prove that the Data-producing CALL executes before this MOVE.

Minimal reproducer (`probes/x-call-conditional.cabol`):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. XCC.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(5) VALUE 0.
       01 K PIC 9(3) VALUE 0.
       01 MV PIC X(3) VALUE "xyz".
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
           IF K = 1
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV
           END-IF.
           MOVE MV TO GD.
           IF MV = "xyz" MOVE 1 TO K ELSE MOVE 0 TO K END-IF.
           IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.
           GOBACK RETURNING L.
       END CONTRACT XCC.
```

Same datum as B2. `K` starts at 0, so the only CALL writing `MV` never executes.
The moved value is the WS initial bytestring `"xyz"` on every execution.

- BASE: compiles and pluc returns 1 at def/O0/b0.
- HEAD: falsely refuses `x-call-conditional.cabol:29:12` with CBL-85,
  def/O0/b0. Lowering the untaken arm installs a global mark; there is no
  plain procedure write to MV and no binder, so the helper accepts it.
- `x-call-conditional-holds` replaces only the group MOVE with CONTINUE.
  Both compilers return 1 and produce byte-identical UPLC at def/O0/b0.

A CALL mark also needs execution/dominance evidence. The round-2 order's
conservative fallback is preferable to a proof from the absence of other writes.
The statements that the rule is sound / never falsely refuses, including
`lode/DEBT.md`'s MARK-FLOW-LENIENCY description, must be corrected with these
three findings.

# Nonblocking notes

## N1. Exact extent of the accepted mark-flow leniency (question 3)

The mark arm is disabled if the shared write walk finds *any* plain
(non-CALL, non-binder-install) write to the spelling, case-insensitively,
anywhere in the procedure. This includes a write before or after the Data
CALL/bind, a write in a different branch, and a write in a never-performed
paragraph. Its value need not actually be bytes/integer: the collector excludes
statement classes, not just proven non-Data writes. Additionally, a spelling
bound by a binder anywhere loses the mark proof outside an iteration/pattern
scope, even if a CALL there actually produced Data.

A Data-valued MOVE to a group is therefore still accepted when its only
available Data proof is that disabled mark. The declaration, direct RData
FUNCTION, live Data/Utxo binder, and runtime Utxo arms can independently refuse;
the plain-write suppression is not a blanket override of those arms. The
lane-34 binder proof itself also loses certainty on writes/rebindings. Thus
"every Data source refuses" is true only for the uncomplicated forms tested
below, not every control-flow/scope combination in the specification.

Two executable examples, def/O0/b0:

- `x-leniency-call`: CALL map-value-of-key RETURNING `MV PIC X(3)`, immediately
  MOVE MV TO GD while MV holds Constr Data; a never-performed paragraph contains
  `MOVE "xyz" TO MV`. It additionally copies MV to a DATA scalar, calls
  data-equals, and checks `GA = 0` and `GB = "abc"` after the group MOVE.
- `x-leniency-match`: raw MATCHING binder MB is MOVEd to GD inside its arm;
  a never-performed paragraph writes 6 to the WS BINARY homonym. The active arm
  calls data-equals on MB and the final check observes unchanged group members.

Both compile on BASE and HEAD, produce byte-identical UPLC, and return 1 in
pluc. These group MOVEs are unchanged silent no-ops, not regressions. The
accepted leniency does **not** excuse B1-B3, which reject native values or
break successful integer stores.

## N2. DATA-element FUNCTION arguments remain a pre-existing limitation

`q3-bytes-fn-arg`: HEAD stores bData successfully but LENGTH-BYTESTRING on the
DATA element faults `unIData((B #616263))`; BASE faults earlier at the write.
`q3-fn-arg-linkage` isolates the reader: byte-identical UPLC on BASE/HEAD and
the same unIData fault, def/O0/b0. `q3-fn-arg-wsdata` returns 1 on both.
The existing DEBT-CBL85-DATA-ELEM-FUNCTION-ARG row accurately records this gap.

## N3. Evidence limits and incidental BASE failures

The script-parameter probe with `--params probes/sp-params.json` compiles and
returns 7 on BASE at def/b0; HEAD refuses at the exact MOVE location in all
three modes. At O0 the BASE artifact reaches pluc's textual parser error
`Unknown data constructor: i`; this cell is not a successful runtime baseline.
Nested FUNCTION CONSTR-DATA/HEAD-LIST probes compile on BASE but fault
`Expected integer constant`; HEAD gives the intended CBL-85. These outcomes
are recorded rather than counted as successful baseline evaluation.

An initial variant `x-match-ws-elsewhere` writes the WS BINARY homonym *before*
the MATCHING arm, then tries to compare it as an integer after the arm. Both
compilers fault identically. The discriminating valid variant
`z-match-ws-after-paragraph` performs the integer-writing paragraph after the
arm; both return 1, byte-identical. No new finding is inferred from the
faulting variant.

# What I verified

## Question 1: original B1 cases and additional native-value cases

Original probes `q1-call-rewrite{,-shared,-para}`, `q1-map-homonym`, and
`q1-match-binary`: BASE and HEAD compile, return 7, and emit byte-identical
UPLC at def/O0/b0. Added `q1-map-homonym-shared-r2` and
`q1-match-binary-shared-r2` do the same through twice-performed paragraphs,
including b0. The original holds probes return 1 on both, byte-identical,
pinning `"xyz"`, `"zzz"`, and 6. The 67-test suite additionally observes
these values in its shared-b0 cells.

`x-call-paragraphs` puts CALL in C, literal rewrite in W, and the group MOVE
and value check in twice-performed M: returns 1 with identical bytes on
BASE/HEAD, all three settings. `z-match-ws-after-paragraph` establishes the
requested MATCHING/WS homonym written in another paragraph: returns 1,
byte-identical, all three settings. Later INTEGER-loop reuse fails: B1.
The additional CALL and conditional cases fail: B2-B3. Therefore the answer
to "none of the native-value cases is refused" is **no**.

## Question 2: uncomplicated Data-source coverage and policy identity

For each row HEAD issues exactly:

```
<file>:<line>:<column>: error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.
```

The diagnostic begins at the MOVE token. `diagnostic-validation.txt` records
an independent exact-text/location check of all 84 HEAD CBL-85 diagnostics in
the initial matrix (including the erroneous refusals above).

| Source / probe | BASE | HEAD location, def/O0/b0 |
|---|---|---|
| WS DATA scalar / `a-ctrl-wsd-pasted` | Same refusal | 28:12 |
| WS DATA element / `a-ctrl-wsel-pasted` | Same refusal | 28:12 |
| LINKAGE DATA dynamic element / `q2-elem-dyn` | Same refusal | 28:12 |
| SELECT KEY-HASH / `q2-sel` | 7 | 30:12 |
| SELECT UTXO-REFERENCE / `q2-utxo` | 7 | 30:12 |
| MAP DATA binder / `q2-map` | 7 | 26:16 |
| Raw MATCHING binder / `q2-match` | 7 | 27:20 |
| CALL RETURNING Data / `q2-call` | 7 | 27:12 |
| FUNCTION LIST-DATA, TAIL-LIST / `q2-fn-list`, `q2-fn-tail` | 7 | 27:12 |
| FUNCTION B-DATA, I-DATA / `a-fn-*-pasted` | 7 | 27:12 |
| FUNCTION CONSTR-DATA, HEAD-LIST / `a-fn-*-pasted` | Runtime fault | 27:12 / 28:12 |
| SCRIPT-PARAMETERS Data / `a-scriptparam-pasted` | 7 def/b0; O0 parser failure above | 37:12 |
| CURRENT-SPENDING-UTXO / `q2-current-utxo` | 7 | 27:12 |

SELECT, UTXO, MAP, MATCHING, CALL, and CURRENT-SPENDING-UTXO shared twins
also refuse at their MOVE locations, including b0; their BASE twins return 7.
The focused suite covers additional qualified/nested DATA-element forms and
FUNCTION B-DATA shared-b0.

`q2-current-policy` under MINTING compiles and returns 7 on both, with
byte-identical UPLC at def/O0/b0. `q2-utxo-isdata` copies SLU into DATA and
uses data-equals: returns 1 on both with identical bytes, confirming that
the new UTXO rejection concerns a Data term. `q2-call-into-data-ok` likewise
stays byte-identical and returns 1. PIC-converted MATCHING and
LENGTH-BYTESTRING-result controls remain byte-identical and return 7.

## Question 4: DATA table writes and integer preservation

At def/O0/b0, HEAD returns 1 for all these probes while BASE faults
`Expected integer constant`: bytes data-equals via a scalar and directly on
the element; positive/negative comparisons; MOVE element to PIC X; PIC X
source; FUNCTION APPEND-BYTESTRING source; DATA-element source moved back to
PIC 9; shared paragraph write/read; read after shared paragraph; dynamic
subscript loop; mixed bytes/integer/Constr contents. See `q3-*` matrix rows.
The original `q1-call-rewrite-elem` now also returns 1 on HEAD.

Ordinary integer controls `q3-int-compare`, `q3-int-to-pic9`,
`q3-int-shared`, `q4-data-int-only` return 1 and stay byte-identical to BASE
in all three modes. PIC 9 and PIC X table controls and the shared PIC 9
control also remain byte-identical. Malformed bytes-as-int and int-as-bytes
twins fault with unIData and unBData, respectively, on HEAD; the integer to
PIC X twin remains byte-identical to BASE.

Integer preservation is **not universal**: the two successful BASE integer
writes in B1/B2 now fault on HEAD. The same source classifier serves both
CBL-85 and raw-store selection; a false Data proof is harmful to both.

## Question 5: tests and the tracked-source sweep

HEAD `reg_CBL85_move_data_to_group.exe`: **67/67 pass**. I compiled the exact
HEAD test source against the fresh BASE compiler in the scratch worktree:
**25/67 fail**, with 16 missing-refusal failures, seven expected-success
runtime failures, and two wrong-fault-head failures. The other 42 pass.
The tests use the real parser/CPS/compile_from_cps path and real pluc; the
value checks are meaningful, and refusal checks pin text and location.
Compatibility cells passing on BASE is expected. The suite is discriminating
but incomplete: none of B1-B3's binding transitions/control flow is covered.
Logs: `head-test-build.log`, `head-tests/run.log`, `base-test-build.log`,
`base-tests/run.log`.

The author's stored r2 sweep contains 799 file rows / 1598 cells:
1314 SAME, 284 BOTHFAIL, zero DIFF, zero MIXED. The r1 file contains
1315 SAME / 283 BOTHFAIL. I verified those counts directly; I did not rerun
all 799 files or independently establish the reason for the one-cell delta.
My independent 22-file / 44-cell spot check found **38 byte-identical
successes, zero differences, zero mixed outcomes, and six paired failures**.
Four failure cells were rerun with retained status/diagnostics: CU-230 b0,
CU-018 b0, and CU-085 def/b0 each fail identically on BASE/HEAD (exit 1;
`sweep-details/results.json`). CU-229 failed both bounded compile attempts
in each mode; the first sweep runner did not retain its exit codes/logs, so
I classify those two cells as inconclusive, not byte-identity evidence.
The 38 successful comparisons are consistent with the zero-difference claim.
This spot check is compile/byte comparison, not a runtime census of those
contracts; value-level verification is provided by the separate probe matrix.
A clean sweep over existing programs does not cover the new counterexamples.

## Question 6: round-2 diff and execution record

I read all nine files changed in `4400ee1e0..a79f72218`, including every
W_call match arm and the classifier consumers. W_call remains equivalent to
W_never in the existing representation joins, but its blanket exemption
from mark invalidation is incorrect (B2). The new binder scope gate and the
absence-of-writes proof are also incorrect (B1/B3). No additional independent
blocker was established beyond these findings. `git diff --check
4400ee1e0 a79f72218` passes. I did not change compiler, tests, documentation,
or tracked files in the reviewed checkout.

Builds and runs (bounded, no full dune test):

- HEAD: `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 @install`
  — exit 0. Then the same environment with `timeout 300 ... dune build -j 1
  test/reg_CBL85_move_data_to_group.exe` — exit 0.
- BASE: `DUNE_CACHE=disabled timeout 600 direnv exec
  /Users/angerman/Projects/zw3rk/cabol-datagroup dune build -j 1 @install`,
  cwd `base-wt` — exit 0. The HEAD test file was copied into this disposable
  scratch BASE worktree only, built with the same environment, and executed
  directly with `OUNIT_RUNNER=sequential`, TMPDIR under this review directory.
- `timeout 900 python3 matrix.py`: 80 probes x three modes x two compilers,
  480 compilation attempts; all successful artifacts offered to the exact
  pluc binary with `--timeout 60`. Full diagnostics, evaluator statuses,
  output, and byte comparisons are in `matrix.jsonl` and `out/`.
- `python3 matrix.py z-`: three additional paired compiles/runs for the valid
  MATCHING homonym paragraph probe, in `matrix-z-.jsonl`.
- `timeout 600 bash sweep.sh`: focused tracked-source compile/byte comparisons;
  inputs `sweep-files.txt`, results `sweep-results.txt`.

The original `git worktree add --detach <review-r2>/base-wt c81482db2` was
blocked because the shared Git directory is outside the writable roots.
I used `git clone --shared --no-checkout` into `<review-r2>/git-host`, then
`git -C <review-r2>/git-host worktree add --detach <review-r2>/base-wt c81482db2`.
This built the exact requested BASE without modifying external Git metadata.
The detached BASE worktree was removed after verification; probe sources,
UPLC, diagnostics, evaluator outputs, build logs, and the review remain here.
No push, stash operation, full test suite, or alternate UPLC evaluator was used.

Final verdict: **REVISE**.
