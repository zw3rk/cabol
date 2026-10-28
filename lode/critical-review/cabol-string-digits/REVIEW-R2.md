**REVISE — four BLOCKING findings.** All reproduce at `-O1` and default using the fixed pluc 0.2.0.

1. **Nested qualification classifies a different declaration from the lowered read.** [transform_expr.ml:391](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:391), also line 398.

   Input: `OUTER/MID/N PIC 9(3) VALUE 42`, followed by `GRP2/N PIC X(3) VALUE "A,B"`. Execute `STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT`.

   The classifier descends into OUTER; lowering falls back to bare `N`, which holds bytes. Base returns `"A,B"` plus padding; HEAD exits **6**, `Type mismatch: Expected integer constant`. `N OF MID` fails identically. Cases **B1-nested/B1-multi**.

2. **Subordinates of REDEFINES groups lose their effective alias representation.** [transform_expr.ml:421](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:421), [transform.ml:2736](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2736).

   Input:
   ```cobol
   01 RAW PIC X(3) VALUE "A,B".
   01 GRP REDEFINES RAW.
      05 N PIC 9(3).
   ```
   `N` is an effective alias through `ctx.redefines`, but its declaration has no direct REDEFINES clause. Base STRING returns `"A,B"` plus padding; HEAD exits **6**, `Expected integer constant`. Base UNSTRING returns `"A"`; HEAD refuses **CBL-72 at 16:11**. Using `N` as delimiter returns `"X"` plus padding at base but receives **CBL-70** at HEAD. Cases **B2-group-***.

3. **Qualified aliases are classified through storage that their lowered reads bypass.** [transform.ml:2754](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2754).

   Input:
   ```cobol
   01 GRP.
      05 RAW PIC 9(3) VALUE 42.
      05 N REDEFINES RAW PIC 9(3) VALUE "A,B".
   ```
   Execute `STRING N OF GRP DELIMITED BY SIZE INTO OUT`. The qualified read uses `GRP_q_N` directly, containing bytes; classification follows integer-bound RAW. Base returns `"A,B"` plus padding; HEAD exits **6**, `Expected integer constant`. Case **B3-qualified-alias**.

4. **UNSTRING source and delimiter checks still classify non-aliases by PIC alone.** [transform.ml:2821](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2821), [transform.ml:2923](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2923).

   Input: `01 GRP. 05 N PIC 9(3) VALUE "A,B".` The compiled binding contains bytes. Base `UNSTRING N OF GRP DELIMITED BY ","` returns `"A"`; HEAD refuses **CBL-72 at 15:11**. STRING `"XA,BY"` delimited by that operand returns `"X"` plus padding at base; HEAD refuses **CBL-70**. Cases **B4-bytes-***.

Reproduce all four, with `W` and `P` set to the supplied worktree and `r2` scratch directory:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/blockers.py"
```

[Exact compiler/pluc commands and output](</private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r2/blockers.log>) include both compilers and optimization settings.

Other requested checks passed:

- Original findings: table LENGTH OF returns **3**; qualified STRING contributes **"042"**; byte-backed alias UNSTRING returns **"A"**, and alias delimiter matches base.
- Ordinary qualified **CBL-69/70/72/73** refusals occur at the documented statement location. Alphanumeric and PIC-less byte-valued near-misses preserve base results.
- Protected grammar/Midnight/AST diff is empty. Qualified LENGTH OF remains a parse error in both compilers.
- `string_unstring_test`, `length_of_test`, and `ctf_02_vesting_defect` produce byte-identical **UPLC and Flat** at both settings.
- Rebuilt with `DUNE_CACHE=disabled timeout 1500 dune build -j 1 …`; sequential suites pass **41/41** and **47/47**.

Repository remains clean. No Lean or prohibited full suites ran.