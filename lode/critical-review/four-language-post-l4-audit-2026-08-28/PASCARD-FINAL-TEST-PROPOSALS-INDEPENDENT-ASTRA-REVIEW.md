# APPROVE — exact PasCard comparison-repair proposals

Scope: two unapplied proposals against clean `eeb0618328ce38a3134e7e23e26c6fb1ff0ee229`. This approves their bounded test-source changes for application. It does not change the REQUEST CHANGES verdict on immutable eeb061832 in PASCARD-FINAL-TEST-COMPOSITION-INDEPENDENT-ASTRA-REVIEW.md, and does not claim an applied candidate or full gate is green.

## P3 exact-source restoration

Approve `PROPOSED-P3-EXACT-SOURCE-RESTORATION.patch`, SHA256 `90b7e8dfb29b3f6b49644f35089b8159f52edcbe48c1af7f97234795ea540923`.

The proposal restores raw uplc_program equality in artifact_equal before its call to the location-erased plan helper. This repairs the transitive weakening at every same-source callsite, while the explicit reordered-source call remains location-insensitive as approved. Existing bytes/map/structural/fingerprint/mode and semantic40→41 controls are retained.

The added paired control first passes the original same-source artifacts. It then adds only a TLocated wrapper to one artifact while keeping every other record field unchanged: artifact_plan_equal must accept that location-only mutation, but artifact_equal must raise OUnit_failure. This directly exercises the reported defect and would fail with the old helper. The real reordered-source positive also remains. No production code, general equality helper, public API or source map changes.

## Raw CPS semantic-shape consumers

Approve `PROPOSED-RAW-CPS-SHAPE-WITH-GUARD.patch`, SHA256 `842771419453f1d7971fa50ef4091196e89f58c232c2cdd0248e046a355f2664`.

I scratch-applied the exact proposal and verified it is precisely22 replacements of `match cps.body with` by `match Cabol_cps.Cps_ast.strip_locations cps.body with`, plus one new guard and its registration. Removing that guard and reversing those22 expressions reproduces the complete eeb061832 test_pascard.ml byte for byte. Thus no constructor pattern, operand, constant, branch, primitive, continuation expectation, parameter check, compile/evaluation assertion or unrelated test changes.

The existing shared strip_locations recursively removes only TLocated and preserves all semantic term constructors, names, primitive operators, arguments, order and branches. This is the correct consumer behavior for these semantic-shape assertions: Cps_builder.mli explicitly says every constructor retains even synthetic spans and consumers must handle the transparent wrapper. Lower.ml is unchanged from D04 by exact git source comparison; production locations must stay.

The added test accepts the exact unwrapped semantic tree and a wrapped version. It invokes the real Lower.to_cps builder, asserts its raw body still has a TLocated wrapper, and checks the semantic tree. A wrapped tree with the wrong Boolean must fail the same comparison. This guards against stripping an operation or accepting any wrapped shape. It does not replace origin-coordinate tests; those remain separate and unchanged.

## Independent checks and writer evidence

Both patch hashes match. Both apply cleanly to scratch copies of the exact base files. The proposal results are byte-identical to the writer's native probe sources:

- raw_cps_shape_probe_r2.ml SHA256 `6faed002350288409ed2a2936481e801a7e3b15f2edb0e6eeb07483a44a71a68`.
- p3_exact_source_probe.ml SHA256 `503236154cd171910c4455c4376176557ba8b5ac0315e13b72be1a1e64632eb0`.

Records: `/private/tmp/cabol-completion-20260908/pascard-final-test-review/followup-proposal-verification.json` and `proposal-probe-source-check.json`.

Inspected writer logs: raw-cps-shape-guard-probe-run.log passes the new guard (1 selected,408 skipped); p3-exact-source-probe-run.log passes the complete17 cases. The earlier raw22-only scratch run passes408/408 according to its log/census. Do not call the new guard run409/409. Writer reports native build/run exits0; build logs contain the existing duplicate digestif.cmi search-path warning. I did not compile or rerun the probes, and these are writer execution evidence rather than independent native gate results.

No repository edits/builds/install/full reruns, nested agents, or provider dispatch occurred during this review. Only scratch file copies and reports were written outside the worktree.

After exact application, obtain fresh candidate attestation, full general409, p3 17 and full make test-pascard under the controller's gate scheduling. Any remaining failure needs its own diagnosis; these approvals permit no broader oracle rewrite, production location removal, artifact/map publication, API expansion, D123/PREP_CEK qualification or push.

Fresh attestation follow-up: SCOPED-TEST-REPAIR-SCRATCH-ATTESTATION.json now records exact native ocamlfind/ocamlopt build and execution argv, timeout180 and OUNIT_RUNNER=sequential, plus exits0. I independently rehashed all10 listed patch/source/native-binary/log entries: all match. This strengthens binary/log provenance; I still did not rerun the native checks. Details: proposal-native-attestation-check.json.
