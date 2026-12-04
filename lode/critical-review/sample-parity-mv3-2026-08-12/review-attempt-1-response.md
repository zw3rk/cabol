FAIL

The current 0/16 boundary is honest, but schema v3 has several material false-green and unusable-route blockers.

## Ranked blockers

1. **Critical — vector-to-live-probe binding is disconnected.**

   [`validate_live_binding_receipts`](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:928) compares probe digest strings with vector digest strings. It never requires:

   - `probe.program_source == group.program_source`
   - `probe.runtime_binding == vector.typed_input`
   - `probe.route_version_receipt == vector.route_version_receipt`

   FC identity is checked using probe bindings at [line 479](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:479), while the execution digest is computed from the separate vector binding at [line 714](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:714).

   I reproduced this in memory. The validator accepted a probe with a different source, `bob` instead of `mallory`, and an `eval` route with a different version instead of the vector’s `evidence` route, provided it echoed the claimed digest strings.

2. **Critical — the required native typed routes cannot execute.**

   The manifest declares both `eval` and `evidence` selectors at [JSON line 6](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/test/family/language_sample_parity.json:6), but positive and negative probes are hard-coded to `eval` at [checker line 781](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:781). A valid `cardalog evidence ...` probe was rejected in my in-memory reproduction.

   Even if validation were repaired, the live runner unconditionally requires `runtime_binding.kind == "file"` at [line 1633](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:1633). Therefore `arguments` and `unit` render correctly but cannot run. This directly blocks the planned AdaBasic, PasCard, and CardaLog routes described at [work-order line 202](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:202), [line 271](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:271), and [line 333](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:333).

3. **Critical — artifact, receipt, Flat, fingerprint, cost, and determinism claims are partly ceremonial.**

   Artifact validation permits `pretty_uplc`, `compact_uplc`, and `map` to name the same file; it checks only that each template appears in `required_files` at [line 633](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:633). I reproduced a statically accepted group that counted one file as all three outputs.

   `{artifact}.map` is not expanded because rendering only recognizes whole-token placeholders at [line 426](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:426). This makes the natural retained map pathname unusable.

   Fingerprints and digests need only be nonempty objects, and Flat accepts any nonempty status at [line 644](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:644). Declared serial and parallel runs are shape-checked but not compared with live runs at [line 575](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:575). I reproduced acceptance of two declared runs with different receipts and artifacts.

   The live receipt copies fingerprint, digests, Flat state, group digest, and hard-coded `Uncosted` from the manifest at [line 1504](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:1504). Runtime outcomes and measured costs are not included in the required two serial/two parallel comparison.

   Legacy `retained_evidence` remains sample-level and may reference any probe observation at [line 889](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:889). The live final check verifies only that the named observation exists at [line 1676](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:1676). This still permits cross-group lending.

4. **High — strict classification and binding-consumption controls are absent.**

   Negative probes accept every nonzero exit at [line 327](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:327). I reproduced acceptance of exit 137 as a semantic negative. Exit 3, signals, setup failures, and other fatal states can therefore count if their output matches the declared regex. This violates the required `0 = Success Unit`, `2 = Failure`, everything else fatal rule.

   File/argument opposite-binding substitutions are never executed. Each vector runs only once at [line 1620](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:1620). Unit has no live missing-token control or source-review proof.

   The hidden-force filter at [line 37](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:37) rejects only a few literal spellings. I reproduced acceptance of `--force-outcome reject` and `--force-reject=true`.

   Artifact-group sources are restricted to a language root, but are not required to belong to that sample’s `source_paths`; compare [group validation](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:600) with [sample source validation](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:1192). A cell can therefore borrow another cell’s source.

5. **High — concurrent process cleanup is not signal-safe.**

   Worker-thread `run_checked` calls deliberately install no signal handlers at [line 1349](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:1349). The main thread has no surrounding handler while it waits on the parallel pool at [line 1528](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:1528). A signal during required parallel execution can terminate the checker while its children, started in new sessions, continue.

   [`terminate_process_group`](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:162) sends TERM/KILL but never verifies that the process group is empty after KILL. It can reap only the direct child. Thus it cannot support a general descendant-cleanup claim.

6. **High — required mutation coverage does not cover these acceptance seams.**

   The future fixture calls only static artifact/vector validation at [line 2083](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/scripts/test/family/check_language_sample_parity.py:2083). It never constructs a complete future example or exercises typed live execution. There are no red mutations for source/binding/route disagreement, `evidence` execution, non-file live routes, strict fatal classification, artifact aliasing, declared-versus-live receipts, opposite substitution, missing Unit tokens, or concurrent signal cleanup.

## Smallest sound repair architecture

- Make the group and vector the sole authorities. Derive probe source, typed binding, and route from them, or require exact structural equality before execution.

- Parse one strict canonical live receipt. Compare its source, rendered route/version, typed input, outcome, cost, artifact identities, map, fingerprint, Flat states, and both checker-computed digests. Do not accept digest echo fields alone.

- Represent output roles with distinct resolved templates such as `{artifact}`, `{artifact_compact}`, and `{artifact_map}`. Reject aliasing. Compare two serial and two parallel complete live results, including runtime receipt, outcome, cost, Flat, and all artifact bytes.

- Run `file`, `arguments`, and `unit` through one live path. Permit the exact declared `eval` or `evidence` selector. Apply file stability checks only to file bindings. Add opposite-binding and missing-token live controls.

- Require exact exit 0 plus `Success Unit`, or exact exit 2 plus `Failure`. Treat every other exit, signal, timeout, cleanup error, `Unsupported`, or non-Unit success as fatal.

- Move retained evidence to groups/vectors or derive the legacy summary from them. Require every group source to be in the sample source inventory. Add a main-thread supervisor around the parallel pool and verify direct-child reap plus process-group disappearance.

## Verified current boundary

The current inventory remains honestly RED: all 16 cells are `test-only` in the [generated matrix](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-20260812/lode/language-family/SAMPLE-CONTRACT-PARITY.md:74).

Read-only commands run:

- Static schema validation: exit 0.
- Generated Markdown identity check: exit 0.
- Completeness with probes disabled: exit 1, exactly 16 non-example cells.
- Shell wrapper syntax: exit 0.
- `git diff --check`: pass.
- In-memory mutation reproductions described above.

I did not run the self-test target, audit target, Make targets, builds, generation, or public CLIs. I made no edits. The candidate has the exact three-path ACL diff, the unchanged shell wrapper remains correct, the commit parent is the requested base, the commit has no attribution trailer, the worktree is clean, and no tracked bytecode/codegen dirt was found.
