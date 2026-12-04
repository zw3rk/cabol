B-T0-R3: `DEFERRED-MEASUREMENT`.

The lane stopped at the S1 compile frontier. The frozen workspace has no `lake` executable on PATH, and the exact ledger argv forbids substituting `nix develop`.

Changed ACL paths:

- [Makefile](/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/Makefile)
- [run_blaster_manifest.sh](/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_blaster_manifest.sh)
- New R3 overlay, validator, Lean fragments, and bounded test scripts under `scripts/`.

Charged attempts:

- S1-2: exact invocation, exit `127` (`lake: No such file or directory`).
- S1-4 repair: same exact invocation, exit `127`.
- No S2–S5 charges were run.

Passed lightweight checks:

- Existing manifest-runner tests.
- CEK patch guard.
- Shell/Python syntax.
- Frozen input hashes.
- Default and old-log dry-run goldens unchanged.
- Prefix mode diagnostics and dry-run validation.
- `git diff --check`.

No generated Lean, artifact, receipt, bank-09 replay, commit, push, or deployment occurred. HEAD and branch remain unchanged. `.glm-wo/` was not modified.
