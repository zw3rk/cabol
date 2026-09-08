**PasCard alias umask repair — independent cleared re-review**

2026-09-08 KST. **Verdict: APPROVE, strictly for the three scoped commits below.**

The prior P2 restrictive-umask defect is repaired. The private probe remains usable under the inherited mask, completes both cleanup attempts, and returns errors through the controlled preflight path. The two private temporary-file repairs preserve owner access through owned descriptors and close the reserve/reopen failure exposed by the positive `0300` case. I found no blocking defect in this scoped delta.

This review compares immutable base `d0e6a04ebb3d9956e18c0bcf1bd3606e31891bab` with candidate `b474c0136249fd7770815deb937cda9f1883dd94`, and approves only:

| Commit | Reviewed change |
|---|---|
| `2c6af358d4d5284b228b57aad49e04a1d33d36b6` | Sixteen installed-CLI child-umask regression/control cases |
| `8652a912e34c293b8db0ddc74e445635bc2f1cea` | Private alias-probe access and controlled cleanup |
| `b474c0136249fd7770815deb937cda9f1883dd94` | `pluc_flat_encode` and `unique_path` temporary ownership/access repair; test child `TMPDIR` and failure detail |

Source inspection used `git show`, `git diff`, and other read-only git object queries. The four scoped files have no intervening changes from other commits in the comparison. Other RB01, UP01, B05, D04-pin, and scheduling changes are excluded. This is neither a whole-module verdict on `product_compile.ml` nor approval of the candidate tree. Root `CLAUDE.md`, the supplied authority, and `lode/critical-review/four-language-post-l4-audit-2026-08-28/PASCARD-CASEFOLD-ASTRA-CLEARED-REVIEW.md` were read. No applicable `CONTEXT.md` exists along the reviewed paths or in the candidate tree. The review dispatch header records `gpt-6-astra`, reasoning `xhigh`; no reviewer was nested and no model-provider job was dispatched by this review.

**Probe ownership, cleanup, and precedence.**

All source line numbers below refer to the immutable candidate.

At `src/pascard/pascard_main.ml:306–322`, `Filename.temp_dir` exclusively creates a random directory with requested mode `0700`. The inherited umask can remove bits during creation; the new `chmod probe_dir 0700` restores owner access on that newly owned directory only. It does not change the user's parent, source, or destinations. There is no global `umask` change. The leaf is exclusively opened with requested mode `0600`. Its descriptor is closed before lookup. It needs neither readable file contents nor a second open: filesystem identity is determined by `stat`, with search access supplied by the private directory. Thus masking all leaf permission bits does not invalidate the probe.

At lines 310–338, ordinary `Sys_error` and `Unix.Unix_error` failures are converted to `Error`. The code evaluates the probe result, leaf removal, and directory removal separately. It attempts `rmdir` even after failed `chmod`, leaf creation, or unlink. An absent leaf is harmless. The selected error order is the probe operation first, then leaf cleanup, then directory cleanup. The old throwing `Fun.protect` finalizer is gone, so the demonstrated `Fun.Finally_raised` escape and skipped `rmdir` no longer occur. Actual refusal by the filesystem to remove a resource cannot guarantee physical cleanup; it now produces a controlled error after both attempts.

`paths_alias`, role ordering, and the public compile path from line 340 onward are byte-identical to the base. Existing identity checks, symlink/hard-link handling, actual filesystem case/normalization comparison, and existing-file behavior remain intact. Preflight still precedes source compilation at lines 409–416. Equivalent destinations retain the exact alias refusal even with malformed source. Distinct malformed source retains the family diagnostic before blueprint generation or publication.

**Temporary-file lifecycle and publication behavior.**

At `src/pascard/product_compile.ml:3774–3806`, each `Filename.open_temp_file` returns an exclusively created file and its live output channel. `fchmod` operates on that owned descriptor and sets `0600` before any later process or input channel reopens the file. Input text is written through the original channel and explicitly closed, so buffered contents reach the file before `pluc` reads it. The reserved output channel is closed before shell redirection. The nested protection scopes close and remove both temporary files on success and on ordinary creation, permission, write/close, command, or read failure. Failure while acquiring the second file still unwinds the first file's protection scope. Binary reading uses `In_channel.with_open_bin`.

The finalizers use `close_out_noerr` and catch `Sys_error` from removal. They therefore preserve the primary ordinary error instead of replacing it with `Fun.Finally_raised`. Local OCaml 5.3.0 source confirms that repeated `close_out_noerr` safely catches both flush and close errors. The outer handlers return controlled `Error` values for ordinary file and Unix errors. The `pluc` command, quoting, nonzero-exit message, empty-output message, and downstream blueprint construction remain unchanged. Missing-output/read errors are now controlled errors. Temporary removal remains best effort if the filesystem itself denies removal; this review does not claim recovery from an externally disabled parent or storage failure.

