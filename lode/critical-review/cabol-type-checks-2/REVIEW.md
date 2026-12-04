**REVISE — five blocking findings.**

Commands below use `R` for the worktree and `P` for the designated `r1` probe directory. Run each through `direnv exec "$R"`.

1. **BLOCKING: W1 preserves a false proof.** [transform_expr.ml:4330](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:4330)

   ```cobol
   MOVE FUNCTION ADD-INTEGER(1, 2) TO WS-N.
   SET WS-N TO TRUE.
   COMPUTE WS-M = FUNCTION BYTESTRING-TO-INTEGER(WS-N, "a").
   ```

   With `WS-N PIC 9(4)`, HEAD reports `WS-N: Int` and refuses with CBL-74. BASE accepts and pluc returns unit at all three optimization settings. A `GOBACK RETURNING WS-N` variant returns `(con bool True)` even on HEAD. The write collector misses the Boolean SET fallback; W1 exposes that omission.

   Evidence: `python3 "$P/refined.py"`; also reproduced inside conditionals and loops. L37F and L38R2 accept the minimal condition variant.

2. **BLOCKING: the new Utxo proof ignores writes that shadow the built-in.** [transform_expr.ml:4953](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:4953)

   ```cobol
   MOVE "a" TO CURRENT-SPENDING-UTXO.
   COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(CURRENT-SPENDING-UTXO).
   ```

   BASE compiles and evaluates to unit. HEAD classifies the later read as `Utxo` and reports `[CBL-74] LENGTH-BYTESTRING expects a bytestring; CURRENT-SPENDING-UTXO`. This reproduces at `-O 0`, `-O 1`, and default, including Boolean SET and numeric COMPUTE variants.

   Evidence: `python3 "$P/builtin_writes.py"`.

3. **BLOCKING: missing call spans disable CBL-74.** [transform_expr.ml:5594](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:5594)

   ```cobol
   IF FUNCTION EQUALS-BYTES(WS-N, WS-N)
       ACCEPT
   ELSE
       REJECT
   END-IF.
   ```

   HEAD compiles with the hook reporting `Int`; pluc exits 6: `Type mismatch: Expected bytestring constant`. Adding `= TRUE` produces the expected CBL-74. Bare IF, NOT, and PERFORM UNTIL variants bypass the check at every optimization setting.

   Evidence: `python3 "$P/bare_calls.py"`.

4. **BLOCKING: new refusals still mask BASE lowering errors.** [transform_expr.ml:8036](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:8036), [transform.ml:2391](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform.ml:2391)

   Two examples, reproduced at all three settings:

   - `FUNCTION ADD-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-N), CURRENT-POLICY-ID)` under SPENDING: BASE reports the Minting-purpose requirement; HEAD reports CBL-74.
   - `ADD TRUE TO WS-N NOT ON SIZE ERROR MOVE 1 TO LINK-N END-ADD`, with `LINK-N` in LINKAGE: BASE reports CBL-57; HEAD reports CBL-75.

   CBL-74 also masks the unsupported qualified MOVE destination error.

   Evidence: `python3 "$P/targeted.py"`.

5. **BLOCKING: P1 points at the call, not the argument.** [transform_expr.ml:5591](/Users/angerman/Projects/zw3rk/cabol-typecheck2/src/cps/transform_expr.ml:5591)

   The reconstructed P1 reports `15:17`; its argument occupies **15:44–15:48**. LSP reports `(14,16)–(14,48)` instead of `(14,43)–(14,47)`. The parser already records the exact argument span in `read_operand_spans`; the “no argument spans” explanation is incorrect. Tests currently pin the wrong call span.

**NONBLOCKING:** the W2 re-pins are justified, but their `Refuse` assertions check only the code, omitting the requested exact message/span pins. See [reg_CBL37_unknown_is_main.ml:614](/Users/angerman/Projects/zw3rk/cabol-typecheck2/test/reg_CBL37_unknown_is_main.ml:614).

Validation completed:

- Explicit HEAD build succeeded; compiler MD5 matches `HEADL`.
- All requested suites passed: **3,849 tests**, including CBL-62 **3,244 + 70**, lane-37 **263**, and LSP parity. Register check: **34 passed**.
- P1–P6 refuse at all three settings; P2–P6 messages/spans match. **39 near-miss comparisons** have identical UPLC and pluc verdicts.
- W3 fresh destinations faithfully isolate the argument checks; original self-write variants remain Unknown and BASE-identical. The h74-alias re-pin is justified.
- **120 tracked files × two settings: zero differences.** Requested Midnight and examples diffs are empty.
- Scratch mutations were caught: disabling W1 caused five failures; exempting qualified operands caused two.

Repository unchanged; `git diff -- src` is empty.