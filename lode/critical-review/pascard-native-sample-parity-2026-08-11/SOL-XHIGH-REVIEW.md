FAIL

Blocking findings, in severity order:

1. Critical — public artifact provenance is inverted. [public_evidence.ml:405](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:405) requires the artifact and map not to exist, then [public_evidence.ml:480](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:480) publishes internally compiled bytes. The test explicitly rejects an existing public artifact at [test_public_evidence_cli.ml:383](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/test/pascard/test_public_evidence_cli.ml:383). This cannot detect a missing, mutated, foreign, wrong-version, or map-mismatched `pascard compile --source-map` output.

   Smallest repair: run public `compile` first. Make `evidence` consume the existing artifact and map as immutable inputs, exact-compare them against a private recompile, and pass that exact artifact path to PluC.

2. Critical — private source provenance is fail-open. [public_evidence.ml:415](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:415) says write failure must fail closed, but line 418 ignores the result. A partial private copy could be compiled while the report fingerprints the original bytes.

   Smallest repair: check `write_bytes` and abort before compilation on any error.

3. Critical — exclusive/no-partial publication is unsound. [public_evidence.ml:115](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:115) creates the final hard link before removing the staged file. If staged removal fails, the final exists but is not recorded for rollback. Cleanup also suppresses removal errors at [public_evidence.ml:57](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:57).

   Smallest repair: track the final immediately after linking, stage all outputs before publication, make rollback failures dominant, and fault-test that no partial output remains.

4. High — compact/map coherence is incomplete. [public_evidence.ml:84](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:84) permits both recompiles to omit map or compact output. [public_evidence.ml:456](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:456) publishes no compact sidecar and rereads only the artifact, while [public_evidence.ml:380](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:380) records only compact length and MD5.

   Smallest repair: require map and compact output, retain compact bytes at a fixed sibling path, and verify the actual retained artifact, map, and compact bytes.

5. High — process containment is not bounded or reported completely. After root exit, [flagship_process.ml:135](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/flagship_process.ml:135) sends TERM/KILL but never verifies that the group disappeared. `terminate_session` has the same gap at [flagship_process.ml:81](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/flagship_process.ml:81). The blocking exec handshake at [flagship_process.ml:197](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/flagship_process.ml:197) occurs before the timeout deadline is started. `process_result` has no cleanup fact.

   Smallest repair: start one deadline before setup, bound the handshake, verify group disappearance after KILL, and expose a typed cleanup outcome that makes evidence fail on cleanup failure.

6. High — the shared legacy runner changed behavior. The child setup at [flagship_process.ml:239](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/flagship_process.ml:239) redirects stdout and stderr but now inherits stdin. Base redirected stdin from `/dev/null`.

   Smallest repair: restore `/dev/null` on child stdin and add an exact EOF regression test.

7. Medium — cap reporting is false for stderr overflow. [public_evidence.ml:162](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:162) classifies either stream’s limit as true, then assigns that value to `stdout_capped` at line 177.

   Smallest repair: classify stdout and stderr prefixes independently and test both one-stream flood cases.

8. Medium — the invalid diagnostic oracle is circular. [test_public_evidence_cli.ml:358](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/test/pascard/test_public_evidence_cli.ml:358) derives expected output from the same internal compiler. The independently observed public diagnostic is `PC-PARSE` containing `PASC-E2001`, line 9, column 0.

   Smallest repair: pin literal exact stderr for public `compile` and `check`, including both codes, line, column, exits, and no-write behavior.

9. Medium — required negative and regression gates are absent. The seven-test suite at [test_public_evidence_cli.ml:459](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/test/pascard/test_public_evidence_cli.ml:459) does not test `Unsupported`, non-Unit success, stderr flooding, setup/cleanup failure, independent public artifact mutations, or exact legacy compile/check/parse/version behavior. Double-CBOR is checked only for existence at [test_public_evidence_cli.ml:222](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/test/pascard/test_public_evidence_cli.ml:222). No real-PluC replay evidence is present.

10. Medium — the report overstates determinism. [public_evidence.ml:396](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:396) claims `local_outcome` was compared, but only the first artifact is evaluated at [public_evidence.ml:451](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/src/pascard/public_evidence.ml:451). Available Flat and double-CBOR sidecars are not byte-compared in serial or parallel runs.

   Smallest repair: evaluate both artifacts, compare every claimed field and retained sidecar, or narrow the typed claim to what was actually checked.

The strict Unit/Failure classifier, process-status dominance for measured cost, and raw→validated→double-CBOR ordering are structurally correct, but their required test evidence is incomplete.

ACL and claims:

- Every changed/new FE path is within the exact architecture ACL.
- `.manager-pascard/**` is separate manager evidence and must not enter the FE commit.
- No new FC01/FC03/FC05 promotion claim was added.
- No R0 or `setsid`-escape cleanup claim was added.
- Diff-check and attribution scans are clean.

Matrix promotability is separate: this Unit/no-fixture lane cannot currently pass the final checker. [check_language_sample_parity.py:410](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/scripts/test/family/check_language_sample_parity.py:410) requires native `{runtime_input}` files under `examples/family/vectors/`, while no such directory exists. The controller must represent native input as typed Unit/no-fixture; the FE lane must not fabricate ScriptContext vectors.

Safe commit subset without any evidence or matrix-promotion claim:

- [wirth_arithmetic_reject.pascard](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/examples/pascard/wirth_arithmetic_reject.pascard)
- [wirth_missing_then.pascard](/Users/angerman/Projects/zw3rk/cabol-pascard-sample-native-parity-r2-20260811/examples/pascard/invalid/wirth_missing_then.pascard)

The README addition describes the rejected route and is not part of that safe subset.