At `src/pascard/cli_support/cli_atomic_publish.ml:24–35`, `unique_path` keeps its exclusive reserved path, uses the returned descriptor for `fchmod 0600`, and closes its empty channel before returning. On a permission failure it closes the channel, removes the just-acquired path, and converts a raw Unix error to `Sys_error`, which both existing acquisition paths already handle. It never reopens or changes the mode of a supplied destination. Existing destination backups still move the original inode; their metadata is not chmodded by this change.

The file from `let write_text` onward is byte-identical to the base. Same-directory staging, backup acquisition, rename order, rollback ownership, destination restoration, cleanup policy, and transaction error precedence are unchanged. Only `unique_path` changes. Likewise, all of `product_compile.ml` outside `pluc_flat_encode` is byte-identical. No `.mli`, public API, CLI grammar, or schema change is part of these commits. The supplied ordinary-repair authorization applies; no new API decision is needed.

**Test preservation and paired coverage.**

I mechanically removed only the added umask test definition and suite entries and restored the old `run_profile` wrapper. The resulting test file is byte-identical to the base: all **107 old cases and their assertions are preserved**. The installed alias Dune stanza is also byte-identical. It depends on `%{bin:pascard}`, sets `PASCARD_INSTALLED_CLI`, and uses sequential OUnit execution.

The new **16 cases** are `0022/0077/0100/0300 × distinct/case-variant × valid/malformed`. Fixture parents and sentinels are created before the child shell sets its mask. `TMPDIR` points only that child at the fixture root, making blueprint temporary residue visible to the exact directory-entry assertion. The parent test process's umask is unchanged.

Each case measures the filesystem's spelling behavior before invoking the CLI. Equivalent spellings require exact alias stderr, empty stdout, and exit 2. Distinct malformed source requires the family diagnostic, exit 2, and no fatal exception. Distinct valid source requires exit 0, empty stderr, distinct fresh inodes, and all five artifacts nonempty. Source and unaffected sentinels are checked byte-for-byte. The exact final directory set catches premature publication or probe/stage/backup/blueprint residue; successful fresh outputs are explicitly removed before that comparison. These are behavior and lifecycle assertions, not artifact-byte qualification.

**Preserved writer evidence and provenance limits.**

I read and hashed every `alias-umask-*.log` under `/private/tmp/pascard-astra-completion-20260908/`.

| Log | Directly observed result |
|---|---|
| `alias-umask-red.log` | 123 tried, 8 failures, 0 errors, 22.07 s; failures are all eight `0100/0300` additions |
| `alias-umask-green.log` | 123 tried, 1 failure, 11.04 s; only `0300` valid/distinct still fails |
| `alias-umask-diagnostic.log` | Selected case fails with uncaught `Sys_error` opening `pascard_bp_….uplc`; 122 cases skipped |
| `alias-umask-publication-green.log` | 123 tests, 6.22 s, `OK` |
| `alias-umask-sensitive-green.log` | 123 tests, 8.03 s, `OK` |
| `alias-umask-publication-controls.log` | 5 tests, 0.77 s, `OK` |

The handoff identifies the final runs as installed-CLI tests on real case-insensitive APFS and case-sensitive HFS+, each with a 180-second timeout and exit 0. It identifies the 5/5 controls as `test_approved_public_routes`, timeout 120 and exit 0. Those five cases include one injected seventh-rename/second-publication rollback case that checks restoration of all five original artifacts and absence of stage/backup residue; they are not five separate rollback tests. That suite's Dune stanza uses the in-tree CLI for its CLI cases and the private publication helper for injection. I do not relabel it as installed-only evidence.

The attachment log records an `Apple_HFS` mount; the detach log records `"disk10" ejected.` No image was mounted or operated on by this reviewer. The logs alone do not establish filesystem case behavior, full command lines, installed executable paths/hashes, shell exits, or exact build-tree hashes. The filesystem descriptions and timeout/exit details above are supplied writer evidence. The tests independently choose their branch from fixture lookup behavior, but the compact green logs do not print those branch decisions.

The writer handoff explicitly states that the binary used for 123 tests also contained concurrent canonical B05 edits, later committed as `82beb66c8`, while the scoped alias code was at `b474c0136`. Thus these are supporting composed-binary runs, **not a clean exact-candidate build attestation**. The initial publication build log reports inconsistent private `Product_compile` interface assumptions; its retry log is empty. The handoff reports successful recovery, but an empty log independently proves neither command success nor binary identity. The RED diagnostic isolates the blueprint reserve/reopen failure first; it is not a separately recorded RED for `unique_path`.

**Independent bounded helper verification.**

