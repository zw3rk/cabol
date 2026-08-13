# Sample-parity M-V8A five-RED qualification record

Date: 2026-08-13

Verdict: **DEFERRED** after two Luna attempts plus the one authorized
Sol-directed repair. No candidate product code was integrated.

## Boundary

M-V8A started from `f5f3fa8393bed5f19898383f5621126678ab7b5b` in fresh worktree
`/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv8a-20260813`, branch
`audit/sample-parity-mv8a-20260813`. The product ACL was exactly:

- `scripts/test/family/sample_parity_schema.py`
- `test/family/test_sample_parity_schema.py`

Both paths were absent at launch. Rejected M-V3 through M-V7 source was not
used. Accepted truth remains schema v2, 0 `example`, 16 `test-only`, 0
`absent`, completeness RED. No push occurred.

## Attempts

All model runs used `gpt-5.6-luna`, mode `impl`, effort `high`, with outer
2,400-second caps. The mandated adapter first exited 2 before model launch
because current Codex no longer accepts `--full-auto`; it changed no file and
did not consume an attempt. An evidence-only shim mapped that flag to
`--approve-for-me`; SHA-256
`1c5f5229047bcb860dd6a3de9428a1a6cbdf367832ef777fdd676527fa267c92`.

1. Attempt 1 produced candidate `5198100e8d8837ef79978c8810d7df29fbafaeb4`
   and worker 31/31. The corrected manager five-case harness passed 5/5, but
   source audit found forgeable snapshots, missing Arguments cardinality,
   duplicate FC identity, and incomplete digest/v2 tests.
2. Attempt 2 produced `61365b2d9990a5f986e703a89bb1e4f2b3ba0d20`
   and worker 34/34. Manager gates passed. Fresh Sol xhigh returned FAIL on
   exact diagnostic location, exact determinism, exact Success shape, and
   incomplete plan/snapshot closure.
3. The authorized Sol-directed repair produced
   `d9be800a` and worker 38/38. All manager harnesses and retained gates passed.
   A second fresh Sol xhigh review still returned FAIL on the final exact
   frontier below. Budget was exhausted, so no further repair was dispatched.

## Harness correction record

The original five-case manager harness was frozen before dispatch at SHA-256
`26afa2e7c84cca590a6487da14dd02b3bdb4ac124e8cf84c366dd6fc693967fd`.
Its first post-candidate run exposed two manager adapter errors: it passed bare
paths where the frozen binder requires complete FileFacts, and searched for a
specific test function name. These were not candidate failures. The corrected
semantic harness required the same behaviors with complete FileFacts and a
name-independent actual-report inspection; final SHA-256
`0baca9185dac2124f27fc4def5502862951925ec97ae0f2d248ac6a869bc494e`,
5/5 PASS. The corrections did not relax exact Unit argv, report path/blob/SHA,
or no-skip behavior.

The attempt-2 repair harness was initially
`0677d790e431de94181b449b8f1fc6850e5a0ef7f6661582ae5712e3f25ad29d`.
After the final repair required complete authentic snapshots, its setup was
adapted to obtain the CardaLog vector through the public generic validator;
the same opposite-Arguments assertion remained. Final SHA-256
`58ea428e9ecda1bd84ba0a062eac3c4eed27dc52283d4c136107de10cc70ccd0`,
PASS.

## Final exact frontier

The final Sol review is preserved verbatim as
[`sol-xhigh-final-review.md`](sol-xhigh-final-review.md), 2,383 bytes,
SHA-256 `eaad4fae7779ecb1e48329bd1caafc3e3b27797d9d89d4ea88c6914773e68fd6`.

Manager independently reproduced:

- public/exported `digest_authority` accepts incomplete raw group, vector,
  trial, and plan dictionaries, violating the no-shortcut boundary;
- a structurally complete vector can bind an unrelated 64-hex group digest,
  so it is not closed over an actual validated group snapshot;
- reconstructed snapshot validation accepts floating `2.0/2.0` determinism;
- manifest schema version `3.0` is accepted and normalized as integer `3`.

The concise counterexample script is outside the repository at
`/Users/angerman/Projects/zw3rk/cabol-mv8a-manager-evidence-20260813/final_counterexamples.py`,
SHA-256 `652b30a4988a65dc5755b89b8a1d333d577716c096369a7d710ac17056e3bf49`.
Its output SHA-256 is
`2c647bd0759ff068c45565eb3330427aa3418571fbf2b47d0c69b5f519fa4160`.

A future attempt must first make raw authority digest helpers private or typed,
bind each validated vector to an actual validated group snapshot/digest, and
apply exact Integer checks on every reconstructed snapshot and schema version.

## Independently observed green gates

- final product suite: 38/38;
- external five controls: 5/5;
- attempt-2 repair controls: PASS;
- first Sol repair controls: PASS;
- Python compilation, diff check, exact two-file ACL, prohibited-import scan:
  PASS;
- four v2 Git blobs and SHA-256 identities: unchanged;
- retained v2 self-test, audit, and generated identity: PASS sequentially;
- family portfolio: 13/13;
- native identity: 4/4;
- direct completeness: exit 1, `required_cells=16`,
  `non_example_cells=16`, exactly 16 entries, RED.

These greens do not override the fresh Sol FAIL or qualify the schema.

## Raw model evidence

Evidence root:
`/Users/angerman/Projects/zw3rk/cabol-mv8a-manager-evidence-20260813`.

| Run | response SHA-256 | metadata SHA-256 | stderr SHA-256 | prompt SHA-256 |
|---|---|---|---|---|
| Attempt 1 | `a0ade4f5708ffd00f3d7105b3a7dbdd131f21acd24dd70ba5fddbcd3287cabbc` | `1aceff1fb26b6821b8f4d5c050d3a865bef8fd37b847e539bac014a6cb0a4a8a` | `e940e89987f3730b8a769c5cb9db979de8ed3b7be3a41e2af7afb794f3591fe5` | `bcdc41b8dd99694d72586bae6bb37fda9bcbdaea0efa6f40137cc374e502a811` |
| Attempt 2 | `b325f67fc35ba927c875993d59e195973235429ab29ebcbfdb1aa0721d283fe8` | `d0718b5ed286d2b20d5872455625c6a077994d279006d0c917afbc9d96ba183a` | `392bf9fcb390fef1a290ca5d09fa2fb4338cab77cbe66a2cb6a79ff0c7304260` | `64d458feb43684c8617c21e4f8cfe785f783092cc361c4460fc42a9edf5aad8e` |
| Sol repair | `05b7f8c20ca8b9b60512bd4488a172f5cb61b2ab8e6f208b860b3811f749bf66` | `cdef0d16b2b5e0a3bbc7f997f65792db40bb11015e10ac23b2a9fc08a891221a` | `8184484dc3dedc211c0d60e950f0b64e07a4c73c9fe2d35e9ca1c6ae0b3c1385` | `1b870b9f7f4b397493be652338bac15dfda998f2c4df28663daf463c7267facf` |

No rejected product source is stored in this dossier. No product code was
accepted. No downstream work started. No push occurred.
