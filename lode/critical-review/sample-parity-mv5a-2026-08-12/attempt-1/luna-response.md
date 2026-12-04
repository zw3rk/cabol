Implemented the M-V5A core in the two ACL-approved files:

- [sample_parity_schema.py](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv5a-20260812/scripts/test/family/sample_parity_schema.py)
- [test_sample_parity_schema.py](/Users/angerman/Projects/zw3rk/Projects/zw3rk/cabol-sample-parity-mv5a-20260812/test/family/test_sample_parity_schema.py)

Results:

- 16/16 individual schema cases pass.
- Python compile, strict JSON parse, diff check, and v2 byte-identity checks pass.
- Generated report check passes.
- Current boundary remains 0 `example` / 16 `test-only` / 0 `absent`.
- No commit created because required repository gates are blocked by the missing ignored `dune-project`.
- `make` audit/self-test: exit 2.
- Portfolio/native identity: exit 2; Dune root unavailable.
- Direct completeness: exit 2 instead of required exit 1; it stops before reporting the 16 RED cells.
- No push occurred.

Executable profiles: AdaBasic compile/check/eval, PasCard compile/check, CardaLog native compile/check/eval, Karda compile/eval.

Planned profiles: AdaBasic native evidence, PasCard evidence, CardaLog evidence. No Karda evidence profile was invented.

Worktree contains only the two requested new files; no generated caches or unrelated changes. First residual frontier: restore the manager-provided ignored `dune-project`, then rerun the blocked gates.
