## Verdict: request changes

The three stated HIGH defects are fixed. One related HIGH bound-consumption gap remains.

| Severity | File:line | Why | Fix |
|---|---|---|---|
| HIGH | [src/adabasic/basic_fc01_residual.ml:306](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_fc01_residual.ml:306) | FC01 retains the author’s `MAX n` as `plan.max_signatories`, but calls `signer_present_in_context` without it. The helper therefore selects `Walk_unbounded`. A beneficiary after the declared bound can still satisfy the validator. | Pass `~max_signatories:plan.max_signatories`. Add an FC01 test with eight unrelated signers followed by the beneficiary under `MAX 8`; it must reject. Preserve matching-head/malformed-tail acceptance. |

No remaining MEDIUM or LOW findings.

The reviewed fixes are otherwise correct:

- PasCard removes every older binding before rebinding.
- Karda checks the remaining counter before each non-null head, while still stopping immediately on a match.
- AdaBasic preserves an explicit `ELSE`.
- No new regression found in those three paths.

Verification:

```text
make test-backend test-pascard test-adabasic test-karda test-cardalog
exit 0

git diff --check 6b719788..HEAD
exit 0
```

Review-only; no files changed.
