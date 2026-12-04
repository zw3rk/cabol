**REVISE — three BLOCKING findings.** The original three R2 inputs are fixed, but additional probes expose these gaps.

1. **CBL-68 preempts CBL-62 inside a subscripted destination** — [transform.ml:2232](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform.ml:2232).

   ```cobol
   01 N PIC X(3) OCCURS 2 TIMES VALUE "ABC".
   01 IDX PIC 9 OCCURS 2 TIMES VALUE 1.
   ...
   MOVE "A" TO N(IDX).
   ```

   At both optimization levels:

   ```text
   L37F: 13:25: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)
   R6:   13:26: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)
   HEAD: 13:19: [CBL-68] literal is 1 bytes but N is PIC X(3)...
   ```

   The width check runs before lowering/checking the destination’s index. The higher-precedence destination checks must finish first. Reproducer: `index.py`; exact commands and output: [index.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r3/index.json).

2. **M2 still infers scalar status from missing alias OCCURS metadata** — [transform_expr.ml:7486](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:7486).

   ```cobol
   01 X PIC X(6) VALUE "ABCDEF".
   01 N REDEFINES X PIC X(3) OCCURS 2 TIMES.
   01 H.
   05 N PIC X VALUE "A".
   ...
   MOVE "A" TO N.
   ```

   The duplicate name exempts both preceding CBL-62 checks. They therefore establish no scalar fact. Nevertheless, the synthesized alias’s `occurs = None` makes `scalar` true:

   ```text
   HEAD/R6: 15:19: [CBL-68] literal is 1 bytes but N is PIC X(3)...
   L37F:    compile rc 0
   ```

   A group-REDEFINES leaf reproduces this. This violates M2’s explicit scalar-provenance requirement; the updated F2 explanation does not cover exemptions. Reproducer: `adversarial.py`, cases `m2-alias-duplicate-66` through `69`; [evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r3/adversarial.json).

3. **The hook-Unknown gate still has a lane-36 bypass** — [transform_expr.ml:6968](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:6968).

   Under `SCRIPT-PURPOSE. MINTING.`:

   ```cobol
   IF CURRENT-POLICY-ID = 1 ...
   ```

   With `CABOL_DEBUG_OPERAND_KIND=CURRENT-POLICY-ID`:

   ```text
   CURRENT-POLICY-ID: Unknown
   CURRENT-POLICY-ID: Unknown
   ...:12:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID with numeric literal 1
   ```

   `= TRUE` similarly produces CBL-66. Both HEAD and R6 reproduce this. The comparison is ill-typed, but lane 36’s separate classification contradicts the required shared-classifier gate. Reproducer: `followups.py`; [commands/output](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r3/followups.json).

**NONBLOCKING — binding M1 limits the blanket success-preservation claim.** A LINKAGE `N PIC X` with `88 MATCHED VALUE 1`, supplied an integer datum, returns **7** on MAIN, L37F and R6; HEAD emits CBL-67 at **22:15**. This follows the explicit M1 decision because the hook reports Bytes. Accordingly, the unrestricted “no L37F-successful program refused” statement is false. [Worked input and evaluator commands](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r3/focused.json).

All probe scripts above were run as:

```sh
direnv exec "$WT" env TMPDIR="$P" python3 "$P/<script>.py"
```

Here `WT` is the reviewed worktree and `P` is the supplied `r3` scratch directory.

Verification completed:

- Original R2 cases: exact messages/columns pass; M1 changes evaluator failure to CBL-67, M2 restores L37F’s CBL-62, M3 rejects the former `B #41` result.
- Requested suites: **20, 14, 11, 36, 19, 263, 3244, 70, 3** tests respectively; **zero failures or skips**. Register check: **34 passed**.
- Round-7 suite against R6: exactly **8 failures**.
- Own mutation, treating an Unknown 88 parent as Int: **one failure**, `r7-m1-unknown`. Temporary source restored exactly.
- Matrix fixture retains its assertions and `(0,6)` pins after the exact-width change.
- **51 tracked files × two optimization levels:** zero return-code or UPLC-byte differences against L37F; 14 diagnostic differences normalize exactly to D4 columns.
- MAIN/L37F reproduce the reported subscripted REDEFINES runtime fault, including exact-width MOVE. I agree with deferring it.
- Midnight diff, tracked examples diff, `git diff -- src`, and repository status are empty.