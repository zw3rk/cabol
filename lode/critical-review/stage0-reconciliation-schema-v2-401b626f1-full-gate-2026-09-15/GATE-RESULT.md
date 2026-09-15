# Stage 0 reconciliation schema v2 full gate

Candidate: `401b626f1ac1cb296899e424bbb080b2e7aedc9f`

The controller ran the official repository target in the clean schema worktree after the focused Astra acceptance. No other campaign build was active.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 150 \
  make -j1 test-locked-surface-reconciliation-schema
```

Result: exit `0`.

- Legacy migration-ledger schema: 48 tests passed in 0.027 seconds.
- Occurrence schema v2: 91 tests passed in 51.103 seconds.
- The target's own occurrence-suite limit remained 120 seconds.
- Expected refusal diagnostics were printed by negative CLI fixtures.
- No timeout, Dune, Lean, frontend, generation, integration, push, or deployment ran.

After the gate, the candidate remained at the exact reviewed SHA with an empty Git status. The controller's protected migration ledger remained byte-identical at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
