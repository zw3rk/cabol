**REVISE — four blocking findings.**

R2’s exact SEARCH, FROM-boundary, and source-order reproductions are fixed. SEARCH returns integers `1`/`2` identically to BASE. The policy evidence is corrected, and the original R1 reproductions remain fixed.

Below, `R` is the reviewed worktree and `P` is the supplied r3 probe directory. The first three examples use SPENDING and numeric `WS-N`/`WS-M`. All findings reproduce at `-O 0`, `-O 1`, and default.

1. **BLOCKING: Z2 still permits later statements to suppress earlier refusals.** [transform_perform.ml:765](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_perform.ml:765)

   ```cobol
   PERFORM UNTIL FUNCTION EQUALS-BYTES(WS-N, WS-N)
       CONTINUE END-PERFORM.
   COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID).
   ```

   HEAD reports the later Minting-purpose error. Removing that statement produces the earlier `[CBL-74] EQUALS-BYTES expects a bytestring; WS-N is numeric (PIC 9(4))`. UNTIL and body lowering occur after the continuation. The documented residual violates Z2.

   Fusion also crosses this boundary: `COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N).` followed by `IF WS-M = WS-X REJECT END-IF.` reports the later classic CBL-67 at **18:22**, suppressing CBL-74. See [transform.ml:1637](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform.ml:1637).

   Evidence: `direnv exec "$R" python3 "$P/round3.py"` and `python3 "$P/fusion.py"` through the same wrapper.

2. **BLOCKING: nested PERFORM flushes before its enclosing statement finishes.** [transform_perform.ml:658](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_perform.ml:658)

   ```cobol
   IF WS-N = 0
       PERFORM VARYING WS-M FROM FUNCTION LENGTH-BYTESTRING(WS-N)
           BY 1 UNTIL WS-M > 2 CONTINUE END-PERFORM
       COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID)
   END-IF.
   ```

   BASE and L38R4 report the purpose error at **19:14**. HEAD reports CBL-74 at **18:67**. Both errors belong to the same top-level `IF`, so X4 requires the BASE error. The unconditional flush also flushes pending refusals from preceding nested statements.

   Evidence: `round3.py`, cells `nested-from` and `nested-pending`.

3. **BLOCKING: continuation error handling replaces same-statement BASE errors.** [transform_utils.ml:151](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_utils.ml:151)

   ```cobol
   PERFORM UNTIL TRUE CONTINUE END-PERFORM.
   COMPUTE WS-M = FUNCTION ADD-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-N), CURRENT-POLICY-ID).
   ```

   BASE and L38R4 report the purpose error at **18:12**. HEAD reports CBL-74 at **18:75**. `lane38_lower_rest` catches the BASE exception and raises the pending refusal from that same `COMPUTE`. This reintroduces R1’s precedence defect after a preceding no-op PERFORM. Handler and classic-CBL-67 variants also reproduce.

   Evidence: `round3.py`, cells `rest-same-expr`, `rest-handler`, and `rest-classic`.

4. **BLOCKING: Z4 bypasses the shared classifier and contradicts its hook.** [transform_expr.ml:5857](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:5857)

   Under MINTING:

   ```cobol
   MOVE 1 TO CURRENT-POLICY-ID.
   COMPUTE WS-M = CURRENT-POLICY-ID + 1.
   ```

   HEAD’s hook reports only `CURRENT-POLICY-ID: Unknown`, yet HEAD refuses at **18:27**:

   ```text
   [CBL-75] arithmetic operand is a bytestring (CURRENT-POLICY-ID); COMPUTE needs numbers
   ```

   `lane38_builtin_ignoring_kind` replaces the shared answer independently. Z4’s read distinction must be represented in the shared classifier so its hook agrees with the refusal.

   Evidence: `direnv exec "$R" python3 "$P/extra.py"`. BASE compiles; fixed pluc exits **6**, `Type mismatch: Expected data constant`.

Validation completed:

- Explicit HEAD build passed; MD5 matches HEADL.
- Requested suites: **3,888 tests, zero failures/skips**; register tests: **34 passed**. Command: `direnv exec "$R" python3 "$P/run_suites.py"`.
- P1–P6: **18 exact message/span assertions passed**. Near misses: **42 identical UPLC/pluc comparisons**.
- LSP argument ranges passed for nested, qualified, and subscript-index cases.
- **138 additional write/value comparisons** found no further W1 failure. Unsupported requested spellings parse-refuse on both compilers.
- Disabling CBL-74 in a scratch copy caused one expected test failure; restored source passed all 19 tests.
- **120 tracked files × two settings: zero differences.** Requested Midnight/examples diffs are empty.

Repository unchanged; `git diff -- src` is empty.