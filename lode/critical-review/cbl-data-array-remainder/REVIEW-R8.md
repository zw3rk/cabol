**REVISE — three BLOCKING runtime findings.** Reviewed `027a6f418..106a2563f`. Repository sources and Git state remain unchanged.

`R` below is the supplied [round-8 scratch directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r8); `WT` is the supplied worktree. Scripts use the mandated base executable and fixed pluc.

1. **BLOCKING — exempt arrays lose existing builtin unwrapping.**  
   [transform_expr.ml:251](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:251) returns `None` for every multiply-bound array. Existing builtin callers require the base conversion.

   Concrete input: two groups each declare `A PIC X(2) OCCURS 3 TIMES VALUE "AB"`; execute `IF FUNCTION EQUALS-BYTES(A(1), "AB") ACCEPT ELSE REJECT END-IF`.

   Commands:

   ```sh
   TMPDIR="$R" direnv exec "$WT" python3 "$R/targeted.py"
   TMPDIR="$R" direnv exec "$WT" python3 "$R/default/targeted.py"
   ```

   Both levels: compile **0/0**, evaluation **base 0 → HEAD 6**:
   `unIData((B #4142)) failed: expected I`.

   The numeric `dup-num-constr-tag` probe also changes **0 → 6**. This seam suppresses behavior already present in base.

2. **BLOCKING — exempt whole-array reads still change base behavior.**  
   [transform_expr.ml:1107](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1107) retains the new list lift when an exempt item has its own OCCURS.

   Concrete input: the same duplicate `A` declarations; serialize unsubscripted `A` into `B`, then accept when `LENGTH-BYTES(B) > 0`.

   Same commands, `dup-whole-serialise`: compile **0/0**, evaluation **base 6 → HEAD 0**, at both levels. This violates the explicit requirement to preserve base outcomes for exempt names.

3. **BLOCKING — threaded whole-table values change evaluation by PERFORM budget.**  
   [transform_expr.ml:1113](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1113) treats `R_override` as non-list, including a threaded table parameter.

   Concrete input: `G OCCURS 3` contains single-binding `X PIC 9 VALUE 7`; MAIN performs HELPER twice; HELPER serializes `X` into `B`; MAIN checks its byte length.

   ```sh
   TMPDIR="$R" direnv exec "$WT" python3 "$R/budget.py"
   ```

   At `-O1` and default:

   ```
   BASE: default budget ACCEPT; budget 0 ACCEPT
   HEAD: default budget ACCEPT; budget 0 exit 6
   Type mismatch: Expected integer constant
   PERFORM-CALL HELPER params=[B;X]
   ```

   The parameter retains its diagnostic kind, but loses the list representation during lifting.

Other requested checks:

- **Round-7 F1–F4 now pass.** Exempt cases preserve base values; helper-halts/two-hop refuse CBL-62 at both budgets and optimization settings; the condition-name duplicate is byte-identical and ACCEPTs.
- Reran **206 earlier probe cases**, plus LSP scripts. Every earlier difference is explained in [differences.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r8/differences.json).
- Found no additional binding-count or unguarded-emission defect. Stage-1 transformation supports the author’s explanation for mutation (c); it does not establish budget-independent value correctness.
- Rebuilt suites pass: **matrix 2919, table-field 70, remainder 10, diagnostics parity 3**.
- The matrix is **incomplete**: every invariant cell has `iselect = []`; [“redefines-member”:6297](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:6297) contains no REDEFINES; USING is only a positive control; STRING/UNSTRING cells refuse before evaluation. It catches restored G1 bindings, but misses the failures above.
- CU-229 HEAD bytes match round 10 at both levels; its eight table-related names are single-bound. Whole-program probes reject on both compilers; the seven-column probe retains the intended **6 → 0** repair.
- `search_test`, `inspect_all_test`, and LINKAGE OCCURS DYNAMIC are byte-identical to base and ACCEPT at both levels.