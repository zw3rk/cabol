**REVISE — one BLOCKING finding.** The three R4 inputs are fixed. Scalar REDEFINES destinations still have the same error-ordering defect.

**BLOCKING — CBL-68 precedes destination-base lowering**, at [transform.ml:2226](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform.ml:2226). The subsequent `bind_src` calls `redefines_splice_write`, which lowers the base through `transform_identifier` at [transform_expr.ml:3925](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:3925) and can raise.

Under `SCRIPT-PURPOSE. SPENDING.`:

```cobol
01 CURRENT-POLICY-ID PIC X(6) VALUE "ABCDEF".
01 N REDEFINES CURRENT-POLICY-ID PIC X(3).
...
MOVE "A" TO N.
GOBACK RETURNING 7.
```

Using `WT` for the reviewed worktree, `P` for the supplied r5 directory, and each supplied compiler as `EXE`:

```sh
direnv exec "$WT" env TMPDIR="$P" "$EXE" compile \
  "$P/alias-purpose-A.cabol" -O 1 -o "$P/repro.uplc"
```

Both `-O 1` and default produce:

```text
L37F: 13:11: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING. ...
R8:   13:19: error: [CBL-68] literal is 1 bytes but N is PIC X(3)...
HEAD: 13:19: error: [CBL-68] literal is 1 bytes but N is PIC X(3)...
```

Changing only `"A"` to `"ABC"` makes HEAD report the purpose error at **13:12**, confirming that CBL-68 masks an actual destination-lowering error. Alias chains and group-REDEFINES leaves reproduce it. The scalar arm also needs destination lowering before CBL-68.

[Complete input](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r5/alias-purpose-A.cabol) · [Commands and outputs](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r5/finding-evidence.json)

Verification completed:

- **R4:** nested FUNCTION, `N(IDX(0))`, and SPENDING `N(CURRENT-POLICY-ID)` now match L37F, including D4’s column adjustment. R8 still reports CBL-68.
- **Other arms/source order:** reran 172 earlier probes and added 51 probes. No additional ordering defect found; 30 source-error cases remain unchanged at both optimization levels.
- **Check-only:** 51 tracked files plus four exact-width index controls, each at both optimization levels, have **zero return-code or UPLC-byte differences** against R8 and L37F. All 14 meaningful diagnostic differences are D4 column shifts. The four controls evaluate to `XYZ` using the fixed pluc.
- **Requested suites:** **3,710 tests, zero failures or skips**, with the requested baselines. R9 passes **8/8**; against R8, exactly the three review inputs fail. `make test-register-numbers`: **34 passed**.
- **Mutation:** moved CBL-68 between array and subscript lowering in an isolated scratch archive. R9 caught it with **four failures**. Copied source restored byte-for-byte to HEAD.
- Both protected-path diffs, `git diff -- src`, and repository status are empty.

No new NONBLOCKING findings.