**REVISE — four blocking findings remain.**

- **BLOCKING — later same-record duplicates escape the declaration rule.** [transform_expr.ml:2998](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:2998) checks only the record containing the global second declaration. With `G.N=1`, `H.N=2`, `J.A.N=3`, `J.B.N=4`, HEAD compiles `GOBACK RETURNING N OF A OF J` and returns **4**. The second declaration inside J must receive CBL-77. L39R5 returns 3; BASE2 returns 4. Input: `third-record-1.cabol`.

- **BLOCKING — CORRESPONDING’s classifier disagrees with its new path matching.** [transform_expr.ml:4958](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:4958) still pairs leaves by name alone. With `G.A.N PIC X(3)="ABC"` and `H.B.N PIC 9(3)=42`, `MOVE CORRESPONDING G TO H` correctly copies nothing, but falsely drops H.N’s Int proof. Following `STRING N OF B OF H ...` reports hook **Unknown** and faults with **`Type mismatch: Expected bytestring constant`**. BASE2/L39R5 return **`"042"`**; removing MOVE also returns `"042"` on HEAD. This is a runtime and D1 regression. Input: `corr-class-True.cabol`.

- **BLOCKING — an 88’s check still classifies another declaration’s parent.** [transform_expr.ml:6785](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_expr.ml:6785). For `G.N PIC 9 VALUE 1; 88 READY VALUE 1` and `H.N PIC X VALUE "A"`, `IF READY` falsely reports **CBL-67**, citing H.N’s PIC X. The corrected read denotes G.N. Both `IF N OF G = 1` and renaming H.N ACCEPT. This pre-existing check mismatch remains within C2/A3’s required scope. Input: `own88-pic.cabol`.

- **BLOCKING — nested CORRESPONDING still writes unused storage.** [transform.ml:7244](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:7244). With `G.A.N=1`, `H.B.N=2`, `MOVE CORRESPONDING A TO B` followed by returning `N OF H` yields **2**, expected **1**. Generated bindings use `A_q_N`/`B_q_N`; storage uses `G_q_N`/`H_q_N`. This also exists on BASE2/L39R5, but remains a silent wrong value for an allowed cross-record shape. Input: `nested-corr.cabol`.

All four reproduce at **`-O 1` and default**, using the fixed pluc. With `S` as the specified r4 scratch directory and `WT` as the worktree:

```sh
TMPDIR="$S" direnv exec "$WT" python3 "$S/verify4.py"
```

The [inputs, harness and results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r4/verify4.json) remain in scratch.

The original R3 reproducers now satisfy the narrowed decision; cross-record loop twins return 1. R1/R2 reproducers remain fixed or receive the new declaration refusal. The later CBL-77 masking an earlier unknown-CALL error still follows the ordered pre-pass policy.

Verification: explicit HEAD CLI build passed, MD5 `c8fb2a0ca66db396c15463a63b719218`. All **31 requested suites passed: 4,356 tests, zero skips**. Register checks passed. Fourteen sampled programs matched BASE2 byte-for-byte at both settings. CLI/LSP ambiguity spans agreed. Disabling the declaration check in scratch caused **28 failures**; source was restored exactly. Re-pin review found no additional assertion weakening. Protected-path diffs, `git diff -- src`, and checkout status are empty.