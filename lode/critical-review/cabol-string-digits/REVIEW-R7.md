**REVISE — reviewed HEAD `33b7756cc`.** The original R6 reproducers are fixed, including B3’s LINKAGE refusals. Three gaps remain.

Here `W` is the supplied worktree and `P` is the [R7 evidence directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r7). Reproduction commands use:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/own2.py"
```

All findings reproduce at `-O 1` and default.

1. **BLOCKING — B2: inherited columns receive false List proofs.** [transform_expr.ml:5892](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:5892).

   ```cobol
   01 N PIC 9(3) VALUE 0.
   01 G OCCURS 2 TIMES.
      05 N PIC 9(3) VALUE 42.
   01 L PIC 9(3) VALUE 0.
   ...
   COMPUTE L = N + 0.
   GOBACK RETURNING L.
   ```

   `own2.py`, `exempt-inherited-arith`: **HEAD reports `N: List`; HEAD, MAIN and R10 evaluate to integer 42.**

   Lane 29 deliberately skips inherited-list initialization for multiply-bound N. Classification nevertheless uses G’s list proof. This operand must be **Unknown**, preserving MAIN behavior. Scalar writes to the exempt column also leave the false List proof intact.

2. **BLOCKING — B1: proven LINKAGE Bytes still cannot take LENGTH OF.** [transform_expr.ml:6952](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6952), [6879](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6879).

   Declare `INPUT-N PIC X(3)` beneath LINKAGE DATUM, then:

   ```cobol
   COMPUTE L = LENGTH OF INPUT-N.
   GOBACK RETURNING L.
   ```

   Run the common command with **`own.py`**. `link-length-x` reports **`INPUT-N: Bytes`**, then:

   ```text
   error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N
   ```

   MAIN and R10 have the same pre-existing failure, but the binding B1 ruling requires proven Bytes to measure runtime bytes. The byte-length branch remains restricted to WS descriptions.

3. **BLOCKING — B4: two modified pre-checks still resolve independently.** [transform.ml:2653](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2653), [2721](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2721).

   ```cobol
   01 G.
      05 OUT PIC X(8) VALUE "ABCDEFGH".
         88 FLAG VALUE "ABCDEFGH".
   01 H.
      05 OUT PIC 9(3) VALUE 42.
   ...
   STRING "X" DELIMITED BY SIZE INTO OUT END-STRING.
   ```

   `own2.py`, `shadow-target`: **MAIN refuses CBL-63; HEAD and R10 compile, then exit 6: `Expected bytestring constant`.**

   `check_string_target` inspects the first OUT; lowering uses the last. `shadow-pointer` similarly bypasses CBL-64 and faults with `Expected integer constant`.

   Both functions changed versus MAIN—their group predicate changed—so neither qualifies for the audit’s “identical to main” exception. The report’s “No modified `and` defs” claim is incorrect.

**NONBLOCKING — the invariant suite is useful but incomplete.** [reg_CBL37_unknown_is_main.ml:433](/Users/angerman/Projects/zw3rk/cabol-strdigits/test/reg_CBL37_unknown_is_main.ml:433) observes the real compiler hook and compares Unknown cells against MAIN at both levels. Hook sampling itself uses O1/default budget. The cell classes and single syntax exclusion are reasonable.

Fresh results: **HEAD 75/75 pass; R10 has 26 failures**, covering all four original blockers. However, my scratch mutation dropping qualification only in the UNSTRING source pre-check **passes all 75 tests**, while a shadowed qualified source loses CBL-72 and faults during evaluation. A second mutation using first-match STRING delimiter lookup is caught by `d13`. Thus the suite does not generally catch a new disagreement between checking and lowering.

Verification completed:

- Lane-37 suites: **95 / 3 / 59 / 18** pass; CBL-63: **47** pass.
- R13 lane-29 matrix **3244** and table-field **70** pass, **zero failures/skips**. Array suites **10 / 21** and D9 **27** pass.
- Threaded probes pass at budget **0** and default.
- Sample: **41 programs emit identical UPLC; 7 refuse identically**, at both levels. Full 793-program survey not repeated.
- Protected diff and `git diff -- src` are empty; repository status is clean. Mutations used restored scratch copies only. No Lean or prohibited full suites ran.