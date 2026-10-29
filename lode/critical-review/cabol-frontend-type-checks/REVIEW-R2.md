**REVISE — three BLOCKING findings.**

1. **CBL-67 misses implicit 88-level comparisons** — [transform_expr.ml:8142](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:8142).

   ```cobol
   01 N PIC X VALUE "a".
   88 MATCHED VALUE 1.
   ...
   IF MATCHED
       GOBACK RETURNING 7
   ELSE
       GOBACK RETURNING 8
   END-IF.
   ```

   HEAD, R5 and L37F compile successfully at `-O 1` and default. The hook reports `N: Bytes`; fixed pluc exits **6**:
   ```text
   Type mismatch: Expected integer constant
   ```
   The equivalent explicit `IF N = 1` correctly gets CBL-67. The condition-name path classifies its constant but never checks it against the proven parent kind.

2. **CBL-68 preempts CBL-62 for an OCCURS alias** — [transform.ml:2057](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform.ml:2057), [transform_expr.ml:7373](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:7373).

   ```cobol
   01 X PIC X(6) VALUE "ABCDEF".
   01 N REDEFINES X PIC X(3) OCCURS 2 TIMES.
   ...
   MOVE "A" TO N.
   ```

   At both optimization levels:
   ```text
   L37F: 13:23: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)
   R5:   13:24: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)
   HEAD: 13:19: error: [CBL-68] literal is 1 bytes but N is PIC X(3)...
   ```
   A group-REDEFINES leaf with OCCURS reproduces this. The synthesized alias descriptor omits OCCURS metadata, passes the scalar gate, and fires before the destination’s CBL-62 check. This violates the binding precedence and exposes a gap in the F2 constructor audit.

3. **CBL-68 silently exempts subscripted destinations** — [transform_expr.ml:7368](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:7368).

   ```cobol
   01 N PIC X(3) OCCURS 2 TIMES VALUE "ABC".
   ...
   MOVE "A" TO N(1).
   GOBACK RETURNING N(1).
   ```

   HEAD, R5 and L37F compile and evaluate successfully at both levels:
   ```text
   (program 1.1.0 (con data (B #41)))
   ```
   The written element contains one byte despite its PIC X(3). Array operands fall through the shared resolver to `R_unknown`, so the width check receives no descriptor. Unknown leniency applies to CBL-66/67, not CBL-68. The corresponding one-byte `VALUE` is refused, so this exemption does not mirror the VALUE rule.

Full inputs, commands and results are in [extra.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r2/extra.py) and [extra.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r2/extra.json). With `P` set to that scratch directory, the reproduction command is:

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol-fecheck \
  env TMPDIR="$P" python3 "$P/extra.py"
```

The original R1 inputs now behave as decided:

| R1 finding | Rechecked outcome |
|---|---|
| 1 | Safe alias/group-alias and computed-Bool cases return **7**, byte-identical to L37F. Invalid numeric VALUE gets CBL-76. |
| 2 | Qualified bytes case returns **7**; numeric mismatch gets CBL-67. |
| 3 | I-DATA condition gets CBL-66; PIC-less numeric cases remain Unknown and preserve L37F’s runtime faults; numeric-parent 88 case gets CBL-76. |
| 4 | Invalid characters at columns **1** and **12** print those columns exactly. |
| 5 | Check warning now prints **7:8**. `cabol check` remains unresolved below. |

**NONBLOCKING for this lane: the explicitly deferred Midnight-owner D4 fix remains open** — [midnight_product_commands.ml:77](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/midnight_product_commands.ml:77). For `MOVE ZEROS TO N` starting in column 12, `compile` prints TYPE004 at **12:12**, while `check` prints **12:11**. Thus global D4 is still incomplete.

All requested suites passed: CBL-66 **20**, CBL-67 **14**, CBL-68 **11**, homonyms **36**, invariant **263** with L37F enabled, R13 operand matrix **3244**, R13 table-field **70**, and LSP parity **3**; no skips. Additional fixture, precedence, deferred, CPS-call and diagnostic suites passed. The 23 re-pins retain their assertions; R5 reproduces exactly the reported four homonym failures.

I found no tested CBL-66/67 refusal of a hook-Unknown named operand or an L37F-successful program. Scalar CBL-68 messages, exemptions and variable MOVE behavior passed. The mutation disabling its width refusal caused **five test failures** in a temporary source copy; that copy was restored.

The 51-file tracked sample at both optimization levels had **zero return-code or UPLC-byte differences** against L37F. Rejection differences were D4 columns. Midnight diff, `git diff -- src`, and repository status are empty.