# Independent Senior Review — Stateful R7 Ledger-Effect `PERFORM` Loop Contract (Round 1)

- **Reviewer**: GPT-6 Astra (`codex exec -m gpt-6-astra -s read-only`)
- **Commit Reviewed**: `40f8bf061ebaed4dafe04aa131b769fc49bc2105` (`5a15d9232f..40f8bf061`)
- **Branch**: `midnight/ledger-loop-20261112`

---

**Verdict: REVISE**

Reviewed `5a15d9232f..40f8bf061` on the requested branch. No new contract or lowering defect was demonstrated. The blocking issues are missing regression coverage for the requested behavioral guarantees.

**Verification**

| Area | Result |
|---|---|
| Front end | Parsing, validation, and zero-warning check passed. |
| Lowering | Zero diagnostics. Source inspection confirms guarded 512-iteration unrolling, zero-step rejection, and accumulator versioning. |
| ZKIR v2.0, v2.1, v3.0 | Independent probes confirmed **both entry points** have `officialIrSourceJsonCandidateReady=true` and `officialIrSourceJsonCandidateBlockers=[]`. |
| Binary serialization | Scalar candidate passed for v2.0 and v2.1. Map candidate serialization is not tested. |
| Exec-IR | Structural checks passed: ready status, loop guard, scalar write, and two map-insert steps. Value-level convergence remains unverified. |
| Dune integration | Fixture dependency, workspace-relative execution, and sequential runner are configured correctly. |

**Findings**

1. **[P2] Exec-IR checks do not establish behavioral convergence.**  
   [test_midnight_ledger_loop.ml:219](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight_ledger_loop.ml:219) checks strings, while candidate checks accept any nonzero assertion count. These checks can pass with an incorrect accumulator generation, incorrect ledger value, or ineffective termination guard. Add execution through the production executor covering normal accumulation, an initially satisfied `UNTIL`, zero-step rejection, and the unroll boundary. Assert actual scalar and map ledger values.

2. **[P2] The requested map-generation and duplicate-key coverage is absent.**  
   [test_midnight_ledger_loop.ml:258](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight_ledger_loop.ml:258) tests two straight-line inserts and counts their emitted steps. It does not exercise unrolled map inserts, inspect `balances@v<N>` wires, verify key/value bindings, or test duplicate-key rejection. Distinct generation wires still resolve to the **same ledger map cell**; key uniqueness is enforced separately by the proof-output validator. Add explicit regressions for those distinctions. Also parameterize the map checks across v2.0, v2.1, and v3; currently only v2.1 is covered.

3. **[P3] Provability wording exceeds the demonstrated evidence.**  
   [r7_ledger_loop.cabol:7](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/examples/midnight/r7_ledger_loop.cabol:7) calls the contract “provable,” and [CURRENT-LIMITATIONS.md:484](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/lode/CURRENT-LIMITATIONS.md:484) says the gap is closed. The stateful/stateless distinction and candidate-readiness claims are correct. Qualify the wording to say the missing stateful example now exists and emits ready candidates; successful proving or an on-chain demo has not been established by these tests.

**Checks and limits**

The existing test executable ran with `-runner sequential -no-output-file -no-cache-filename`, selecting tests 0–5 and 7 under `timeout --kill-after=5s 180`: **7 passed, 1 intentionally excluded**, in 103.34 seconds. The excluded backend-artifact test writes files, which this read-only session prohibits.

`git diff --check 5a15d9232f..40f8bf061` passed. No fresh build, native proof, or ledger execution was performed. The working tree remains unchanged.
