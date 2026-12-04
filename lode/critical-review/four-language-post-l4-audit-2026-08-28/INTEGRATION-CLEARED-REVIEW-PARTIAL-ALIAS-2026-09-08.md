# Independent integrated-tree review — PARTIAL

Exact base/head reviewed: `8292126228f66162baefbd1ab068c6599cde9bb1` (detached worktree `/private/tmp/cabol-integration-cleared-20260908`). No source edits. This is an early finding, not a final approval.

## Confirmed finding — P1: PasCard public profile can overwrite its source and publish conflicting outputs successfully

`src/pascard/pascard_main.ml:266` compiles then passes all user paths directly to `Atomic.publish_text_files_atomically` at line 311. `src/pascard/cli_support/cli_atomic_publish.ml:239` compares destination strings only and never includes the source in the alias check.

Actual CLI, FC00 canonical source copied into temporary files, no injected failures:

- Positive: distinct source plus five destinations exits 0; source preserved and pretty output starts `(program`.
- Negative: `--out` equals `--source` exits 0 with empty stderr; original PasCard source is replaced with generated UPLC.
- Negative: `--map /temporary/path/./out.uplc` aliases `--out /temporary/path/out.uplc`; exits 0 with empty stderr; pretty output now contains source-map JSON, not UPLC.
- Karda control: same negative invocations exit 2, preserve source, and refuse before publication; normal control exits 0.

Complete executable argv, outputs, exits and preservation observations: `/private/tmp/cabol-completion-20260908/integration-cleared-alias-probes/results.json`. Reproduction artifacts remain adjacent. Apply the six-role source/output alias preflight before compile (including canonical parent/name, symlinks and existing inode identity), then enforce +/- installed CLI cases.

D1/D2/D3 and sealed-receipt targeted checks are still running under a 600-second timeout. Census audit reports the already documented stale FC01 PasCard evidence; no census regeneration or promotion was attempted.
