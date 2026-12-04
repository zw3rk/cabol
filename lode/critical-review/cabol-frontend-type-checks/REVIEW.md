**REVISE. Five BLOCKING findings.**

1. **PIC classification rejects correctly typed runtime values** — [transform_expr.ml:2293](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:2293).

   ```
   01 X PIC X(3) VALUE "A,B".
   01 N REDEFINES X PIC 9(3).
   ```
   Comparing `N = "A,B"` and returning `7` succeeds at base, including `-O0` and `-O1`. HEAD refuses:
   ```
   pic9-redefines.cabol:16:23: error: [CBL-67] cannot compare numeric N (PIC 9(3)) with alphanumeric literal "A,B"
   ```
   Direct `PIC 9(3) VALUE "A,B"` and a subordinate REDEFINES field reproduce this too.

   Similarly, `COMPUTE N = FUNCTION EQUALS-BYTES("a", "a")` followed by `IF N = TRUE` returns `7` at base but gets CBL-66 at HEAD. The actual condition value is Bool.

2. **Qualified operands lose their qualifier** — [transform_expr.ml:2312](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:2312).

   With numeric `G1.N` and alphanumeric `G2.N`, `IF N OF G2 = "A,B"` returns `7` at base. HEAD incorrectly uses G1’s PIC and refuses with CBL-67 at `18:29`.

   Reversing those declarations exposes the opposite failure: HEAD accepts the numeric-versus-alphanumeric comparison, then pluc exits **6**:
   ```
   Type mismatch: Expected bytestring constant
   ```

3. **Decided shapes still reach ill-typed builtins, outside P1–P7** — [transform_expr.ml:2294](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:2294), [2327](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:2327), and the condition-name lowering at [3427](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:3427).

   Each input compiles successfully at HEAD; fixed pluc exits **6**:

   | Input shape | Runtime error |
   |---|---|
   | `IF FUNCTION I-DATA(1)` | `Expected bool constant` |
   | `01 N VALUE 1.` followed by `IF N = TRUE` | `Expected bool constant` |
   | `01 N VALUE 1.` followed by `IF N = "a"` | `Expected bytestring constant` |
   | `01 N PIC 9 VALUE 1.` / `88 MATCHED VALUE "a".` / `IF MATCHED` | `Expected bytestring constant` |

4. **D4 shifts an already-correct lexical diagnostic** — [parse.ml:464](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/parser/parse.ml:464), [error_report.ml:102](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/parser/error_report.ml:102).

   An `@` at line 15, character **12**, prints:
   ```
   base: lexer.cabol:15:12
   HEAD: lexer.cabol:15:13
   ```
   The lexer supplies the position after the character; adding one blindly moves the diagnostic past it.

5. **D4 misses public print sites** — [check_policy.ml:29](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/common/check_policy.ml:29), [midnight_product_commands.ml:76](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/midnight_product_commands.ml:76).

   `CHECKING FAULT-GUARDS IS OFF.` starting in column **8** still prints:
   ```
   warning: check class fault-guards is off (check-warning.cabol:7:7)
   ```
   `cabol check zeros.cabol` also prints TYPE004 at `15:11`, while `cabol compile` correctly prints `15:12` for the same input.

Exact commands, full inputs, and outputs are preserved in the scratch [reproducer](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r1/reproduce.py) and [evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r1/review-evidence.json). With `P` set to the supplied scratch directory:

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol-fecheck \
  env TMPDIR="$P" python3 "$P/reproduce.py"
```

Checks passed: CBL-66 **15**, CBL-67 **14**, CBL-68 **11**, CBL-63 **51**, CBL-57 **32**, CBL-61 **53**, CPS-call **286**, LSP parity **2**, error-ranges **8**, and Midnight **773 cases, 3 skipped**. Targeted builds succeeded. CU-174, CU-175, CU-181, and `perform_until_test` produced byte-identical UPLC versus base at `-O1` and default.

The column re-pins are +1 changes with assertions intact. The three CPS-call edits preserve their structural assertions, but do not establish runtime equivalence. No Midnight printed-column golden pin was found. The repository remains clean.