**REVISE — HEAD `cdd18c673`.** Two blockers remain.

Here `W` is the supplied worktree and `P` is the [r8 probe directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r8). Reproduce each script with:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/own.py"
```

All reported value comparisons use the fixed pluc, at `-O 1` and default.

1. **BLOCKING — F1’s ends-only exemption still produces false List proofs.** [transform_expr.ml:5992](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:5992), [6042](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6042).

   ```cobol
   01 N PIC 9(3) VALUE 0.
   01 G.
      05 T OCCURS 2 TIMES.
         10 N PIC 9(3) VALUE 42.
   01 L PIC 9(3) VALUE 0.
   ...
   COMPUTE L = N + 0.
   GOBACK RETURNING L.
   ```

   `own.py`, `buried-arith`: **HEAD reports `N: List`; HEAD, R11 and MAIN all return integer `42`.** The OCCURS ancestor is buried, but lane 29 still skips inherited-list initialization for multiply-bound N. The required answer is **Unknown**. The narrowing is unsound.

2. **BLOCKING — width-resolution changes alter successful MAIN behavior.** [transform.ml:3423](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:3423), [3438](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:3438).

   ```cobol
   01 G.
      05 TGT PIC X(8) VALUE "--------".
   01 H.
      05 TGT PIC X(3) VALUE "---".
   ...
   STRING "AAAAA" DELIMITED BY SIZE INTO TGT END-STRING.
   GOBACK RETURNING TGT.
   ```

   Run the common command with `width.py`: **MAIN and R11 return bytes `#4141414141`; HEAD exits 6, `Evaluation error: Encountered error term`.** The new target-width lookup changes the overflow bound from 8 to 3.

   `sourcewidth.py` demonstrates the analogous UNSTRING regression: shadow SRC with X(3), then X(12), and use `PT PIC 9` as its pointer. **MAIN/R11 successfully return `"ABCDEFGHIJKL"`; HEAD refuses CBL-64**, requiring capacity for 13. Neither change is among the decided exceptions to MAIN-success preservation.

**NONBLOCKING — SHADOW coverage remains incomplete.** [reg_CBL37_unknown_is_main.ml:970](/Users/angerman/Projects/zw3rk/cabol-strdigits/test/reg_CBL37_unknown_is_main.ml:970). My two fresh mutations restore first-match lookup independently in `string_target_size` and `unstring_source_size`. **Both pass all 122 tests** (`mutations.py`). Add same-kind shadows with different widths, plus the buried-OCCURS case above. Mutations used a scratch copy; its source was restored exactly.

The original R7 reproducers are fixed: F1 now reports Unknown and returns 42; F2’s LINKAGE X(3), containing `"AB"`, returns 2; F3’s target/pointer cases report CBL-63/64 naming the actual PIC. The 151-row mechanical audit reproduces exactly; I found no additional check/lowering lookup disagreement.

Verification:

- Lane-37 suites: **122 / 95 / 3 / 59 / 18 pass**.
- Lane-29 with R13: **3244 matrix + 70 table-field tests pass**, zero failures/skips.
- Tracked sample: **20 programs × two levels — 38 byte-identical UPLC outputs, two identical refusals**. Full 793-program survey not repeated; an earlier larger sample was interrupted and remains inconclusive.
- Protected diff, `git diff -- src`, and repository status are empty. No Lean or prohibited full suites ran.