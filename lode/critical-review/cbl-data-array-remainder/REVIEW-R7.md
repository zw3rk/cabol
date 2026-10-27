**REVISE — four BLOCKING findings.** Reviewed `9ffb9afa4..6737c11a2`. Repository remains clean.

Probe commands below use `TMPDIR="$R" direnv exec "$WT"`, where `WT` is the supplied worktree and `R` is the [round-7 scratch directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r7). Scripts use the mandated baseline and fixed pluc.

1. **BLOCKING — exempt names still change successful evaluation into faults.**  
   [transform_expr.ml:1978](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1978) filters the diagnostic kind while retaining the earlier G1 list-valued term. [The changed test:4623](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:4623) explicitly omits HEAD evaluation.

   Concrete input: `G` contains scalar `X VALUE 8` and nested `T OCCURS 3 TIMES` containing another `X VALUE 7`; execute `IF X OF G = 7 ACCEPT ELSE REJECT END-IF`.

   Command: `python3 "$R/run.py"`; also `python3 "$R/default_check.py"`.

   ```
   qualified-ambiguous-missed: compile base/head 0/0; eval 0/6
   HEAD: Type mismatch: Expected integer constant
   ```

   This reproduces at `-O1` and default. **Yes, it is a regression against the specified baseline**, despite originating in earlier G1 work. Further base-ACCEPT/HEAD-fault cases include `qualified-table-missed`, duplicate column names, a pattern binder elsewhere, SEARCH/MAP binders elsewhere, and a copybook-expanded duplicate. Commands: `new_probes.py` and `binder_probes.py`.

2. **BLOCKING — potential parameters exempt names that have only one binding.**  
   [transform_expr.ml:852](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:852) treats two PERFORM sites as sufficient.

   Input: one table subordinate `X`; MAIN performs HELPER twice; HELPER contains `IF X = 7 ACCEPT ELSE REJECT END-IF`. HELPER cannot become a function because it halts, so no parameter binding exists.

   Command: `python3 "$R/new_probes.py"`.

   ```
   helper-twice-halts: compile base/head 0/0; eval 0/6
   ```

   HEAD should issue CBL-62. With zero budget and punt tracing, HEAD confirms: `body can halt (GOBACK/ACCEPT); pasted verdict preserved`. Small, below-budget helpers are also incorrectly exempt.

3. **BLOCKING — parameter-reference closure misses deeper callees.**  
   [transform_expr.ml:842](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:842) repeatedly reads `own_refs`, rather than the growing closure.

   Input: MAIN performs AA twice; AA performs BB; BB performs CC; CC executes `COMPUTE N = X + 1`.

   Command:

   ```
   env PROBE_SUFFIX=-forced CABOL_DEBUG_PERFORM_CALL_BUDGET=0 \
     CABOL_DEBUG_PERFORM_CALLS=1 CABOL_DEBUG_PERFORM_PUNTS=1 \
     python3 "$R/new_probes.py"
   ```

   ```
   BASE: PERFORM-CALL AA params=[N;X]; compile 0; eval 0
   HEAD: compile 1; CBL-62 at helper-two-hop.cabol:30:19
   ```

   Thus an actual function-parameter name is refused.

4. **BLOCKING — condition-name declarations are not counted.**  
   [transform_expr.ml:438](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:438) records `ConditionName` without incrementing its binding count.

   Input: table subordinate `05 X PIC 9 VALUE 7`, plus `01 FLAG PIC 9. 88 X VALUE 1.`, then `COMPUTE N = X + 1`.

   Command: `python3 "$R/new_probes.py"`.

   ```
   duplicate-condition-name: BASE compile 0, ACCEPT
   HEAD compile 1: [CBL-62] X ... use X(n), at 24:19
   ```

   `X` is declared twice and must be exempt.

Verification results:

- Round-6 `shadow.py`: all seven cases compile and ACCEPT on both compilers. Flat-alias MOVE source/destination are byte-identical.
- Rebuilt suites pass: matrix **2891**, table-field **70**, remainder **10**, diagnostics parity **3**. Earlier merge/LSP probes also ran.
- Single-binding example, full-width REDEFINES alias, and loop read still refuse at their operand locations.
- All five direct CBL-62 raising call sites have exemption guards; I found no unguarded emission. Case folding and copybook-expanded duplicates work. Accumulators/caches are not explicitly counted.
- Changed diagnostic expectations generally match the exemption decision; compile-only qualified/function tests fail to establish required value parity.
- `search_test`, `inspect_all_test`, and LINKAGE OCCURS DYNAMIC: byte-identical at default and `-O1`; both ACCEPT.
- Remaining rerun differences are explained individually in [differences.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r7/differences.json): intended CBL-62 refusals/precedence, earlier G1–G3 indexed fixes, or earlier G1 byte changes with unchanged verdicts.