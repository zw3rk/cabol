**REVISE — one BLOCKING finding.** The compiler fix passes; the setup-error guard remains incomplete. Repository unchanged.

**BLOCKING — older matrix runners can still accept evaluator setup failures.** [reg_CBL62_operand_matrix.ml:5723](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:5723), also `:3003–3005` and other parity paths.

The guard at `:6057` protects invariant cells only. Older runners call `eval_uplc` directly and compare exit codes, allowing **2 = 2** to pass.

Concrete case: `matrix redefines subscript parity`, which executes `MOVE X(2) TO N` over the existing REDEFINES fixture. My scratch compiler wrappers forward compilation, then inject `INVALID-UPLC-PROGRAM`. Evaluation still uses the required fixed pluc.

Command, under the specified direnv with `TMPDIR="$R"`:

```sh
python3 -u "$R/guard_checks.py"
```

Evidence:

```text
fixed pluc malformed-program status 2
Parse error: Expected LPAREN but found NAME

guard-parity-control exit 0
guard-parity-malformed-program exit 0
OK: Cases: 3243 Skip: 3242

guard-invariant-malformed-program exit 1
pluc setup failure (status 2), not run-time evidence
```

Thus the older parity test passes without runtime evidence. Put the setup-error rejection in shared `eval_uplc`, covering every runner. [Reproducer](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r10/guard_checks.py).

The remaining requested checks passed:

- **R9 COUNT finding fixed:** `gated_helper.py` reports all three programs byte-identical to base, compile/eval **0/0**, at both levels and budgets.
- **Gate move correct:** extracted `unwrap_integer_arg_if_linkage` is byte-verbatim base. Across 36 tag probes, exempt tags preserve base bytes at both levels/budgets. Single LINKAGE integer tags receive the intended G4 repair; bytes/list tags still fault. WS integer tags accept and bytes tags fault as base.
- **Audit samples:** `src_unwrap_primop`, `transform_move_corresponding`, `build_var_init_list`, and new kind helpers gate new behavior. No additional misplaced gate found.
- **Fixed match-byte cells:** three exempt cells remain **6/6**; single bytes is **0/0**; single string-source is **6/6**; single move-destination is **base 6 → HEAD 0**, the intended G3 bytes-wrap repair. All except that repair are byte-identical. No exit-2 pins remain.
- **Adversarial script:** only the 12 single-G/X/A paragraph variants differ from base. G plain/chain changes **6 → 0**; the others preserve outcomes with G1 emission changes. MATCH+CONSTR remains byte-identical, **0/0**.
- **Spot checks:** duplicate G/X/A programs are byte-identical at both levels. CU-229 reproduces HEAD `40852b28…` / **3,619,261 bytes** and `92c4c9b8…` / **1,364,806 bytes**.
- Rebuilt compiler and matrix executable with the required bounded, single-job build. All **10 selected matrix cells** passed; the malformed invariant control failed as intended.