I extracted the three candidate helper blocks byte-for-byte into `/private/tmp/cabol-completion-20260908/pascard_umask_exact_probe.ml`. A local Unix wrapper delegates to real syscalls in ordinary runs, asserts that chmod targets only owned probes and fchmod targets owned regular-file descriptors, and checks that captured descriptors are closed at completion. Explicit fault modes inject named syscall errors. The production blocks themselves were not rewritten. `pluc` is a small reviewer-owned mock here, so these runs verify temporary access and failure handling, not UPLC or Flat correctness.

Exact outer command:

```sh
timeout 120 python3 /private/tmp/cabol-completion-20260908/pascard_umask_probe_driver.py
```

The driver compiles with:

```sh
timeout 30 ocamlc -I +unix unix.cma /private/tmp/cabol-completion-20260908/pascard_umask_exact_probe.ml -o /private/tmp/cabol-completion-20260908/pascard_umask_exact_probe
```

Compilation exited 0 with empty stdout/stderr, using Nix OCaml 5.3.0. Each execution uses Python `subprocess.run(..., timeout=5, umask=mask)` with recorded argv and environment overrides. The whole driver exited 0 after **13.457 seconds: 80/80 controls passed**, across the four requested masks plus `0777`.

Per mask, controls cover case-equivalent/distinct absent leaves, overlong-leaf failure after probe-directory allocation, reservation/reopen access, missing publication parent, mock encoder success/empty/nonzero/missing-output/missing-command, probe chmod/unlink/rmdir faults, and first/second temporary fchmod failures. Normal paths and ordinary operation-error paths left no residue. Permission-acquisition faults closed owned descriptors and removed acquired files. All runs preserved parent mode/identity and sentinel contents; every captured descriptor was closed.

Ten deliberately injected unlink/rmdir denials necessarily left probe residue before reviewer cleanup. They passed because both cleanup attempts occurred and the returned error had the expected precedence, without an uncaught exception. Those results are not counted as residue-free. The other 70 controls left only the sentinel. All reviewer scratch was removed afterward without changing parent permissions. Helper process exit 0 means its expected `Ok` or `Error` was handled by the harness; it is not a public CLI exit claim. Full argv, stdout, stderr, modes, residue, and fault labels are retained in the JSON evidence.

The scoped `git diff --check d0e6a04ebb3d9956e18c0bcf1bd3606e31891bab b474c0136249fd7770815deb937cda9f1883dd94 -- src/pascard/pascard_main.ml src/pascard/product_compile.ml src/pascard/cli_support/cli_atomic_publish.ml test/pascard/test_public_profile_alias.ml` exited 0 with no output.

**Retained hashes and final boundary.**

Candidate source SHA-256 values:

| File | SHA-256 |
|---|---|
| `src/pascard/pascard_main.ml` | `a7afe02421ec0d33645f5b5b317814e82571c1567d276409ca8519292b7d4a29` |
| `src/pascard/product_compile.ml` | `6b52114f4f06fb106468907faf0edbed7d2cb09caa784b5ddb3b9637ac54ca54` |
| `src/pascard/cli_support/cli_atomic_publish.ml` | `55b46dc059fa500d7daea1907eef2f8f8e876e15b926090cc43c8c8bcd915a49` |
| `test/pascard/test_public_profile_alias.ml` | `7af52fc6e4308c9bf52414ec2532b1e8d367bea53080d170fa52ff1835f5e4dc` |

The helper executable SHA-256 is `d32fb4e28c4d5b9192ad2fc679676f5bee7be664ad745cfeaa41f5117e39f882`. This is explicitly the reviewer helper, not the installed PasCard executable.

All supporting reviewer files are in `/private/tmp/cabol-completion-20260908/`: `pascard-umask-cleared-evidence.json` records base/candidate blobs and hashes, all writer log bytes/hashes, the captured alias handoff, preservation checks, and review-file hashes. `pascard-umask-exact-probe-source.json` records exact extracted block hashes. `pascard-umask-exact-probe-results.json`, `pascard_umask_probe_driver.py`, and `pascard_umask_exact_probe.ml` preserve the independent checks. The separate compact verdict is `astra-pascard-umask-review-final.md`.

No repository or tested source, test, index, branch, or active writer worktree was edited. Root status retained exactly its original four untracked build directories. No fresh heavy build or full lane gate was run because AdaBasic owns that slot; no active build product was copied or treated as exact-candidate evidence. No parent chmod, global umask change, mount, provider dispatch, integration, or push was performed. Additional installed-byte/source attestation would require a controller-scheduled exact-source run with recorded argv and executable/build hashes; its absence limits provenance and does not reopen the repaired source defect.

**APPROVE applies only to the three specified commits and the four scoped paths.** It grants no artifact, L4, Wave 6, PREP_CEK, full B05, API-inventory, full-lane, whole-repository, or security approval.
