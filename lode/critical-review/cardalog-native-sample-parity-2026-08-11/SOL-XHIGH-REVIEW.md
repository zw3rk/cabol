FAIL

Blocking findings:

1. Publication is not fully fail-closed. Parent paths are checked by pathname, then resolved again during staging and linking. A concurrent parent rename/symlink replacement can redirect publication. Cleanup also suppresses all removal errors and can return success with staging residue. See [cardalog_tooling.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/src/cardalog/cardalog_tooling.ml:1355) and [cardalog_tooling.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/src/cardalog/cardalog_tooling.ml:1426).

2. Gate-4 tests are incomplete. The missing-parent case does not assert the exact diagnostic or output absence. The same-target race considers JSON “complete” after checking only its schema, rather than comparing the full winner artifact with known-good evidence. See [test_public_evidence_cli.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/test/cardalog/test_public_evidence_cli.ml:385) and [test_public_evidence_cli.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-sample-native-parity-20260811/test/cardalog/test_public_evidence_cli.ml:390).

Required fixes:

- Publish relative to a stable, verified parent-directory handle or provide equivalent no-follow identity checks through staging and final linking.
- Treat cleanup failure as an error; never report success while residue can remain.
- Add parent-replacement and cleanup-failure race tests.
- Assert the exact missing-parent diagnostic and no artifact.
- Compare the same-target race winner byte-for-byte with complete serial evidence and verify all required fields/digests.

The remaining gates are supported: the shared strict classifier and legacy cost exits are intact; projections are value-compared; no PluC seam is called; the valid source is an exact move; the invalid source has located `CLOG-E2301`; ACL and attribution scans are clean. Final evidence recorded 10/10 focused tests, 34/34 tooling tests, 186 CardaLog cases with one expected PluC skip, 4/4 identity, and 13/13 portfolio. The parity audit failed only on the expected CardaLog count `8 → 10`.
