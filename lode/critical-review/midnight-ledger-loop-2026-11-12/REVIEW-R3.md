# Independent Senior Review — Stateful R7 Ledger-Effect `PERFORM` Loop Contract (Round 3)

- **Reviewer**: GPT-6 Astra (`codex exec -m gpt-6-astra -s read-only`)
- **Commit Reviewed**: `3f47a96107dbe8d4217bcc5893e79644ab30ced9` (`a785047c1f..3f47a96107`, cumulative `3ef080a659..3f47a96107`)
- **Branch**: `midnight/ledger-loop-20261112`

---

**Verdict: REVISE**

Reviewed `a785047c1f..3f47a96107`, with cumulative context from `3ef080a659`. Both R2 fixes are resolved, but the new candidate cache breaks four tests. Independent GPT-6 Astra review confirmed the findings below.

| R2 finding | Verification |
|---|---|
| **#1 — Production execution** | **Resolved.** Tests 8–13 execute emitted Exec-IR through the production bundle and compact runtime. All six passed, covering scalar/map state and both rejection codes. |
| **#2 — Public-input key binding** | **Resolved.** Both insert keys explicitly resolve to `ACCOUNT-KEY` in Exec-IR. The official-text AST independently checks the input reference, generation wires, and values `1` and `2`. |

**Remaining findings**

1. **[P2] Candidate extraction reads the wrong JSON field.**  
   [test_midnight_ledger_loop.ml:162](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight_ledger_loop.ml:162) expects `officialIrSourceJsonCandidate` to be a string, but it contains a JSON object. Consequently, every cached candidate list is empty. Tests **1–3** fail with “emits candidate files”; test **4** fails with `missing v2.0 accumulate_range candidate`. Use `officialIrSourceJsonCandidateText` and preserve the readiness check, matching the [production extractor](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/src/midnight/direct_zkir_emit.ml:14169).

2. **[P3] Runtime discovery misses Dune’s working directory.**  
   [test_midnight_ledger_loop.ml:1009](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight_ledger_loop.ml:1009) searches `../../../build/...`, while the configured Dune action runs from `_build/default`. That points outside the repository. Use `../../build/...` or explicit repository-root resolution. Otherwise, execution tests can skip despite installed dependencies; the machine-specific fallback masks this locally.

3. **[P3] Two claimed assertions are missing.**  
   The [assertion helpers](/Users/angerman/Projects/zw3rk/cabol-midnight-ledger-loop/test/test_midnight_ledger_loop.ml:1242) check rejection-code substrings but not `CompactError`, and check `memberA` but not `memberB`. Add explicit assertions to match the stated guarantees. Existing entry comparisons still establish both stored map entries.

**Verification**

Ran the existing executable with:

```text
timeout --kill-after=5s 180 _build/default/test/test_midnight_ledger_loop.exe
  -runner sequential -no-output-file -no-cache-filename
```

using repeated `-only-test 'midnight ledger loop:N'` selectors for **0–5 and 7–14**.

Result: **10 passed, 4 failed, 3 excluded; 66.74 seconds**, exit **1**. Thus, the claimed 14-test success is not reproduced.

`git diff --check a785047c1f..3f47a96107` passed. No fresh build, file-writing tests, native proof, or on-chain execution was performed. Working tree unchanged.
