PASS

BLOCKERS: none. First blocker file/line: N/A.

- Base/tip are exact: `9ca7a04bceafcc44958b984d5ae3274dd6ae82db` → `59e39a3897ba3b4ffca870b6109a64cf334ccb84`, one direct child commit.
- ACL is exact: six requested test files only, `+245/-15`. `git diff --check` passes. No attribution trailers.
- Canonical ScriptInfo comes from `Cabol_kernel.Sc_fixture.to_script_context_data`; the source helper emits Spending tag `1` with `[TxOutRef; Maybe Datum]`. All owned stale Spending placeholders are removed. The remaining `Constr 0 []` values in `test_karda.ml:7112` and `:7308` are deliberate malformed whole ScriptContexts.
- FC01, FC03, and FC05 each test all five required ScriptInfo failures. Replacement preserves outer context, TxInfo, and redeemer. `Eval_reference.is_failure` matches only actual `Failure`.
- FC05 separately proves canonical Claim and Cancel acceptance, malformed rejection through both actions, and distinct unknown-action rejection.
- Business matrices, expected outcomes, caps, baselines, fingerprints, costs, and PluC presence policy are unchanged. Classification was strengthened where needed.
- Real PluC succeeded with positive units:
  - FC01: CPU `20556294`, memory `80603`
  - FC03: CPU `29560977`, memory `124661`
  - FC05 Claim: CPU `28556538`, memory `116831`
  - FC05 Cancel: CPU `17525340`, memory `71955`
- Independent bounded run passed all focused suites: `7`, `8`, `8`, `10`, `242`, and `14` tests. Outputs, fingerprints, baselines, and PluC costs match the manager rerun, supporting determinism.
- Complete initial, repair, review-prep, clean-base, and independent manager logs were inspected. Native identity has only the documented controller-owned Karda FC03 failure. Parity remains `0/16 example`, `16/16 test-only`, `0/16 absent`.
- Final status has no tracked dirt; only the four manager/work-order files are untracked.
- Claim remains correctly limited to the Karda S-02 fixture migration. It is not integrated and does not close S-02 or parity. No push.
