# H1 Stage 1 gate result

Candidate: `3c00f209630c1fac17757391d7362a8c52efe23b`

The controller held the serialized campaign build lease for all commands below.

```sh
timeout --kill-after=10s 190 python3 -B test/family/host_evidence/h1_contract/run.py --contracts --evidence-dir /Users/angerman/Projects/zw3rk/cabol/lode/critical-review/shared-host-evidence-h1-stage1-3c00f2096-controls-2026-09-15/raw-controls
timeout --kill-after=10s 180 make -j1 host-evidence-build
timeout --kill-after=10s 300 make -j1 test-host-evidence-syntax
timeout --kill-after=10s 240 make -j1 test-host-evidence-checker
```

Results:

- Stage 1 contracts: 47 tests passed in 8.462 seconds.
- Host-evidence build: passed.
- Syntax contracts: 13 tests passed with 2 expected failures; 4 additional tests passed.
- Independent checker: 1 test passed.
- Every command exited 0.

The `raw-controls` receipt identifies itself as `evidence_kind=raw-controls` and `qualification=not-evaluated`. It does not claim H1 completion, H2, H3, or product qualification. This gate result is candidate evidence pending independent review.
