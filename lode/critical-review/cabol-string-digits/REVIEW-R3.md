**REVISE — four BLOCKING findings.** All reproduce at `-O1` and default with the fixed pluc 0.2.0.

1. **Classification uses initial VALUE after the binding changes.** [transform.ml:2726](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2726), [transform_expr.ml:480](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:480).

   ```cobol
   01 N PIC 9(3) VALUE 42.
   01 SRC PIC 9(3) VALUE "A,B".
   ```
   After `MOVE SRC TO N`, STRING source `N` returns `"A,B"` plus padding at base; HEAD exits **6**, `Type mismatch: Expected integer constant`. UNSTRING returns `"A"` at base but receives **CBL-72**; using `N` as delimiter introduces **CBL-70**.

   Conversely, initializing `N` with `"A,B"` then executing `COMPUTE N = 40 + 2` leaves HEAD faulting instead of producing `"042"`.

2. **The qualified resolver describes a declaration that does not own the winning binding.** [transform_expr.ml:420](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:420).

   ```cobol
   01 GRP.
      05 N PIC 9(3) VALUE 42.
      05 MID.
         10 N PIC X(3) VALUE "A,B".
   ```
   `STRING N OF GRP DELIMITED BY SIZE INTO OUT` returns `"A,B"` plus padding at base; HEAD exits **6**, `Expected integer constant`. UNSTRING and delimiter variants introduce **CBL-72/70**.

   Initialization emits `GRP_q_N` for both declarations; the nested binding wins. The resolver selects the direct subordinate’s description.

3. **Local overrides discard numeric width and scalar LENGTH OF semantics.** [transform.ml:2815](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2815), [transform_expr.ml:3207](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3207).

   With `N PIC 9(3) VALUE 0`:

   ```cobol
   PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1
       ADD 42 TO N
   END-PERFORM.
   ```
   Subsequent STRING of `N` still exits **6**, `Expected bytestring constant`; LENGTH OF `N` exits **6**, `Expected list constant`. Required results are `"042"` and **3**. PIC X accumulator lengths also fault. Forced function-paragraph parameters reproduce the STRING failure with `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`.

4. **Signed-source refusal overrides a successful byte-backed base result.** [transform.ml:2779](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2779).

   `01 N PIC S9(3) VALUE "A".` followed by STRING of `N`: base returns `"A"` plus padding; HEAD refuses **CBL-69**. The signed branch ignores `value_is_int`, violating the binding requirement to preserve successful base results.

Reproduce findings 1–4 with `W` set to the supplied worktree and `P` to the designated round-3 scratch directory:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/r3_review.py"
```

[Exact compiler/evaluator commands and output](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r3/r3-review-commands.log).

**NONBLOCKING — matrix assurance is narrower than claimed.** [parity test:1834](/Users/angerman/Projects/zw3rk/cabol-strdigits/test/reg_CBL37_string_digits_parity.ml:1834) accepts any pinned HEAD outcome for `BaseFault`; it cannot establish identical preserved faults. Refusal locations are discarded. Covered value assertions catch classifier drift, but the matrix misses the cases above. Fresh base runs matched **30 sampled cells × two settings**.

Other requested checks passed:

- Original r1 reproductions and all eight r2 blocker programs now have the expected results.
- Prescribed bounded rebuild succeeded; sequential suites passed **48/48**, parity **2/2**, and **47/47**.
- Seven sampled programs, including `string_unstring_test.cabol`, emitted byte-identical UPLC at both settings.
- Protected grammar/Midnight/AST diff is empty.
- Alias chains, nested REDEFINES groups, OCCURS qualification, and COPY expansion produced preserved or decided outcomes; WS/LINKAGE collisions received CBL-61 in both compilers.

Repository unchanged. No Lean or prohibited full suites ran.